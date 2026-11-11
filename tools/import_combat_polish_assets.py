"""Import the selected CC0 originals and reproducible presentation derivatives.

Downloads are cached outside the runtime tree; reruns never replace differing
project files. No source handoff files or audio are touched.
"""

from __future__ import annotations

import hashlib
import io
import json
from pathlib import Path
import urllib.request
import zipfile

from PIL import Image, ImageDraw


ROOT = Path(__file__).resolve().parents[1]
CACHE = ROOT / "builds" / "asset-sources"
TARGET = ROOT / "assets" / "external" / "combat_polish"
SOURCES = {
    "kenney": {
        "creator": "Kenney Vleugels / Kenney",
        "page": "https://opengameart.org/content/roguelike-caves-dungeons-pack",
        "url": "https://opengameart.org/sites/default/files/Roguelike%20Cave%20pack.zip",
        "cache": "roguelike-cave.zip",
    },
    "spark": {
        "creator": "kurohina",
        "page": "https://opengameart.org/content/spark-effect",
        "url": "https://opengameart.org/sites/default/files/spark_sprite_strip9.png",
        "cache": "spark_sprite_strip9.png",
    },
    "explosion": {
        "creator": "CptDrunkBear",
        "page": "https://opengameart.org/content/pixel-explosion",
        "url": "https://opengameart.org/sites/default/files/explosion_sprites.zip",
        "cache": "explosion_sprites.zip",
    },
}
SOURCE_HASHES = {
    "kenney": "8ee0f7ce911e7bc0c425e98783058870d0a49572440ab0b89a5f44e68b74f0bf",
    "spark": "dfd8156433c0b1942ac2c48484435c4c97807e88f05ae7b5cc7bd97606a7e26d",
    "explosion": "770de2210b9f782aa5276f82bda20cf9a5bd3fcd4511f09b2a054f34c7edf3c6",
}


def digest(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def write_once(path: Path, data: bytes) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    if path.exists():
        if path.read_bytes() != data:
            raise RuntimeError(f"Refusing to overwrite differing file: {path}")
    else:
        path.write_bytes(data)


def png(image: Image.Image) -> bytes:
    stream = io.BytesIO()
    image.save(stream, format="PNG")
    return stream.getvalue()


def main() -> None:
    CACHE.mkdir(parents=True, exist_ok=True)
    manifest: dict = {"license": "CC0-1.0", "files": [], "sources": {}}

    def store(relative: str, data: bytes, source: str, change: str = "Unmodified source bytes") -> None:
        write_once(TARGET / relative, data)
        manifest["files"].append({"path": relative, "bytes": len(data), "sha256": digest(data),
                                  "source": source, "modification": change})

    data: dict[str, bytes] = {}
    for key, source in SOURCES.items():
        cached = CACHE / source["cache"]
        if cached.exists():
            payload = cached.read_bytes()
        else:
            with urllib.request.urlopen(source["url"], timeout=60) as response:
                payload = response.read()
        if digest(payload) != SOURCE_HASHES[key]:
            raise RuntimeError(f"Source hash mismatch: {source['url']}; refusing import")
        write_once(cached, payload)
        data[key] = payload
        manifest["sources"][key] = {**source, "bytes": len(data[key]), "sha256": digest(data[key]),
                                     "license": "CC0-1.0"}

    with zipfile.ZipFile(io.BytesIO(data["kenney"])) as archive:
        sheet_bytes = archive.read("Spritesheet/roguelikeDungeon_transparent.png")
        store("kenney_cave/roguelikeDungeon_transparent.png", sheet_bytes, "kenney")
        store("kenney_cave/License.txt", archive.read("License.txt"), "kenney")
        sheet = Image.open(io.BytesIO(sheet_bytes)).convert("RGBA")
        # Atlas spacing is 16px tiles with a 1px gap. Preserve the original atlas;
        # only the large-hole derivative below is painted on a copied region.
        broken = sheet.crop((11 * 17, 3 * 17, 11 * 17 + 16, 3 * 17 + 16))
        hole_color = sheet.getpixel((12 * 17 + 8, 3 * 17 + 8))
        draw = ImageDraw.Draw(broken)
        opening = [(3, 3), (6, 3), (6, 2), (10, 2), (10, 3), (13, 3), (13, 7),
                   (12, 7), (12, 12), (9, 12), (9, 13), (4, 13), (4, 11), (2, 11), (2, 6), (3, 6)]
        draw.polygon(opening, fill=hole_color)
        draw.line([(3, 5), (3, 3), (6, 3), (6, 2), (10, 2)], fill=(111, 126, 128, 255))
        draw.line([(12, 8), (12, 12), (9, 12), (9, 13), (4, 13)], fill=(69, 81, 84, 255))
        store("derived/broken_floor.png", png(broken), "kenney",
              "Copy tile (11,3), enlarge jagged opening with original hole color from tile (12,3); add pixel rim")

    store("kurohina/spark_sprite_strip9.png", data["spark"], "spark")
    original = Image.open(io.BytesIO(data["spark"])).convert("RGBA")
    neutral = Image.new("RGBA", original.size, (255, 255, 255, 0))
    neutral.putalpha(original.getchannel("A"))
    store("derived/spark_neutral.png", png(neutral), "spark",
          "RGB set to white for runtime tinting; original alpha, 9 frames, order and duplicates preserved")

    with zipfile.ZipFile(io.BytesIO(data["explosion"])) as archive:
        for index in range(15):
            name = f"explosion_sprites/explosion_{index}.png"
            store(f"cpt_drunk_bear/explosion_{index:02d}.png", archive.read(name), "explosion")

    write_once(TARGET / "manifest.json", (json.dumps(manifest, indent=2) + "\n").encode())
    print(f"Verified/imported {len(manifest['files'])} licensed files and derivatives into {TARGET}")


if __name__ == "__main__":
    main()
