"""Copy the supplied rune gate PNGs unchanged, with a verifiable source manifest."""
import argparse
import hashlib
import json
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
TARGET = ROOT / "assets/cavepave/rune_gates"


def store(path, data):
    if path.exists() and path.read_bytes() != data:
        raise ValueError(f"Refusing to overwrite different existing bytes: {path}")
    path.parent.mkdir(parents=True, exist_ok=True)
    if not path.exists():
        path.write_bytes(data)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="The supplied props/gate folder")
    args = parser.parse_args()
    sources = [("gate off.png", "gate_off.png")]
    sources += [(f"gate_animation/pixil-frame-{i}.png", f"frame_{i}.png") for i in range(4)]
    manifest = {"delivery": "CavePave Assets / Tiles and Props / props / gate",
                "modification": "Unmodified artist PNG bytes", "files": []}
    for source_name, asset_name in sources:
        source = args.source / source_name
        data = source.read_bytes()
        with Image.open(source) as image:
            if image.size != (100, 200):
                raise ValueError(f"Unexpected gate frame dimensions: {source}")
        target = TARGET / asset_name
        store(target, data)
        digest = hashlib.sha256(data).hexdigest()
        manifest["files"].append({"source": source_name,
                                  "asset": target.relative_to(ROOT).as_posix(),
                                  "source_sha256": digest, "sha256": digest,
                                  "bytes": len(data), "width": 100, "height": 200})
    store(TARGET / "manifest.json", (json.dumps(manifest, indent=2) + "\n").encode())
    print(f"Verified/imported {len(sources)} unchanged rune gate PNGs in {TARGET}")


if __name__ == "__main__":
    main()
