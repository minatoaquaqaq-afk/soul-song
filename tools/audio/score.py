"""The pendant / 吊坠. Render with Python 3.12, numpy, scipy and soundfile.

Run without arguments to render all cues, or pass their IDs in any order.
Each six-cell word is a bar of compound duple time. '-' ties, '.' rests.
"""
from concurrent.futures import ProcessPoolExecutor
import sys
from studio import Mix, air, clock, drum, edge, np, TAU


NOTES = dict(zip("LQCUDEFXGABWcudefxgab", [55, 57, 60, 61, 62, 64, 65, 66, 67, 69, 70,
                                         71, 72, 73, 74, 76, 77, 78, 79, 81, 82]))
# Left-hand voicings, including two inversions with A in the bass.
CHORDS = {
    "D": (38, 45, 53, 57, 64), "B": (34, 41, 50, 57, 62),
    "F": (41, 48, 53, 57, 64), "C": (36, 43, 52, 55, 62),
    "G": (31, 38, 46, 53, 57), "A": (33, 40, 49, 55, 61),
    "E": (40, 46, 50, 55, 62), "M": (33, 40, 48, 55, 60),
    "P": (33, 41, 50, 53, 57), "S": (33, 40, 50, 55, 62),
    "R": (38, 45, 54, 57, 64), "H": (31, 38, 47, 54, 57),
    "N": (35, 42, 50, 57, 62), "I": (40, 47, 50, 55, 62),
}

# Eighth notes per minute, transposition, reverb length/send, chords, melody.
# A-D-E | F-E-C is the pendant motif. Its shortened answer ends on F or D.
SCORE = {
    "opening": (122, 0, 5.4, .72, "DBFC GBSA DBFC GBAD",
        "A--d-e f--e-c d--A-- G-AE--  F--G-A B--A-F E--D-- U--... "
        "A--d-e f--a-g e--c-A G--E--  F-GA-c d--A-F E--U-E D---.."),
    "shelter": (120, 0, 3.8, .52, "DDPB GPEA DDBP GBSA",
        "...Q-- D--EF- E--D-- ...A--  G--F-D ...... E--F-- U---.. "
        "Q--D-E F--E-D ...Q-- D---..  G--A-B A--F-- E--D-- U--..."),
    "city": (120, 0, 4.1, .6, "DBFC GBSA DBFM GBAD",
        "A--d-e f--e-c d--A-- G-AE--  F--G-A B--A-F E--D-- U--EA- "
        "d--e-f a--g-f e--c-A G--EG-  B--A-G F-Ad-A E--U-E D---.."),
    "depths": (137, -2, 5.2, .73, "DPEA DPGM BEGP DPEA",
        "A--... ..F-E- D---.. ...U--  Q--D-- E-F... G--B-- A---.. "
        "..d-A- G--E-- F---.. D--F--  E--A-- ...F-- E--D-- U--..."),
    "chapel": (115, 0, 5.9, .72, "FCDB GBSC FMBF GBAD",
        "...A-c g--e-- f--A-- d---..  B--A-G F--D-F E-GA-- G---.. "
        "A--c-d e--c-A d---A- c--A--  G-AB-A F--D-- E--U-- D---.."),
    "battle": (226, 0, 2.3, .33, "DBGC DPEA DBFM GBAA",
        "A-d-Ae f--ed- B-d-BA G-EC--  D-F-AF E-FD-- G-B-AE U-E-A- "
        "d-ef-A d-fed- c-A-FA G-E-A-  B-A-GF d-AB-A e-d-uA u-A-E-"),
    "boss": (192, -3, 3.5, .44, "DDPB GEAA DDPB GEAA",
        "Q--D-- Q-EF-- Q--D-- F--A--  G--B-A G--ED- U--E-- A---.. "
        "A--d-A F-Ed-- A--FA- B--d--  G-AB-A G-ED-- U-E-A- u--A--"),
    "boss2": (242, -3, 3.0, .46, "DDPB GESA DBFM GBAA",
        "A-d-Ae f-ed-A F-A-dA B-Ad-A  G-B-dB G-ED-E A-d-eA u--EA- "
        "d-ef-a b-ag-f a-gf-e c-Ad-e  g-fd-B f-ed-A u-Au-e u-E-A-"),
    "forest": (146, 2, 4.6, .61, "GDBF GESA DBFC GBAD",
        "G--AB- A--F-D F--A-d c--...  G-AB-d e--G-- A--d-- u--... "
        "A--d-e f--d-A c--A-F G--E--  B--d-c A--F-- E--U-E D---.."),
    "moon": (178, 5, 3.3, .44, "DBFC GBSA FCBM GBAD",
        "A-d-e- f--ef- a---g- e--dc-  B--A-G d--AF- E-GA-d u--A-- "
        "c-ef-a g-ec-G B-Ad-- e--c--  d-BA-G A-FD-- E--U-E D---.."),
    "snow": (110, 3, 5.2, .64, "DBPG GBAD FCDB GBAA",
        "A--... ..d-e- F--A-- G---..  B--AG- F---.. E--U-- D---.. "
        "c--d-f e--c-- A--d-- F---..  G--B-- A--F-- E--U-- ...Q--"),
    "ocean": (142, -5, 4.4, .59, "FCDB GBCM FCBP GESA",
        "c--A-c g--e-c d--Af- d---..  B--G-B f--d-A G-EG-c A--... "
        "A--c-f g--e-c d--BA- F---A-  G-Ad-B G--E-- A--d-e u--A--"),
    "spring": (161, 2, 3.8, .52, "FBCF FBCM DBFC GBAD",
        "A-cf-e d--A-B G-Ac-e f---..  a-fcf- d-BAd- g--e-c A--... "
        "A--d-e f--e-c d--A-- G--E--  F--G-A B--A-F E--U-- D---.."),
    "dawn": (125, 0, 5.7, .68, "DBFC GBSA RHNR HIAR",
        "A--d-e f--e-c d--A-- G-AE--  F--G-A B--A-F E--D-- U--... "
        "A--d-e x--e-W d--A-- X-AX--  G--W-d e--d-W A--E-U D---.."),
}


