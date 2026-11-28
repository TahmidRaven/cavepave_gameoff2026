"""The new delivery must retain exact source bytes and ordered native clips."""
from pathlib import Path
import hashlib
import json
import re
import unittest

ROOT = Path(__file__).resolve().parents[2]


class CombatDeliveryTest(unittest.TestCase):
    def test_all_26_pngs_match_manifest(self):
        manifest = json.loads((ROOT / "assets/cavepave/combat_update_manifest.json").read_text())
        self.assertEqual(len(manifest["files"]), 26)
        for record in manifest["files"]:
            asset = ROOT / record["asset"]
            self.assertEqual(hashlib.sha256(asset.read_bytes()).hexdigest(), record["sha256"])
            if Path(record["source"]).is_file():
                self.assertEqual(asset.read_bytes(), Path(record["source"]).read_bytes())

    def test_effect_order_and_nonlooping_resources(self):
        text = (ROOT / "resources/cavepave/frames/combat_effects.tres").read_text()
        self.assertEqual(len(re.findall(r'\[ext_resource ', text)), 20)
        self.assertEqual(text.count('"loop": false'), 5)
        for name, count in {"dagger": 4, "gun_poof": 5, "mantis": 4, "sword": 4, "taze": 3}.items():
            self.assertIn(f'"name": &"{name}"', text)
            for i in range(count):
                self.assertIn(f'id="{name}_{i}"', text)
        self.assertIn('effects/mantis.png" id="mantis_0"', text)

    def test_current_branding(self):
        self.assertIn('config/name="CavePave"', (ROOT / "project.godot").read_text())
        self.assertIn('text = "CavePave"', (ROOT / "scenes/ui/main_screen.tscn").read_text())
