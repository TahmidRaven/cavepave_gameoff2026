"""Checks the generated local catalogue, not the production game or artist originals."""
import hashlib
import json
from pathlib import Path
import re
import unittest

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "builds/animation-catalog"


@unittest.skipUnless((OUT / "catalog.json").is_file(), "Build the animation catalogue first")
class AnimationCatalogueTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.data = json.loads((OUT / "catalog.json").read_text(encoding="utf-8"))
        cls.entries = cls.data["entries"]

    def test_all_native_exports_and_loose_sources_are_covered(self):
        native = json.loads((OUT / "native_clips.json").read_text(encoding="utf-8"))
        self.assertTrue({item["id"] for item in native}.issubset({item["id"] for item in self.entries}))
        coverage = self.data["coverage"]
        self.assertEqual(coverage["looseSourceFiles"], coverage["coveredSourceFiles"])
        self.assertGreaterEqual(coverage["coveredSourceFiles"], 306)

    def test_identifiers_are_unique_and_attribution_is_explicit(self):
        self.assertEqual(len(self.entries), len({item["id"] for item in self.entries}))
        for entry in self.entries:
            self.assertIn(entry["origin"], ["artist", "code", "hybrid", "third-party", "unverified"])
            self.assertIn(entry["status"], ["in-use", "available", "legacy", "reference"])
            self.assertTrue(entry["recommendation"] and entry["note"] and entry["sources"])
            if entry["origin"] == "unverified":
                self.assertIn("confirm its origin", entry["note"])

    def test_all_preview_frames_fit_their_real_sheets(self):
        for entry in self.entries:
            with Image.open(OUT / entry["sheet"]) as image:
                visible = False
                for frame in entry["frames"]:
                    self.assertLessEqual(frame["x"] + frame["w"], image.width)
                    self.assertLessEqual(frame["y"] + frame["h"], image.height)
                    self.assertGreater(frame["duration"], 0)
                    box = (frame["x"], frame["y"], frame["x"] + frame["w"], frame["y"] + frame["h"])
                    visible |= image.crop(box).getbbox() is not None
                self.assertTrue(visible, entry["title"])

    def test_layers_and_expressions_do_not_claim_to_be_animation_cycles(self):
        for entry in self.entries:
            if entry["kind"] in ["layers", "expressions"]:
                self.assertEqual(entry["fps"], 0)
                self.assertFalse(entry["loop"])
                self.assertEqual(entry["status"], "reference")
        orchid = next(item for item in self.entries if "giant-orchid" in item["title"])
        self.assertEqual(orchid["kind"], "layers")
        self.assertIn("Do not animate sequentially", orchid["note"])

    def test_run_is_labelled_as_reused_walk_frames_and_hurt_is_not_wired(self):
        arthur = [item for item in self.entries if item.get("resource") == "res://resources/cavepave/frames/arthur.tres"]
        walk = next(item for item in arthur if item["animation"] == "walk")
        run = next(item for item in arthur if item["animation"] == "run")
        hurt = next(item for item in arthur if item["animation"] == "hurt")
        self.assertEqual([f["source"] for f in walk["frames"]], [f["source"] for f in run["frames"]])
        self.assertIn("not a separately drawn run", run["note"])
        self.assertEqual(hurt["status"], "available")
        self.assertEqual(hurt["kind"], "pose")

    def test_third_party_and_hybrid_work_keep_source_attribution(self):
        spark = next(item for item in self.entries if item["title"] == "Impact sparks")
        explosion = next(item for item in self.entries if item["title"] == "Bomb explosion")
        self.assertEqual(spark["origin"], "third-party")
        self.assertIn("kurohina", spark["note"])
        self.assertEqual(explosion["origin"], "third-party")
        self.assertIn("CptDrunkBear", explosion["note"])
        for identifier in ["code-canopy", "code-leaves", "code-hop", "code-hit-flash", "code-lumen-bob"]:
            self.assertEqual(next(item for item in self.entries if item["id"] == identifier)["origin"], "hybrid")

    def test_artist_slashes_replace_the_retired_procedural_previews(self):
        self.assertNotIn("code-gale_cleave", {item["id"] for item in self.entries})
        self.assertNotIn("code-enemy-slash", {item["id"] for item in self.entries})
        effects = {item["animation"] for item in self.entries
                   if item.get("resource") == "res://resources/cavepave/frames/combat_effects.tres" and item["origin"] == "artist"}
        self.assertTrue({"sword", "dagger", "mantis"}.issubset(effects))

    def test_loose_frame_timing_is_marked_suggested(self):
        for entry in self.entries:
            if entry["id"].startswith("loose-"):
                self.assertIn("Suggested", entry["timing"])

    def test_artist_source_bytes_are_unchanged(self):
        for name in ["assets/cavepave/manifest.json", "assets/november_handoff_manifest.json"]:
            for item in json.loads((ROOT / name).read_text(encoding="utf-8"))["files"]:
                actual = hashlib.sha256((ROOT / item["asset"]).read_bytes()).hexdigest()
                self.assertEqual(actual, item["sha256"], item["asset"])

    def test_offline_page_embeds_all_data_and_art(self):
        html = (OUT / "index.html").read_text(encoding="utf-8")
        payload = re.search(r"window\.CAVE_PAVE_CATALOGUE=(.*?);</script>", html).group(1)
        data = json.loads(payload)
        self.assertEqual(len(data["entries"]), len(self.entries))
        self.assertTrue(all(item["sheet"].startswith("data:image/png;base64,") for item in data["entries"]))
        self.assertNotIn('src="app.js"', html)
        self.assertNotIn('href="styles.css"', html)
        self.assertIn("data:font/ttf;base64,", html)


if __name__ == "__main__":
    unittest.main()
