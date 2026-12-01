"""Import the December audio handoff without overwriting earlier deliveries.

Requires imageio-ffmpeg (the same converter as import_cavepave_assets.py).
Music and ambience use Vorbis quality 5; effects retain exact source WAV bytes.
"""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import tempfile
import wave

ROOT = Path(__file__).resolve().parents[1]
TARGET = ROOT / "assets/cavepave/audio_update"


def sha256(data):
    return hashlib.sha256(data).hexdigest()


def store(path, data):
    if path.exists():
        if path.read_bytes() != data:
            raise ValueError(f"Refusing to overwrite different existing bytes: {path}")
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="music_sfx delivery folder")
    args = parser.parse_args()
    import imageio_ffmpeg

    ffmpeg = imageio_ffmpeg.get_ffmpeg_exe()
    files = sorted(args.source.rglob("*.wav"))
    if len(files) != 24:
        raise ValueError(f"Expected the 24-file handoff, found {len(files)} WAVs")
    manifest = {"delivery": "music_sfx / 2026-12-01", "credit": "mergan — Music",
                "encoding": "Vorbis quality 5 for music/ambience; unmodified WAV effects/UI",
                "originals": "Earlier repository assets and supplied delivery remain unchanged",
                "converter": subprocess.check_output([ffmpeg, "-version"], text=True).splitlines()[0],
                "files": []}
    with tempfile.TemporaryDirectory(prefix="cavepave-audio-") as temp:
        for source in files:
            relative = source.relative_to(args.source)
            data = source.read_bytes()
            group = relative.parts[0].lower()
            compressed = group in {"music", "ambient"}
            name = source.stem.removeprefix("music_") if group == "music" else source.stem
            destination = TARGET / group / (name + (".ogg" if compressed else ".wav"))
            with wave.open(str(source), "rb") as audio:
                metadata = {"sample_rate": audio.getframerate(), "channels": audio.getnchannels(),
                            "sample_width": audio.getsampwidth(),
                            "duration_seconds": audio.getnframes() / audio.getframerate()}
            if compressed:
                converted = Path(temp) / (source.stem + ".ogg")
                subprocess.run([ffmpeg, "-hide_banner", "-loglevel", "error", "-i", str(source),
                                "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "5",
                                "-fflags", "+bitexact", str(converted)], check=True)
                runtime = converted.read_bytes()
            else:
                runtime = data
            store(destination, runtime)
            manifest["files"].append({"source": relative.as_posix(), "source_sha256": sha256(data),
                                      "source_bytes": len(data), **metadata,
                                      "asset": destination.relative_to(ROOT).as_posix(),
                                      "sha256": sha256(runtime), "bytes": len(runtime),
                                      "modification": "Vorbis quality-5 derivative" if compressed else "Unmodified source bytes"})
    store(TARGET / "manifest.json", (json.dumps(manifest, indent=2, ensure_ascii=False) + "\n").encode())
    print(f"Verified/imported {len(files)} updated audio assets in {TARGET}")


if __name__ == "__main__":
    main()
