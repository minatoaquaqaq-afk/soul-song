"""Offline, sample-free instruments for Soul Song. All times here are in seconds."""
from pathlib import Path
from zlib import crc32
import numpy as np
import soundfile as sf
from scipy import signal


RATE = 44100
TAU = 2 * np.pi
OUT = Path(__file__).resolve().parents[2] / "game" / "audio"


def clock(duration):
    return np.arange(round(RATE * duration), dtype=np.float32) / RATE


def band(x, low, high):
    sos = signal.butter(2, [low, high], btype="band", fs=RATE, output="sos")
    return signal.sosfilt(sos, x).astype(np.float32)


def rms(x):
    return np.sqrt(np.mean(x * x) + 1e-16)


def db(x):
    return 20 * np.log10(max(1e-9, x))


def edge(t, attack, release):
    return np.minimum(1, t / attack) * np.minimum(1, (t[-1] - t) / release)


def bellcurve(t, center, width):
    return np.exp(-0.5 * ((t - center) / width) ** 2)


def air(rng, t, low, high):
    x = band(rng.standard_normal(len(t), dtype=np.float32), low, high)
    return x / rms(x)


def note_hz(pitch):
    return 440 * 2 ** ((pitch - 69) / 12)


def piano(rng, hz, sustain, touch):
    """Felt hammers, stiff string partials, detuned unisons and key release."""
    t = clock(sustain + 0.78)
    fundamental = TAU * hz * t
    stiffness = 0.00008 + 0.00007 * (hz / 580) ** 2 + 0.00011 * (90 / hz) ** 2
    decay = 0.24 + 2.7 * (180 / (hz + 75)) ** 0.92
    x = np.zeros_like(t)
    spread = rng.uniform(0.00062, 0.0015)
    low = min(1.0, hz / 140)
    strengths = (0.43 + 0.57 * low, 0.67 - 0.35 * low, 0.26, 0.13, 0.11,
                 0.058, 0.034, 0.024, 0.027, 0.017, 0.011, 0.009)
    for h, amp in enumerate(strengths, 1):
        if hz * h > 13000:
            break
        p = fundamental * (h * np.sqrt(1 + stiffness * (h * h - 1))) + rng.uniform(-0.45, 0.45)
        u = np.sin(p)
        if h < 5 and hz >= 105:
            u = 0.59 * u + 0.25 * np.sin(p * (1 + spread)) + 0.16 * np.sin(p * (1 - spread))
        a = amp * touch ** (0.13 * (h - 1)) * rng.uniform(0.93, 1.07)
        x += a * u * np.exp(-t * (1 + (h - 1) * 0.37) / decay)
    x *= (1 - np.exp(-t / 0.002)) * (0.71 + 0.29 * np.exp(-t / 0.17))
    x *= np.exp(-np.maximum(0, t - sustain) / 0.15)
    x += 0.083 * air(rng, t, 270, 2400 + 2200 * touch) * np.exp(-t * 107)
    x += 0.036 * air(rng, t, 68, 270) * np.exp(-t * 42)
    return x * edge(t, 0.0018, 0.1)


def singing(rng, hz, sustain, kind):
    """A vowel, bowed strings, soft organ or breath flute. No speech samples."""
    attack, release = {"voice": (0.21, 0.37), "bow": (0.52, 0.62),
                       "flute": (0.11, 0.24), "organ": (0.14, 0.33)}[kind]
    t = clock(sustain + release)
    x = np.zeros_like(t)
    flutter = rng.uniform(4.5, 5.13)
    wobble = np.minimum(1, t / 0.61) * np.sin(TAU * flutter * t)
    drift = np.sin(TAU * 0.81 * t + rng.uniform(0, TAU))
    p = TAU * hz * t
    if kind != "organ":
        p += hz * (0.00095 * wobble + 0.00182 * drift + 0.008 * np.exp(-16 * t))
    if kind == "voice":
        # Rounded 'oo' opening into 'ah' and back; keep pitch distinct from the glass.
        openness = np.maximum(0, np.sin(np.pi * t / t[-1])) ** 1.7
        for h in range(1, min(14, int(7800 / hz))):
            f = hz * h
            oo = 1.7 * bellcurve(f, 390, 115) + 0.34 * bellcurve(f, 930, 110)
            ah = 1.4 * bellcurve(f, 765, 176) + 0.72 * bellcurve(f, 1205, 164)
            a = oo + openness * (ah - oo) + 0.29 * bellcurve(f, 2680, 315)
            x += ((0.46 if h == 1 else 0.033) + a) / h ** 1.3 * np.sin(h * p)
        x *= 0.64
        x += air(rng, t, 1500, 5300) * (0.008 + 0.022 * np.exp(-9 * t))
    elif kind == "bow":
        # Two outer desks against a warmer centre, with independent bow motion.
        for h, a in enumerate((1, .46, .29, .16, .17, .1, .064, .04, .03), 1):
            hp = h * p + rng.uniform(-np.pi, np.pi)
            x += a * (.45 * np.sin(hp) + .28 * np.sin(hp * 1.0031 + drift)
                      + .27 * np.sin(hp * .9973 - .6 * drift))
        x += air(rng, t, 690, 4200) * 0.012
    elif kind == "organ":
        x = np.sin(p) + .29 * np.sin(2.001 * p) + .11 * np.sin(3 * p) + .073 * np.sin(4 * p)
    else:
        x = np.sin(p) + .13 * np.sin(2 * p) + .05 * np.sin(3 * p)
        x += air(rng, t, 1100, 4350) * (.033 + .078 * np.exp(-8 * t))
    env = edge(t, min(attack, sustain * .52), release)
    return x * (0.9 + 0.1 * drift) * np.sin(env * np.pi / 2) ** 1.6


