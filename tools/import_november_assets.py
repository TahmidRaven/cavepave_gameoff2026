"""Copy the approved November handoff without changing source pixels or audio."""

import argparse
import hashlib
import json
from pathlib import Path
import shutil


ROOT = Path(__file__).resolve().parents[1]


def target(relative):
    text = relative.as_posix()
    mappings = {
        "updated_arthur/arthur_ranged/": "assets/character_animations/arthur/ranged/",
        "updated_arthur/": "assets/character_animations/arthur/frames/",
        "scar/": "assets/character_animations/scar/",
        "lumen_fly/": "assets/character_animations/lumen_fly/",
        "rats_melee_enemies/ratsman_anim/": "assets/character_animations/ratsman/idle/",
        "rats_melee_enemies/": "assets/character_visuals/rats/",
        "villagers_npc/": "assets/character_visuals/villagers/",
        "attack_icons/": "assets/ui/attack_icons/",
        "audio/": "assets/audio/",
        "environment/village_tiles/": "assets/tiles/village/",
        "environment/town_pieces/": "assets/environments/village/props/",
        "environment/forest_pieces/": "assets/environments/forest/layers/",
    }
    for source, destination in mappings.items():
        if text.startswith(source):
            return ROOT / (destination + text[len(source):])
    if text == "environment/bg_intro.webp":
        return ROOT / "assets/environments/village/bg_intro.webp"
    if text == "environment/fluttering_forest_ref.webp":
        return ROOT / "assets/environments/forest/fluttering_forest_ref.webp"
    raise ValueError("Unclassified delivery; review before importing: " + text)


def scar_frames():
    directory = ROOT / "assets/character_animations/scar"
    clips = [("idle", 0, 2, 4.0, True), ("prep", 2, 16, 12.0, False),
             ("shoot", 0, 5, 12.0, False), ("walk", 5, 19, 12.0, True)]
    lines = ['[gd_resource type="SpriteFrames" format=3]', ""]
    for name, start, stop, _speed, _loop in clips:
        for frame in range(start, stop):
            lines.append(f'[ext_resource type="Texture2D" path="res://assets/character_animations/scar/{name}/pixil-frame-{frame}.png" id="{name}_{frame}"]')
    lines += ["", "[resource]", 'resource_name = "Scar - supplied actions; prototype timing"', "animations = [{"]
    for index, (name, start, stop, speed, loop) in enumerate(clips):
        if index:
            lines.append("}, {")
        lines.append('"frames": [{')
        for frame in range(start, stop):
            if frame > start:
                lines.append("}, {")
            lines += ['"duration": 1.0,', f'"texture": ExtResource("{name}_{frame}")']
        lines += ["}],", f'"loop": {str(loop).lower()},', f'"name": &"{name}",', f'"speed": {speed}']
    lines += ["}]", ""]
    resource = directory / "scar_sprite_frames.tres"
    if resource.exists() and resource.read_text(encoding="utf-8") != "\n".join(lines):
        raise ValueError("Scar resource already differs; preserve manual edits: " + str(resource))
    resource.write_text("\n".join(lines), encoding="utf-8", newline="\n")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("source", type=Path)
    args = parser.parse_args()
    manifest = []
    reused_count = 0
    for source in sorted(args.source.rglob("*")):
        if not source.is_file():
            continue
        relative = source.relative_to(args.source)
        destination = target(relative)
        content = source.read_bytes()
        if destination.exists() and destination.read_bytes() != content:
            raise ValueError("Existing asset differs; not overwritten: " + str(destination))
        destination.parent.mkdir(parents=True, exist_ok=True)
        reused = destination.exists()
        reused_count += int(reused)
        if not reused:
            shutil.copy2(source, destination)
        assert destination.read_bytes() == content
        manifest.append({"source": "10thNov_jamAssets/" + relative.as_posix(),
                         "asset": destination.relative_to(ROOT).as_posix(), "bytes": len(content),
                         "sha256": hashlib.sha256(content).hexdigest(),
                         "source_bytes_preserved": True,
                         "license": "No license file supplied; confirm team redistribution permissions."})
    scar_frames()
    (ROOT / "assets/november_handoff_manifest.json").write_text(
        json.dumps({"source_delivery": "10thNov_jamAssets", "files": manifest}, indent=2) + "\n", encoding="utf-8", newline="\n")
    print(f"Verified {len(manifest)} unchanged source files; {reused_count} already present.")


if __name__ == "__main__":
    main()