def lead(name, bar):
    if name in ("opening", "dawn") and (bar < 8 or name == "dawn"):
        return "voice"
    if name == "forest" and bar % 8 < 4:
        return "voice"
    if name == "ocean" and bar < 8 or name == "moon" and bar >= 8:
        return "flute"
    if name == "snow" and bar in (0, 1, 8, 9):
        return "glass"
    if name in ("boss", "boss2"):
        return "bow" if bar < 8 else "organ"
    return "piano"


def render(name):
    tempo, shift, length, depth, changes, melody = SCORE[name]
    changes = changes.replace(" ", "")
    bars = melody.split()
    assert len(changes) == len(bars) == 16 and all(len(b) == 6 for b in bars)
    beat = 60 / tempo
    mix = Mix(name, 96 * beat)
    rng = mix.rng
    combat = name in ("battle", "boss", "boss2")
    quiet = name in ("shelter", "snow", "depths")
    # Dynamics follow four-bar phrases. Small timing offsets stay inside the loop.
    for i, (key, bar) in enumerate(zip(changes, bars)):
        chord = CHORDS[key]
        start = i * 6 * beat
        weight = (.91, 1.08, 1, .83)[i % 4] * (.9, .88, 1.07, 1)[i // 4]
        if name == "spring" and i >= 8:
            weight *= .78

        def play(slot, note, span, strength, pan=0, kind="piano"):
            offset = rng.uniform(-.01, .01) if combat else rng.uniform(-.018, .018)
            v = weight * rng.uniform(.94, 1.06)
            mix.note(start + slot * beat + offset, note + shift, span * beat,
                     v * strength, pan + rng.uniform(-.06, .06), kind, min(1.2, v))

        instrument = lead(name, i)
        for j, char in enumerate(bar):
            if char in "-.":
                continue
            span = 1
            while j + span < 6 and bar[j + span] == "-":
                span += 1
            n = NOTES[char]
            v = (.64 if instrument == "voice" else .77 if instrument == "piano" else .53)
            play(j + .038, n, span * .94, v * (1 if j % 3 == 0 else .83), .09, instrument)
            if name == "dawn" and i >= 8 or name == "boss2" and j % 3 == 0:
                play(j, n - 12, span, .48, -.22)
            if i in (2, 6, 10, 14) and j == 0 and not (combat or quiet):
                play(j + 1.5, n + 12, 3, .109, .53, "glass")

        # Low-string line and the two hands. Leave the pendant and the dialogue space.
        bass = "pizz" if name in ("moon", "spring") or combat else "piano"
        play(0, chord[0], 5.8, .46, -.29, bass)
        if quiet:
            if i % 4 != 3:
                play(2.9, chord[1], 3.1, .28, .03)
            if i % 2:
                play(1.1, chord[2], 3.5, .23, -.48)
        elif combat:
            pulse = [0, 1, 2, 3, 1, 2] if i % 2 == 0 else [0, 2, 1, 3, 2, 1]
            for j, index in enumerate(pulse):
                if name == "boss" and j in (2, 5) and i < 8:
                    continue
                play(j, chord[index], .86, .37 if j % 3 else .5, -.38, "pizz")
                if name == "boss2":
                    play(j + .5, chord[(index + 1) % 4] + 12, .49, .18, .43, "harp")
            play(3, chord[1], 2.7, .37, -.08)
        elif name in ("chapel", "opening"):
            play(1.03, chord[2], 4.2, .25, -.19)
            play(1.17, chord[3], 4.2, .21, .24)
            if i % 2 == 0:
                play(4.03, chord[1], 2.2, .22, .38)
        else:
            arps = ((1, 2, 3, 2, 1), (1, 3, 2, 1, 3), (1, 2, 3, 1, 2))
            for j, index in enumerate(arps[i % 3], 1):
                if name in ("city", "dawn") and j == 5 or i % 4 == 3 and j > 3:
                    continue
                kind = "harp" if name in ("forest", "moon", "ocean", "spring") else "piano"
                room = .34 if name == "ocean" else .2
                play(j, chord[index], 2.5, .29 if j == 3 else .22, room * (j - 3), kind)
                if name == "moon" and i >= 8 and j in (2, 4):
                    play(j + .5, chord[2] + 12, 1.5, .139, -.44, "pizz")

        if name == "shelter" and i < 8:
            continue
        if name == "forest" and i >= 8 or name in ("chapel", "boss"):
            pad = "organ"
        else:
            pad = "bow"
        if not quiet or name == "depths" or i % 2 == 0:
            play(0, chord[0] + (0 if combat or name == "depths" else 12), 5.8,
                 .205 if combat else .117, -.44, pad)
            if not quiet and (i >= 4 or name in ("chapel", "dawn")):
                play(.08, chord[2], 5.7, .126 if pad == "bow" else .078, .52, pad)
        if i >= 8 and name in ("city", "forest", "ocean", "dawn"):
            play(2.87, chord[3], 2.8, .134, -.55, "flute" if name == "forest" else "bow")

        if combat:
            for slot in ([0, 2.5, 3, 5] if name == "boss2" else [0, 3]):
                heavy = slot == 0 or slot == 3 and i % 4 == 3
                x = drum(rng, "drum" if heavy else "skin")
                mix.put(start + slot * beat, x, weight * (.54 if heavy else .27), .04)
            if name != "boss" or i >= 8:
                for slot in [1, 2, 4, 5.5]:
                    mix.put(start + slot * beat, drum(rng, "brush"), .049, .48)
        elif name == "spring" and i < 8:
            play(3.5, chord[3] + 12, 1.3, .16, -.5, "pizz")

    if name in ("depths", "ocean", "snow"):
        # Shape overlapping air swells, not a constant noise floor.
        for i in range(8):
            t = clock(beat * 22)
            cut = rng.uniform(360, 1290) if name != "ocean" else 2450
            x = air(rng, t, 117, cut) * np.sin(t / t[-1] * TAU / 2) ** 3
            mix.put(i * beat * 12, x * edge(t, .02, .05), rng.uniform(.009, .021), .61 * (-1) ** i)
    mix.room(length, depth)
    mix.save(-24.5 if quiet else -22.0 if combat else -23.5)


if __name__ == "__main__":
    with ProcessPoolExecutor(max_workers=4) as pool:
        list(pool.map(render, sys.argv[1:] or SCORE))
