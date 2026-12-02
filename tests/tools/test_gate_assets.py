"""Gate-art delivery provenance; optional scenery mockups never alter these files."""
import hashlib
import json
from pathlib import Path
import unittest

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]


class GateAssetTests(unittest.TestCase):
    def test_five_original_frames_are_preserved(self):
        manifest = json.loads((ROOT / "assets/cavepave/rune_gates/manifest.json").read_text(encoding="utf-8"))
        self.assertEqual(len(manifest["files"]), 5)
        self.assertEqual({entry["source"] for entry in manifest["files"]},
                         {"gate off.png", *(f"gate_animation/pixil-frame-{i}.png" for i in range(4))})
        for entry in manifest["files"]:
            path = ROOT / entry["asset"]
            self.assertEqual(hashlib.sha256(path.read_bytes()).hexdigest(), entry["source_sha256"])
            self.assertEqual(entry["sha256"], entry["source_sha256"])
            self.assertEqual(path.stat().st_size, entry["bytes"])
            with Image.open(path) as image:
                self.assertEqual(image.size, (100, 200))

    def test_animation_references_all_four_frames_in_order(self):
        resource = (ROOT / "resources/cavepave/frames/rune_gate.tres").read_text(encoding="utf-8")
        positions = [resource.index(f"frame_{i}.png") for i in range(4)]
        self.assertEqual(positions, sorted(positions))
        self.assertEqual(resource.count('"duration": 1.0'), 4)
        self.assertIn('"loop": true', resource)


if __name__ == "__main__":
    unittest.main()