def pluck(hz, sustain, kind):
    t = clock(sustain + 0.42)
    x = np.zeros_like(t)
    if kind == "glass":
        peaks = [(1, 1), (2.003, .27), (2.704, .13), (4.188, .085), (5.42, .042)]
        decay = 1.63
    else:
        peaks = [(1, 1), (2.004, .47), (3.01, .32), (4.017, .11), (5.005, .063)]
        decay = .33 if kind == "pizz" else .94
    for ratio, amp in peaks:
        if ratio * hz < 15900:
            x += amp * np.sin(TAU * hz * t * ratio) * np.exp(-t * ratio / decay)
    return x * edge(t, .0037, .42)


def drum(rng, kind):
    t = clock(1.15)
    if kind == "brush":
        return edge(t, .004, .11) * air(rng, t, 2900, 9600) * np.exp(-21 * t)
    hz = 53 if kind == "drum" else 107
    p = TAU * (hz * t + 1.62 * (1 - np.exp(-44 * t)))
    x = (np.sin(p) + .29 * np.sin(p * 1.58)) * np.exp(-5.5 * t)
    x += .32 * air(rng, t, 182, 2400) * np.exp(-35 * t)
    return edge(t, .005, .12) * x


class Mix:
    def __init__(self, name, seconds, loop=True):
        self.name = name
        self.loop = loop
        self.rng = np.random.default_rng(crc32(name.encode()))
        self.dry = np.zeros((round(seconds * RATE), 2), dtype=np.float32)

    def put(self, seconds, x, gain, pan=0):
        start = round(seconds * RATE)
        n = len(self.dry)
        if not self.loop:
            x = x[:max(0, n - start)]
        start %= n
        count = min(n - start, len(x))
        angle = np.pi * (1 + pan) / 4
        for ch, scale in enumerate((np.cos(angle), np.sin(angle))):
            self.dry[start:start+count, ch] += gain * scale * x[:count]
            if count < len(x):
                self.dry[:len(x)-count, ch] += gain * scale * x[count:]

    def note(self, when, pitch, seconds, gain, pan=0, kind="piano", touch=.8):
        hz = note_hz(pitch)
        if kind == "piano":
            x = piano(self.rng, hz, seconds, touch)
        elif kind in ("glass", "harp", "pizz"):
            x = pluck(hz, seconds, kind)
        else:
            x = singing(self.rng, hz, seconds, kind)
        self.put(when, x, gain, pan)

    def room(self, length, depth):
        """Stereo early reflections and a diffuse, frequency-dependent tail."""
        t = clock(length)
        mono = self.dry.mean(axis=1)
        n = len(mono)
        for ch in range(2):
            ir = air(self.rng, t, 100, 3650) * np.exp(-6.2 * t / length)
            ir += air(self.rng, t, 135, 1150) * np.exp(-4.3 * t / length)
            ir *= edge(t, .088, .22) * np.minimum(1, np.maximum(0, t - .019) / .02)
            ir /= np.linalg.norm(ir) * 3.4
            for ms, amp in ((23, .31), (41, -.25), (66, .19), (89, .145), (123, -.13)):
                ir[round((ms + self.rng.uniform(0, 6)) * RATE / 1000)] += amp
            wet = signal.oaconvolve(mono, ir)
            self.dry[:, ch] += depth * wet[:n]
            if self.loop:
                self.dry[:len(wet)-n, ch] += depth * wet[n:]

    def save(self, level=-23):
        ext, subtype = ("ogg", "VORBIS") if self.loop else ("wav", "PCM_16")
        path = OUT / ("themes" if self.loop else "fx") / f"{self.name}.{ext}"
        path.parent.mkdir(exist_ok=True, parents=True)
        if self.loop:
            self.dry -= self.dry.mean(axis=0)
            gain = min(10 ** (level / 20) / rms(self.dry), .97 / np.abs(self.dry).max())
            x = .86 * np.tanh(self.dry * gain / .86)
        else:
            x = self.dry * (10 ** (level / 20) / np.abs(self.dry).max())
            x *= edge(clock(len(x) / RATE), .001, .064)[:, None]
        assert np.isfinite(x).all() and np.abs(x).max() > .01, self.name
        # libvorbis on Windows uses stack scratch space proportional to block size.
        with sf.SoundFile(path, mode="w", samplerate=RATE, channels=2, subtype=subtype) as out:
            for start in range(0, len(x), 4096):
                out.write(x[start:start + 4096])
        check, rate = sf.read(path, dtype="float32")
        assert x.shape == check.shape and rate == RATE and np.max(np.abs(check)) < .94
        print(f"{self.name:10} {len(x)/RATE:6.2f}s  RMS {db(rms(check)):6.2f} dBFS "
              f" peak {db(np.max(np.abs(check))):6.2f} dBFS  {path.stat().st_size//1024} KiB", flush=True)
