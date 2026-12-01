"""Build the current working tree into a checked, local HTML5 demo ZIP.

The isolated source snapshot includes uncommitted runtime work. No art is changed,
no Git commit is created, and no upload/publication is performed.
"""
from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
RUNTIME_DIRS = ("assets", "resources", "scenes", "scripts", "shaders")
ROOT_FILES = ("project.godot", "export_presets.cfg", "icon.svg", "CREDITS.md")
ANSI = re.compile(r"\x1b\[[0-9;]*m")
PR3_AUTHORING_FAILURES = {
    "test_all_source_sprite_transforms_including_eight_rotations",
    "test_cave_terrain_and_hazards_translate_without_getting_filled",
    "test_only_layout_gutters_and_cave_door_cells_change",
}


def known_pr3_godot_failure(label: str, exit_code: int, errors: list[str]) -> bool:
    return (label in {"test_connected_world", "packed-test_connected_world"}
            and exit_code == 1
            and errors == ["ERROR: FAIL: Every safe navigation tile belongs to one connected component"])


def known_pr3_authoring_failures(exit_code: int, text: str) -> list[str]:
    failures = re.findall(r"^FAIL: (\w+) \(test_connected_layout\.ConnectedLayoutTest\.\1\)$", text, re.M)
    summary = re.search(r"^FAILED \(failures=(\d+)(?:, skipped=\d+)?\)$", text, re.M)
    if (exit_code == 1 and len(failures) == 3 and set(failures) == PR3_AUTHORING_FAILURES
            and summary and int(summary[1]) == 3 and not re.search(r"^ERROR:", text, re.M)):
        return failures
    return []


