"""Build a local, read-only animation provenance/review catalogue.

Run export_animation_catalog.gd first (with rendering for procedural captures).
No source PNG, game resource, or in-game choice is changed by this tool.
"""
from __future__ import annotations

import hashlib
import base64
import copy
import json
import re
from collections import defaultdict
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "builds/animation-catalog"


def natural(path):
    return [int(part) if part.isdigit() else part.lower() for part in re.split(r"(\d+)", str(path))]


def pretty(value):
    return value.replace("_", " ").replace("pixil", "Pixil").strip().title()


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def make_sheet(identifier, paths):
    images = [Image.open(path).convert("RGBA") for path in paths]
    width, height = max(im.width for im in images), max(im.height for im in images)
    columns = min(8, len(images))
    sheet = Image.new("RGBA", (width * columns, height * ((len(images) + columns - 1) // columns)))
    frames = []
    for index, (image, path) in enumerate(zip(images, paths)):
        x, y = index % columns * width, index // columns * height
        sheet.paste(image, (x, y))
        frames.append({"x": x, "y": y, "w": image.width, "h": image.height, "duration": 1,
                       "source": path.relative_to(ROOT).as_posix()})
    destination = "generated/" + identifier + ".png"
    sheet.save(OUT / destination)
    return {"id": identifier, "sheet": destination, "frames": frames, "width": width, "height": height}


def main():
    native = json.loads((OUT / "native_clips.json").read_text(encoding="utf-8"))
    artist = {}
    for manifest in ["assets/november_handoff_manifest.json", "assets/cavepave/manifest.json", "assets/cavepave/combat_update_manifest.json"]:
        for record in json.loads((ROOT / manifest).read_text(encoding="utf-8"))["files"]:
            artist[record["asset"]] = record
    artist_hashes = {record["sha256"] for record in artist.values()}

    def provenance(paths):
        paths = [path.removeprefix("res://").split("::")[0] for path in paths]
        if any("assets/external/combat_polish" in path for path in paths):
            return "third-party"
        if paths and all(path in artist or ((ROOT / path).is_file() and digest(ROOT / path) in artist_hashes) for path in paths):
            return "artist"
        return "unverified"

    titles = {"arthur": "Arthur", "haze": "Haze", "ker": "Ker", "thrantis": "Thrantis", "lumen": "Lumen fly",
              "npc_one": "Villager one", "npc_two": "Villager two", "boat": "Lantern boat", "puddle": "Cave puddle"}
    active_arthur = {"idle", "walk", "run", "jump", "attack", "ranged", "taser"}
    entries = []
    covered = set()
    sequence_map = {}
    for clip in native:
        entry = dict(clip)
        if not clip.get("native"):
            entry.update(recommendation="Use with its gameplay controller", timing="Captured from native Godot rendering", aliases=[])
            entries.append(entry)
            continue
        resource, animation = clip["resource"], clip["animation"]
        key = Path(resource).stem
        sources = [frame["source"] for frame in clip["frames"]]
        covered.update(sources)
        entity = titles.get(key, pretty(key))
        if "/character_animations/arthur/" in resource or "/character_visuals/arthur_" in resource:
            entity = "Arthur"
        elif "/character_animations/haze/" in resource or "/character_visuals/haze_" in resource:
            entity = "Haze"
        elif "/character_animations/ker/" in resource:
            entity = "Ker"
        entry.update(origin=provenance(sources), kind="pose" if len(clip["frames"]) == 1 else "animation",
                     timing="Exact FPS and frame durations from Godot SpriteFrames", status="legacy", aliases=[], sources=[resource],
                     group=entity if entity in ["Arthur", "Haze", "Ker", "Thrantis", "Scar"] else "Environment & NPCs",
                     title=entity + " · " + pretty(animation), note="Earlier resource retained for comparison; prefer the current delivery unless intentionally restoring it.",
                     recommendation="Prefer the current resource")
        if "resources/cavepave/frames/" in resource:
            entry["status"] = "in-use"
            entry["note"] = "Current native SpriteFrames resource used by the playable demo."
            entry["recommendation"] = "Use this current resource"
            if key == "arthur":
                entry["status"] = "in-use" if animation in active_arthur else "available"
                if animation == "hurt":
                    entry.update(note="One supplied hurt pose, not an animated cycle. Registered, but damage currently uses a tint flash instead of this clip.", recommendation="Available pose; needs hit-animation wiring")
                elif animation == "run":
                    entry["note"] = "Same six artist walk frames, played at 15 FPS. This is faster playback, not a separately drawn run cycle."
                elif animation == "jump":
                    entry["note"] = "One earlier artist jump pose retained as a fallback. Actual hop motion and shadow are coded; inspect Arthur top-down hop under Artist + code."
            if key in ["haze", "thrantis"]:
                entry["note"] += " The opponent currently shares the Scar mechanical encounter template; distinct frames do not imply distinct AI."
            if key == "combat_effects":
                entry.update(group="Artist combat effects", title="Combat · " + pretty(animation),
                             note="November 28 artist handoff, unchanged PNG bytes. Triggered by weapon impacts, projectile spell casts or slash field impacts; hit timing remains gameplay-owned.")
            if key == "haze":
                entry["note"] += (" Idle/prep are deliberately split out of the 11-frame source folder." if animation in ["idle", "prep"]
                                  else " Slash canvas is 150×150 versus 100×100 idle; keep the clip-specific ground anchor.")
            if key.endswith("_card"):
                entry.update(group="Entry cards", title=pretty(key.removesuffix("_card")) + " encounter entry", kind="animation",
                             note="Artist's animated 600×200 character-entry banner. Not a spell icon or a combat attack animation.", recommendation="Use for encounter introductions, not spell slots")
        elif "/scar/" in resource:
            entry.update(group="Scar", title="Scar · " + pretty(animation), status="available" if animation == "walk" else "in-use",
                         recommendation="Available; wire the walk clip" if animation == "walk" else "Use this current Scar resource",
                         note="Artist's earlier Scar delivery remains the current Scar artwork. " + ("The patrol changes position but does not currently select this walk clip." if animation == "walk" else "Used by the forest NPC or battle actor."))
        elif "resources/combat/presentation" in resource:
            entry.update(group="Third-party VFX", title="Impact sparks" if animation == "spark" else "Bomb explosion", status="in-use", origin="third-party",
                         note=("kurohina CC0 spark frames with a white-tintable import transform; original third-party artwork." if animation == "spark"
                               else "CptDrunkBear CC0 explosion frames; original third-party artwork."), recommendation="Reusable CC0 effect; retain source credit")
        if animation == "review":
            entry.update(kind="reference", status="reference", title="Arthur mixed-frame review strip",
                         note="A review resource combining different actions. Do not play the full strip as one gameplay animation.", recommendation="Reference only; use the separated clips")
        entries.append(entry)

    # Prefer current clips when attaching duplicate archive directories.
    for entry in sorted(entries, key=lambda item: item["status"] != "in-use"):
        paths = [ROOT / frame["source"] for frame in entry["frames"] if frame.get("source")]
        if paths and all(path.is_file() for path in paths):
            sequence_map.setdefault(tuple(digest(path) for path in paths), entry)

    bases = ["assets/cavepave/animations", "assets/character_animations",
             "assets/cavepave/combat_cards", "assets/cavepave/tiles_and_props/props/beach_assets/boat",
             "assets/cavepave/tiles_and_props/current_tile_sets/beach_set/cave_puddles",
             "assets/cavepave/tiles_and_props/current_tile_sets/beach_set/pit_sprites"]
    groups = defaultdict(list)
    for base in bases:
        for path in (ROOT / base).rglob("*.png"):
            groups[path.parent].append(path)
    all_source_files = set()
    for folder, files in sorted(groups.items(), key=lambda pair: natural(pair[0])):
        files.sort(key=natural)
        relative = folder.relative_to(ROOT).as_posix()
        relative_files = [path.relative_to(ROOT).as_posix() for path in files]
        all_source_files.update(relative_files)
        if set(relative_files).issubset(covered):
            continue
        signature = tuple(digest(path) for path in files)
        if signature in sequence_map:
            sequence_map[signature]["aliases"].append(relative)
            covered.update(relative_files)
            continue
        identifier = "loose-" + hashlib.sha256(relative.encode()).hexdigest()[:14]
        entry = make_sheet(identifier, files)
        name = relative.split("/")[-1]
        character = next((name for name in ["arthur", "haze", "thrantis", "ratsman", "ker", "lumen"] if name in relative), None)
        label = pretty(character) if character else "Environment & NPCs"
        is_legacy = "/cavepave/" not in relative
        entry.update(title=pretty(name), group=label, origin=provenance(relative_files), kind="pose" if len(files) == 1 else "animation",
                     fps=8, loop=True, native=False, status="legacy" if is_legacy else "available", sources=["res://" + relative + "/"], aliases=[],
                     timing="Suggested 8 FPS preview only; no authored SpriteFrames timing exists for this source folder",
                     note="Source frames are present but this sequence is not wired into the current game. Build a SpriteFrames resource and set anchors/timing before use.",
                     recommendation="Prefer current delivery" if is_legacy else "Available artist sequence; needs integration")
        if "hurt" in relative or "death" in relative:
            entry["note"] += " The source combines hurt/death in its name; confirm the intended split with the artist rather than assuming a full death cycle."
        if "pit_sprites" in relative:
            entry.update(title="Pit emergence frames", note="Unused 50×250 source sequence. Preview FPS is suggested, and the intended actor/placement needs artist confirmation.")
        entries.append(entry)
        sequence_map[signature] = entry
        covered.update(relative_files)

    # Explain static deliveries that can otherwise be mistaken for animations.
    static_groups = [("Layered giant-orchid scenery", "assets/cavepave/tiles_and_props/props/forest_assets/giant_orchid", "Do not animate sequentially. These are layered landscape illustration components; their composition order needs art direction."),
                     ("Layered title illustration", "assets/cavepave/title_screen/title_screen_backdrop", "Separate compositing layers, not animation frames. The title scene chooses layers and opacity; never cycle them as character animation.")]
    for title, relative, note in static_groups:
        paths = sorted((ROOT / relative).glob("*.png"), key=natural)
        entry = make_sheet("reference-" + hashlib.sha256(relative.encode()).hexdigest()[:12], paths)
        entry.update(title=title, group="Static references", origin="artist", kind="layers", fps=0, loop=False, native=False,
                     status="reference", sources=["res://" + relative + "/"], aliases=[], timing="Static layers; no animation timing", note=note, recommendation="Compose as scenery; do not play as a flipbook")
        entries.append(entry)
    portrait_root = ROOT / "assets/cavepave/talking_sprites"
    portraits = defaultdict(list)
    for path in portrait_root.rglob("*.png"):
        key = path.parent.name.removesuffix("_sprites") if path.parent != portrait_root else ("thrantis" if path.stem.startswith("thrantis") else path.stem)
        portraits[key].append(path)
    for key, paths in portraits.items():
        paths.sort(key=natural)
        entry = make_sheet("portrait-" + key, paths)
        entry.update(title=pretty(key) + " dialogue art", group="Static references", origin="artist", kind="expressions", fps=0, loop=False, native=False,
                     status="reference", sources=["res://" + p.relative_to(ROOT).as_posix() for p in paths], aliases=[], timing="Static expression selection, not lip-sync animation",
                     note="Choose an expression for dialogue. These are not a mouth-animation sequence. Wabbles contains several figures in one source image." if key == "wabbles" else "Choose an expression for dialogue; these images are not automatically an animated talking cycle.", recommendation="Use as dialogue portraits, not world actor animation")
        entries.append(entry)

    for entry in entries:
        if entry["origin"] == "unverified":
            entry["note"] += " Provenance could not be mapped to either supplied manifest. Do not assume team approval; confirm its origin before external reuse."
        entry["sourceDelivery"] = sorted({artist[path]["source"].split("!")[0] for path in [frame.get("source", "") for frame in entry["frames"]] if path in artist})
        entry["frameCount"] = len(entry["frames"])
    priority = {"in-use": 0, "available": 1, "legacy": 2, "reference": 3}
    entries.sort(key=lambda item: (priority[item["status"]], item["group"] != "Arthur", item["group"], item["title"]))
    missing = sorted(all_source_files - covered)
    assert not missing, missing
    # Validate all generated frame rectangles and original references.
    for entry in entries:
        with Image.open(OUT / entry["sheet"]) as image:
            for frame in entry["frames"]:
                assert frame["x"] + frame["w"] <= image.width and frame["y"] + frame["h"] <= image.height, entry["id"]
                if frame.get("source"):
                    assert (ROOT / frame["source"]).is_file(), frame["source"]
    data = {"title": "CavePave animation library", "entries": entries,
            "coverage": {"looseSourceFiles": len(all_source_files), "coveredSourceFiles": len(all_source_files & covered),
                         "nativeClips": sum(bool(item.get("native")) for item in entries), "catalogueEntries": len(entries),
                         "duplicateFolders": sum(len(item["aliases"]) for item in entries)},
            "notes": ["This is a local technical selection guide, not an asset redistribution license.",
                      "Artist artwork, runtime code and third-party CC0 effects are classified separately.",
                      "Review choices are stored only in this browser; they do not enable, disable or delete anything in the game.",
                      "Loose-frame playback rates are suggestions, not claimed artist-authored timing. Native clips use their actual Godot timing."]}
    (OUT / "catalog.json").write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
    # Also produce one portable, offline HTML file: no server or source-drive access required.
    portable = copy.deepcopy(data)
    for entry in portable["entries"]:
        entry["sheet"] = "data:image/png;base64," + base64.b64encode((OUT / entry["sheet"]).read_bytes()).decode()
    source = ROOT / "tools/animation_catalog"
    html = (source / "index.html").read_text(encoding="utf-8")
    css = (source / "styles.css").read_text(encoding="utf-8")
    font = "data:font/ttf;base64," + base64.b64encode((ROOT / "assets/fonts/m5x7.ttf").read_bytes()).decode()
    css = css.replace("../../assets/fonts/m5x7.ttf", font)
    js = (source / "app.js").read_text(encoding="utf-8")
    html = html.replace('<link rel="stylesheet" href="styles.css">', "<style>" + css + "</style>")
    html = html.replace('<script defer src="app.js"></script>', "")
    payload = json.dumps(portable, separators=(",", ":")).replace("<", "\\u003c")
    html = html.replace("</body>", "<script>window.CAVE_PAVE_CATALOGUE=" + payload + ";</script><script>" + js.replace("</script", "<\\/script") + "</script></body>")
    (OUT / "index.html").write_text(html, encoding="utf-8")
    print(json.dumps(data["coverage"], indent=2))
    print("Offline page:", OUT / "index.html")


if __name__ == "__main__":
    main()
