"""Check audio files, then optionally test a temporary Godot project and its export.

py -3.12 tools/audio/verify.py [path/to/Godot_console.exe]
"""
import os
from pathlib import Path
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory

import numpy as np
import soundfile as sf

from effects import EFFECTS
from score import SCORE
from studio import OUT, RATE, db, rms


def inspect_files():
    music = sorted((OUT / "themes").glob("*.ogg"))
    effects = sorted((OUT / "fx").glob("*.wav"))
    assert {p.stem for p in music} == set(SCORE)
    assert {p.stem for p in effects} == {
        key + (str(i + 1) if count > 1 else "")
        for key, (_, _, count) in EFFECTS.items() for i in range(count)
    }
    total = 0.0
    print("Music       seconds    RMS    peak   P95-P05  seam/P99")
    for path in music + effects:
        x, rate = sf.read(path, dtype="float32")
        assert rate == RATE and x.shape[1] == 2 and np.isfinite(x).all(), path
        peak = db(np.max(np.abs(x)))
        assert -24.0 < peak < -3.0 and rms(x) > .003, path
        if path.suffix == ".wav":
            assert np.max(np.abs(x[[0, -1]])) < .0001, path
            continue
        seconds = len(x) / RATE
        assert len(x) == round(96 * 60 / SCORE[path.stem][0] * RATE)
        total += seconds
        # Compare the seam to ordinary adjacent-sample slopes in the nearest 100 ms.
        slopes = np.abs(np.diff(x, axis=0))
        local = np.concatenate((slopes[:RATE // 10], slopes[-RATE // 10:]))
        ratio = np.max(np.abs(x[0] - x[-1])) / np.quantile(local, .99)
        assert ratio <= 1.0, path
        half = RATE // 2
        chunks = x[:len(x) // half * half].reshape(-1, half, 2)
        curve = 10 * np.log10(np.mean(chunks * chunks, axis=(1, 2)))
        lo, hi = np.percentile(curve, [5, 95])
        assert hi - lo > 3.0, path
        print(f"{path.stem:10s}  {seconds:6.2f}  {db(rms(x)):6.2f}  {peak:6.2f} "
              f"   {hi - lo:5.2f}     {ratio:.3f}")
    size = sum(p.stat().st_size for p in music + effects)
    print(f"FILE_CHECK music={len(music)} total={total:.2f}s effects={len(EFFECTS)} "
          f"files={len(effects)} size={size} bytes")


def engine_test(executable):
    with TemporaryDirectory(prefix="soul_audio_") as tmp:
        root = Path(tmp) / "game"
        root.mkdir()
        shutil.copytree(OUT, root / "audio")
        shutil.copyfile(Path(__file__).with_name("sound_test.gd"), root / "sound_test.gd")
        shutil.copyfile(OUT.parent / "export_presets.cfg", root / "export_presets.cfg")
        (root / "project.godot").write_text(
            'config_version=5\n[application]\nconfig/name="Soul Song audio lab"\n'
            'run/main_scene="res://sound_test.tscn"\n'
            '[rendering]\nrenderer/rendering_method="gl_compatibility"\n', encoding="utf8")
        (root / "sound_test.tscn").write_text(
            '[gd_scene load_steps=2 format=3]\n'
            '[ext_resource path="res://sound_test.gd" type="Script" id="1"]\n'
            '[node name="SoundCheck" type="Node"]\nscript = ExtResource("1")\n', encoding="utf8")

        def run(*command, test=False):
            result = subprocess.run(command, cwd=root, timeout=90, capture_output=True,
                                    text=True, encoding="utf-8", errors="replace")
            log = result.stdout + result.stderr
            if (result.returncode != 0 or "ERROR:" in log or "WARNING:" in log
                    or test and ("AUDIO_CHECK" not in log or "failures=0" not in log)):
                raise RuntimeError(log)
            if test:
                print(next(line for line in log.splitlines() if "AUDIO_CHECK" in line))

        args = [executable, "--headless", "--path", str(root)]
        run(*args, "--import")
        print("Source")
        run(*args, "--quit-after", "2400", test=True)
        if os.name == "nt":
            output = Path(tmp) / "AudioCheck.exe"
            run(*args, "--export-release", "Windows Desktop", str(output))
            print("Windows release")
            log = Path(tmp) / "test.log"
            run(str(output), "--headless", "--quit-after", "2400", "--log-file", str(log),
                test=False)
            content = log.read_text(encoding="utf8")
            assert "AUDIO_CHECK" in content and "failures=0" in content, content
            assert "ERROR:" not in content and "WARNING:" not in content, content
            print(next(line for line in content.splitlines() if "AUDIO_CHECK" in line))


if __name__ == "__main__":
    inspect_files()
    if len(sys.argv) > 1:
        engine_test(sys.argv[1])
