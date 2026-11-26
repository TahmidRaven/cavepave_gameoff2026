"""Import the November 26 artist handoff without replacing earlier deliveries.

PNG/WAV bytes stay unchanged. Music/ambience get documented Vorbis derivatives.
Nested frame archives are unpacked safely; HTML is read as data, never executed.
"""

from __future__ import annotations

import argparse
import hashlib
import io
import json
from pathlib import Path, PurePosixPath
import re
import struct
import subprocess
import zipfile

ROOT = Path(__file__).resolve().parents[1]
TARGET = ROOT / "assets/cavepave"


def slug(value: str) -> str:
    return re.sub(r"[^a-z0-9.]+", "_", value.lower()).strip("_")


def relative_path(path: Path) -> Path:
    return Path(*(slug(part) for part in path.parts))


def write_once(path: Path, data: bytes) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    if path.exists() and path.read_bytes() != data:
        raise ValueError(f"Preserving a differing existing asset: {path}")
    if not path.exists():
        path.write_bytes(data)


def read_reference(path: Path) -> dict:
    text = path.read_text(encoding="utf-8")
    data = bytearray()
    for chunk, length in re.findall(r'<script data="([^"]*)">\s*decodeChunk\((\d+)\)', text):
        decoded = bytearray()
        for index in range(0, len(chunk), 5):
            value = 0
            for power, char in enumerate(chunk[index:index + 5]):
                code = ord(char)
                code = 60 if code == 40 else 62 if code == 41 else code
                value += (code - 42) * 85 ** power
            decoded.extend(struct.pack("<I", value & 0xffffffff))
        data.extend(decoded[:int(length)])
    with zipfile.ZipFile(io.BytesIO(data)) as archive:
        return json.loads(archive.read("project.json"))


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("source", type=Path, help="Folder containing CavePave Assets, music, sfx and HTML references")
    args = parser.parse_args()
    import imageio_ffmpeg

    manifest = {"delivery": "CavePave Assets / 2026-11-26", "files": [],
                "license": "Team-supplied art/audio; confirm public redistribution permissions before release."}

    def store(path: Path, content: bytes, source: str, change="Unmodified source bytes", source_hash=None):
        write_once(TARGET / path, content)
        manifest["files"].append({"asset": (TARGET / path).relative_to(ROOT).as_posix(),
                                  "source": source, "bytes": len(content),
                                  "sha256": hashlib.sha256(content).hexdigest(),
                                  "source_sha256": source_hash or hashlib.sha256(content).hexdigest(),
                                  "modification": change})

    def unpack(content: bytes, destination: Path, source: str):
        with zipfile.ZipFile(io.BytesIO(content)) as archive:
            for info in archive.infolist():
                name = PurePosixPath(info.filename.replace("\\", "/"))
                if name.is_absolute() or ".." in name.parts:
                    raise ValueError(f"Unsafe archive entry: {name}")
                if info.is_dir() or name.name.lower() in ["desktop.ini", ".ds_store"]:
                    continue
                data = archive.read(info)
                target = destination / relative_path(Path(*name.parts))
                if name.suffix.lower() == ".zip":
                    unpack(data, target.with_suffix(""), source + "!" + str(name))
                elif name.suffix.lower() == ".png":
                    store(target, data, source + "!" + str(name))

    pack = args.source / "CavePave Assets"
    for path in sorted(pack.rglob("*")):
        if not path.is_file():
            continue
        relative = relative_path(path.relative_to(pack))
        if path.suffix.lower() == ".zip":
            unpack(path.read_bytes(), relative.with_suffix(""), path.relative_to(args.source).as_posix())
        elif path.suffix.lower() == ".png":
            store(relative, path.read_bytes(), path.relative_to(args.source).as_posix())

    ffmpeg = imageio_ffmpeg.get_ffmpeg_exe()
    for directory in ["music", "sfx"]:
        for path in sorted((args.source / directory).glob("*.wav")):
            data = path.read_bytes()
            convert = directory == "music" or path.stem == "ambient_biome1"
            relative = Path(directory) / (slug(path.stem) + (".ogg" if convert else ".wav"))
            if convert:
                destination = TARGET / relative
                destination.parent.mkdir(parents=True, exist_ok=True)
                if not destination.exists():
                    subprocess.run([ffmpeg, "-hide_banner", "-loglevel", "error", "-i", str(path),
                                    "-c:a", "libvorbis", "-q:a", "5", str(destination)], check=True)
                store(relative, destination.read_bytes(), path.relative_to(args.source).as_posix(),
                      "Vorbis quality-5 derivative; original remains in the supplied delivery",
                      hashlib.sha256(data).hexdigest())
            else:
                store(relative, data, path.relative_to(args.source).as_posix())

    references = {}
    for name in ["village", "cave", "combatrooms"]:
        source = args.source / (name + ".html")
        project = read_reference(source)
        lists = {v[0]: v[1] for v in project["targets"][0].get("lists", {}).values()}
        references[name] = {"source_sha256": hashlib.sha256(source.read_bytes()).hexdigest(),
                            "lists": {key: value for key, value in lists.items()
                                      if key in ["grid list", "mapped chunks", "chunk dimensions", "world gen settings"]}}
    store(Path("reference_maps.json"), (json.dumps(references, indent=2) + "\n").encode(),
          "village.html / cave.html / combatrooms.html", "Extracted authored map data only; no packaged JS")
    (TARGET / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print(f"Verified/imported {len(manifest['files'])} assets in {TARGET}.")


if __name__ == "__main__":
    main()
