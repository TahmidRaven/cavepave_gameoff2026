"""Import the November 28 artist handoff byte-for-byte; never edit originals."""
from pathlib import Path
import hashlib
import json
import shutil

ROOT = Path(__file__).resolve().parents[1]
DELIVERY = Path("C:/Users/raven/Downloads/xoxo")


def main():
    files = []

    def copy(folder, name, destination):
        source = DELIVERY / folder / name
        target = ROOT / "assets/cavepave/animations/combat_update" / destination
        target.parent.mkdir(parents=True, exist_ok=True)
        if target.exists():
            assert target.read_bytes() == source.read_bytes(), f"Preserve changed asset: {target}"
        else:
            shutil.copy2(source, target)
        files.append({"source": str(source), "asset": target.relative_to(ROOT).as_posix(),
                      "sha256": hashlib.sha256(target.read_bytes()).hexdigest()})
        return target.relative_to(ROOT).as_posix()

    taser = [copy("arthur Tazer", f"pixil-frame-{i}.png", f"arthur_taser/pixil-frame-{i}.png") for i in range(6)]
    groups = {"dagger": [f"dagger {i}.png" for i in range(1, 5)],
              "gun_poof": [f"gun poof {i}.png" for i in range(1, 6)],
              "mantis": ["mantis.png", *[f"mantis {i}.png" for i in range(1, 4)]],
              "sword": [f"sword {i}.png" for i in range(1, 5)],
              "taze": [f"taze {i}.png" for i in range(1, 4)]}
    effects = {key: [copy("combat effects", name, "effects/" + name) for name in names] for key, names in groups.items()}

    def clip(name, identifiers):
        frames = ", ".join('{"duration": 1.0, "texture": ExtResource("' + id + '")}' for id in identifiers)
        return '{"frames": [' + frames + '], "loop": false, "name": &"' + name + '", "speed": ' + ('10.0' if name == 'taze' else '15.0') + '}'

    arthur = ROOT / "resources/cavepave/frames/arthur.tres"
    text = arthur.read_text(encoding="utf-8")
    if '"name": &"taser"' not in text:
        declarations = '\n'.join(f'[ext_resource type="Texture2D" path="res://{path}" id="taser_{i}"]' for i, path in enumerate(taser))
        text = text.replace("[resource]", declarations + "\n\n[resource]")
        text = text.rstrip()[:-1] + ", " + clip("taser", [f"taser_{i}" for i in range(6)]) + "]\n"
        arthur.write_text(text, encoding="utf-8")
    declarations, animations = [], []
    for name, paths in effects.items():
        ids = [f"{name}_{i}" for i in range(len(paths))]
        declarations.extend(f'[ext_resource type="Texture2D" path="res://{path}" id="{id}"]' for path, id in zip(paths, ids))
        animations.append(clip(name, ids))
    (ROOT / "resources/cavepave/frames/combat_effects.tres").write_text(
        '[gd_resource type="SpriteFrames" format=3]\n\n' + "\n".join(declarations) +
        "\n\n[resource]\nanimations = [" + ",\n".join(animations) + "]\n", encoding="utf-8")
    manifest = {"delivery": "November 28 combat animation update", "transforms": "None; all 26 PNGs copied byte-for-byte",
                "frame_order": {"arthur_taser": "pixil-frame-0 through 5", "mantis": "mantis.png, mantis 1.png through 3.png",
                                "other_effects": "ascending numbered frames starting at 1"}, "files": files}
    (ROOT / "assets/cavepave/combat_update_manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print(f"Imported {len(files)} unchanged artist PNGs and registered six nonlooping clips.")


if __name__ == "__main__":
    main()
