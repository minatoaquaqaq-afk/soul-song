"""Render original one-shots. Levels are pre-mixer peak dBFS."""
from studio import Mix, air, bellcurve, clock, edge, np, TAU


# Duration, peak, number of timbral variants.
EFFECTS = {
    "step": (.24, -18, 4), "land": (.39, -12, 2), "jump": (.36, -14, 1),
    "slash": (.32, -11, 3), "dash": (.46, -12, 1), "hit": (.45, -8, 4),
    "hurt": (.61, -8, 2), "wall": (.39, -11, 1), "break": (1.43, -7, 1),
    "door": (1.23, -10, 1), "boss": (2.1, -9, 1), "talk": (.27, -18, 3),
    "spell": (.78, -10, 1), "ice": (.82, -10, 1), "thunder": (1.42, -8, 1),
    "pickup": (.69, -14, 1), "soul": (2.29, -12, 1), "heal": (1.46, -13, 1),
    "select": (.23, -19, 1), "confirm": (.59, -15, 1), "reject": (.37, -14, 1),
    "save": (2.17, -13, 1), "death": (2.35, -11, 1), "warning": (.68, -11, 1),
}


def render(key, num):
    seconds, db, variants = EFFECTS[key]
    mix = Mix(key + (str(num + 1) if variants > 1 else ""), seconds, False)
    rng = mix.rng

    def knock(at, freq, volume, decay, pan=0):
        t = clock(decay * 6)
        p = TAU * (freq * t + .013 * freq * (1 - np.exp(-100 * t)))
        x = np.sin(p) + .37 * np.sin(p * 1.57) + .17 * np.sin(p * 2.84)
        mix.put(at, x * np.exp(-t / decay) * edge(t, .002, .026), volume, pan)

    def grit(at, low, high, volume, decay, pan=0):
        t = clock(decay * 6)
        x = air(rng, t, low, high) * np.exp(-t / decay) * edge(t, .0016, .02)
        mix.put(at, x, volume, pan)

    def sweep(at, f0, f1, duration, volume, pan=0, rasp=0):
        t = clock(duration)
        p = TAU * (f0 * t + (f1 - f0) * .5 * t * t / duration)
        x = np.sin(p) + rasp * (.46 * np.sin(2 * p) + .31 * np.sin(3 * p) + .19 * np.sin(5 * p))
        mix.put(at, x * edge(t, duration * .11, duration * .66), volume, pan)

    def wind(at, low, high, volume, spread, pan=0):
        t = clock(7 * spread)
        x = air(rng, t, low, high) * bellcurve(t, 2.42 * spread, spread)
        mix.put(at, x * edge(t, .015, .034), volume, pan)

    def stones(at, count, scatter, gain):
        for _ in range(count):
            onset = at + scatter * rng.random() ** 2
            pan = rng.uniform(-.73, .73)
            freq = rng.uniform(290, 1640)
            knock(onset, freq, rng.uniform(.2, 1) * gain, rng.uniform(.009, .036), pan)
            grit(onset, freq, freq * 4, gain * .41, .016, pan)

    if key in ("step", "land"):
        weight = key == "land"
        split = rng.uniform(.024, .067)
        knock(.001, 84 if weight else rng.uniform(134, 186), 1, .073 if weight else .026)
        grit(0, 320, rng.uniform(1560, 2730), .32, .028)
        grit(split, 1000, rng.uniform(3700, 7400), .22, .037)
        stones(split, 8 if weight else 4, .08, .12)
        if weight:
            grit(.019, 90, 790, .54, .079)
    elif key in ("slash", "dash", "jump"):
        short = key == "slash"
        spread = rng.uniform(.022, .038) if short else .051
        wind(0, 150, 1050, .91, spread, -.2)
        wind(.013, 710, rng.uniform(2640, 5300), .36, spread, .26)
        if short:
            sweep(.008, rng.uniform(785, 1090), 115, .133, .36)
            sweep(.018, 245, 86, .176, .54)
        elif key == "jump":
            sweep(.01, 180, 529, .211, .72, rasp=.28)
            grit(0, 280, 1700, .38, .032)
        else:
            sweep(.024, 400, 71, .258, .66)
            wind(.062, 2800, 6300, .12, .067, .57)
    elif key in ("hit", "hurt", "wall"):
        rock = key == "wall"
        knock(0, rng.uniform(135, 215) if rock else rng.uniform(63, 112), 1.8, .074)
        grit(.002, 270, rng.uniform(1760, 3220), .94, .023)
        grit(.013, 1540, 7620, .57, .019)
        if key == "hurt":
            sweep(.031, 277 + num * 43, 67, .412, 1.1, rasp=1)
            wind(.022, 118, 732, .62, .081)
        else:
            stones(.013, 7 if rock else 3, .13, .44)
            if rock:
                mix.note(.006, 86, .21, .43, .13, "glass")
    elif key in ("break", "door", "thunder"):
        knock(.006, 59, 1.9, .21)
        grit(.015, 72, 370, 1.25, .23)
        if key == "door":
            for j in range(7):
                knock(.091 + .119 * j, rng.uniform(77, 104), .81, .081, -.35 + .1 * j)
            wind(0, 150, 820, .55, .18)
            knock(.954, 72, 1.61, .116)
            grit(.956, 280, 1900, .54, .052)
        elif key == "thunder":
            for at, gain in ((0, 1), (.067, .75), (.306, .48)):
                grit(at, 100, 4150, gain, .051)
                knock(at, 49, gain, .18)
        else:
            stones(.008, 48, 1.03, .64)
            grit(.002, 400, 7530, 1.1, .067)
            wind(.04, 120, 610, .65, .2)
    elif key == "boss":
        t = clock(1.92)
        f = 63 + 52 * bellcurve(t, .45, .37) + 3.1 * np.sin(TAU * 14.1 * t)
        p = TAU * np.cumsum(f.astype("float64")) / 44100
        x = sum(np.sin(p * h) / (h ** .78) for h in range(1, 13))
        x += air(rng, t, 186, 850) * .69
        mix.put(0, np.tanh(x) * edge(t, .31, 1.08), 1.23)
        wind(.021, 220, 1380, .55, .21)
        knock(.14, 49, 1.16, .32)
    elif key == "talk":
        f = [238, 283, 306][num]
        sweep(.004, f, 1.23 * f, .107, .72, rasp=1.32)
        sweep(.097, f * 1.12, f * .92, .128, .59, rasp=1.4)
        wind(.003, 920, 2700, .047, .029)
    elif key in ("spell", "ice"):
        if key == "spell":
            sweep(.024, 196, 711, .412, .56, -.33)
            sweep(.11, 392, 1400, .326, .29, .37)
            wind(0, 240, 1850, .55, .088)
            knock(.34, 92, .87, .1)
            grit(.34, 1450, 6340, .49, .048)
        else:
            grit(.002, 1830, 9550, .86, .057)
            stones(.008, 16, .25, .43)
            for j, n in enumerate((86, 93, 96, 100)):
                mix.note(j * .044, n, .26, .36, rng.uniform(-.61, .61), "glass")
    else:
        notes, interval, kind = {
            "select": ([81], .06, "harp"),
            "confirm": ([74, 81], .079, "harp"),
            "reject": ([62, 58], .092, "pizz"),
            "pickup": ([81, 86], .083, "glass"),
            "soul": ([69, 74, 76, 77], .21, "glass"),
            "heal": ([65, 69, 72, 77], .128, "harp"),
            "save": ([62, 69, 74, 76, 81], .151, "piano"),
            "death": ([69, 65, 64, 50], .277, "piano"),
            "warning": ([74, 73, 74], .147, "organ"),
        }[key]
        for j, n in enumerate(notes):
            mix.note(j * interval, n, min(.94, interval * 4), 1 - j * .072,
                     .07 * (j - 1), kind)
        if key in ("save", "soul", "heal"):
            wind(0, 410, 2370, .083, .241)
            mix.note(.21, 62 if key == "soul" else 69, .83, .33, -.34, "voice")
        if key == "death":
            wind(0, 83, 620, .124, .37)
            mix.note(.04, 38, 1.4, .59, -.23, "bow")
        if key == "select":
            grit(0, 450, 2200, .36, .013)
    mix.room(min(1.76, seconds * 1.1), .39 if seconds >= .66 else .185)
    mix.save(db)


if __name__ == "__main__":
    for name, (_, _, count) in EFFECTS.items():
        for k in range(count):
            render(name, k)