def sha(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def hashes(root: Path) -> dict[str, str]:
    paths = [root / name for name in ROOT_FILES]
    for directory in RUNTIME_DIRS:
        paths.extend(path for path in (root / directory).rglob("*") if path.is_file())
    return {path.relative_to(root).as_posix(): sha(path) for path in sorted(paths)}


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", default="T:/GODOT/Godot_v4.7.2-stable_win64_console.exe")
    parser.add_argument("--name", default="CavePave-playable-demo-" + datetime.now().strftime("%Y-%m-%d") + "-html5")
    parser.add_argument("--allow-pr3-baseline", action="store_true",
                        help="Record only the exact accepted PR #3 graph/snapshot failures; all new failures still block")
    args = parser.parse_args()
    if Path(args.name).name != args.name:
        raise SystemExit("Use a build name, not a path.")
    build_root = ROOT / "builds"
    archive = build_root / (args.name + ".zip")
    web = build_root / args.name
    if archive.exists() or web.exists():
        raise SystemExit(f"Preserving existing build. Choose a different --name: {args.name}")
    log_dir = build_root / (args.name + "-qa")
    log_dir.mkdir(parents=True, exist_ok=False)
    web.mkdir()
    temp_root = Path(os.environ.get("LOCALAPPDATA", str(Path.home() / "AppData/Local"))) / "Temp/opencode"
    temp_root.mkdir(parents=True, exist_ok=True)
    stage = Path(tempfile.mkdtemp(prefix="cavepave-release-", dir=temp_root))
    before = hashes(ROOT)
    print("Source snapshot:", stage, flush=True)
    for directory in (*RUNTIME_DIRS, "tests"):
        shutil.copytree(ROOT / directory, stage / directory, ignore=shutil.ignore_patterns("__pycache__"))
    for name in ROOT_FILES:
        shutil.copy2(ROOT / name, stage / name)
    assert hashes(stage) == before, "Snapshot does not match the working tree"

    def run(label: str, arguments: list[str], timeout=120, strict=False) -> dict:
        command = [args.godot, "--path", str(stage), *arguments]
        try:
            result = subprocess.run(command, cwd=stage, capture_output=True, text=True, timeout=timeout)
        except subprocess.TimeoutExpired as error:
            partial = "".join(value.decode(errors="replace") if isinstance(value, bytes) else value or ""
                              for value in (error.stdout, error.stderr))
            (log_dir / (label + ".log")).write_text(ANSI.sub("", partial) + f"\nTIMEOUT after {timeout}s\n", encoding="utf-8")
            raise RuntimeError(f"{label} exceeded {timeout}s. See {log_dir / (label + '.log')}") from error
        text = ANSI.sub("", result.stdout + result.stderr)
        (log_dir / (label + ".log")).write_text(text, encoding="utf-8")
        errors = [line for line in text.splitlines() if "SCRIPT ERROR:" in line or ("ERROR:" in line and "resources still in use at exit" not in line)]
        warnings = [line for line in text.splitlines() if "WARNING:" in line or "resources still in use at exit" in line]
        known = args.allow_pr3_baseline and not strict and known_pr3_godot_failure(label, result.returncode, errors)
        if (result.returncode or errors or (strict and warnings)) and not known:
            messages = errors or warnings
            raise RuntimeError(f"{label} failed (exit {result.returncode}, {len(messages)} messages): {messages[:8]}. See {log_dir / (label + '.log')}")
        if known:
            print(f"Known PR #3 baseline failure recorded: {label}", flush=True)
        return {"check": label, "exit_code": result.returncode,
                "status": "known-baseline-failure" if known else "passed", "known_baseline_errors": errors if known else [],
                "summary": [line for line in text.splitlines() if "PASS:" in line], "warnings": warnings,
                "command": command}

    run("fresh-import", ["--headless", "--editor", "--import"], strict=True)
    # This source snapshot has no old generated catalogue, so catalogue-only
    # checks skip themselves; terrain and delivery checks run on shipped bytes.
    authoring_command = [sys.executable, "-m", "unittest", "discover", "-s", "tests/tools", "-q"]
    authoring = subprocess.run(authoring_command, cwd=stage, capture_output=True, text=True, timeout=60)
    authoring_text = authoring.stdout + authoring.stderr
    (log_dir / "connected-layout-authoring.log").write_text(authoring_text, encoding="utf-8")
    authoring_known = known_pr3_authoring_failures(authoring.returncode, authoring_text) if args.allow_pr3_baseline else []
    if authoring.returncode and not authoring_known:
        raise RuntimeError(f"Connected-layout authoring checks failed. See {log_dir / 'connected-layout-authoring.log'}")
    authoring_count = int(re.search(r"Ran (\d+) tests?", authoring_text)[1])
    skipped_match = re.search(r"skipped=(\d+)", authoring_text)
    authoring_skipped = int(skipped_match[1]) if skipped_match else 0
    authoring_passed = authoring_count - authoring_skipped - len(authoring_known)
    print(f"Snapshot authoring checks: {authoring_passed} passed, {len(authoring_known)} known PR #3 failures, {authoring_skipped} catalogue-only skips", flush=True)
    suites = sorted((stage / "tests").rglob("test_*.gd"))
    def test(path: Path):
        relative = path.relative_to(stage).as_posix()
        result = run(path.stem, ["--headless", "--fixed-fps", "60", "--script", "res://" + relative])
        result["suite"] = relative
        return result
    with ThreadPoolExecutor(max_workers=3) as pool:
        results = list(pool.map(test, suites))
    print(f"Source regression suites: {sum(item['status'] == 'passed' for item in results)}/{len(suites)} passed; "
          f"{sum(item['status'] == 'known-baseline-failure' for item in results)} known PR #3 failures", flush=True)
    run("web-export", ["--headless", "--export-release", "Web", str(web / "index.html")], strict=True)
    # Exercise the actual exported resources/bytecode, not a second source launch.
    packed_checks = []
    for relative in ("world/test_main_screen", "world/test_dialogue_occlusion", "world/test_foliage_shaders",
                     "world/test_village_house_bounds", "world/test_connected_world", "world/test_maze_camera", "world/test_puddle_interaction", "world/test_water_shaders",
                     "world/test_boat_opening", "world/test_camera_transitions", "world/test_depths_village_join", "world/test_haze_placement", "world/test_marked_enemy_placements", "world/test_character_boundaries", "world/test_menu_resume",
                     "combat/test_artist_combat_update"):
        name = Path(relative).name
        script = stage / "tests" / (relative + ".gd")
        packed_checks.append(run("packed-" + name, ["--main-pack", str(web / "index.pck"),
            "--audio-driver", "Dummy", "--fixed-fps", "60", "--disable-vsync", "--script", script.as_posix(),
            "--", str(log_dir / "captures" / name)], timeout=240 if name == "test_connected_world" else 90))
    print(f"Exported-PCK rendered checks: {sum(item['status'] == 'passed' for item in packed_checks)}/{len(packed_checks)} passed; "
          f"{sum(item['status'] == 'known-baseline-failure' for item in packed_checks)} known PR #3 failures", flush=True)
    for source, name in [(ROOT / "CREDITS.md", "CREDITS.md"),
                         (ROOT / "assets/external/combat_polish/kenney_cave/License.txt", "KENNEY_LICENSE.txt")]:
        shutil.copy2(source, web / name)
    # Keep the established, checked engine notice without downloading new files.
    engine_license = ROOT / "builds/cavepave-html5/GODOT_LICENSE.txt"
    if not engine_license.is_file():
        engine_license = ROOT / "builds/itch-html5/GODOT_LICENSE.txt"
    if not engine_license.is_file():
        raise RuntimeError("Godot MIT notice missing; do not package without the engine notice")
    shutil.copy2(engine_license, web / "GODOT_LICENSE.txt")
    (web / "README.txt").write_text(
        "CavePave - PLAYABLE DEMO\n\n"
        "Browser build: host this folder over HTTP/HTTPS, or upload the ZIP as an\n"
        "HTML game on itch.io and select index.html. Double-clicking index.html\n"
        "from a file:// URL is not a supported WebAssembly launch method.\n\n"
        "START opens Arthur and Ker's boat-side introduction with large talking portraits.\n"
        "E advances dialogue and interacts. Walk east from the shore through the\n"
        "caves to the village, grove, wheat maze and field. E talks/challenges;\n"
        "area joins need no interaction key. Each area stays a separate Godot scene.\n"
        "Scar occupies the upper maze chamber, Haze the far end of the long wheat room,\n"
        "and Thrantis the southern village clearing. Each is an editable area-scene\n"
        "character node. Encounters remain repeatable.\n"
        "The camera keeps a consistent exploration scale without per-scene clamps.\n"
        "Exposed doorway collision corners are beveled so Arthur does not catch\n"
        "at the Depths/Village join. The proposed visual framing is not applied.\n"
        "Movement: WASD/arrows. Exploration: Shift run, Space hop.\n"
        "Combat: J/K spells, L weapon, Space/R shuffle. Esc menu; M music mute.\n\n"
        "Updated Arthur taser and artist combat effects are included.\n"
        "Cavern/depths puddles are safe; walking through them creates shader ripples.\n"
        "Haze/Thrantis use the existing encounter mechanics; unique boss AI, shops\n"
        "and save-to-disk progression are not implemented in this prototype.\n"
        + ("\nKnown PR #3 baseline failures are recorded in the build manifest, not reported\n"
           "as passes: one navigation-graph check and three old authoring snapshots.\n" if authoring_known else "")
        + "Nothing has been uploaded or published by this build process.\n",
        encoding="utf-8")
    with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as output:
        for path in sorted(web.iterdir()):
            if path.is_file() and path.suffix != ".import":
                output.write(path, path.name)
    with zipfile.ZipFile(archive) as check:
        assert check.testzip() is None, "ZIP CRC failure"
        required = {"index.html", "index.js", "index.pck", "index.wasm", "CREDITS.md", "GODOT_LICENSE.txt", "KENNEY_LICENSE.txt", "README.txt"}
        assert required.issubset(check.namelist())
        assert all("/" not in name for name in check.namelist()), "ZIP must have index.html at its root"
    if hashes(ROOT) != before:
        raise RuntimeError("Runtime source changed during the build; review the snapshot before handing it off")
    after_import = hashes(stage)
    manifest = {"name": args.name, "engine": "Godot 4.7.2 stable", "built_at": datetime.now().isoformat(),
        "source": "Isolated copy of the current uncommitted working tree; no commit or upload",
        "base_commit": subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip(),
        "runtime_source_fingerprint": hashlib.sha256(json.dumps(before, sort_keys=True).encode()).hexdigest(),
        "runtime_files": before, "built_runtime_files": after_import,
        "import_metadata_changes": [name for name in before if before[name] != after_import.get(name)],
        "snapshot_directory": str(stage), "zip": archive.name, "zip_bytes": archive.stat().st_size,
        "zip_sha256": sha(archive), "web_files": {path.name: sha(path) for path in web.iterdir() if path.is_file()},
        "tests": results, "packed_rendered_checks": packed_checks,
        "accepted_pr3_baseline": args.allow_pr3_baseline,
        "authoring_checks": {"command": authoring_command, "exit_code": authoring.returncode, "test_count": authoring_count,
                             "passed": authoring_passed, "skipped": authoring_skipped, "known_baseline_failures": authoring_known},
        "limits": ["Known accelerated ObjectDB/resource teardown warnings are retained in the logs",
                   "Native exported-PCK rendering is not a full WebAssembly/hosted-iframe gameplay test",
                   "No human audio/balance or final redistribution approval; no publication performed"]}
    manifest_path = archive.with_suffix(".build.json")
    manifest_path.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print("ZIP:", archive, flush=True)
    print("Bytes:", manifest["zip_bytes"], flush=True)
    print("SHA256:", manifest["zip_sha256"], flush=True)
    print("Manifest:", manifest_path, flush=True)


if __name__ == "__main__":
    main()
