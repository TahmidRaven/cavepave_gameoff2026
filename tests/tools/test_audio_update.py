"""Updated audio provenance checks; do not require the external delivery folder."""
import hashlib
import json
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[2]


class AudioUpdateTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.manifest = json.loads((ROOT / "assets/cavepave/audio_update/manifest.json").read_text(encoding="utf-8"))

    def test_complete_handoff_and_verified_runtime_bytes(self):
        entries = self.manifest["files"]
        self.assertEqual(len(entries), 24)
        self.assertEqual(len({item["source"] for item in entries}), 24)
        self.assertEqual(len({item["asset"] for item in entries}), 24)
        for item in entries:
            data = (ROOT / item["asset"]).read_bytes()
            self.assertEqual(hashlib.sha256(data).hexdigest(), item["sha256"], item["asset"])
            self.assertEqual(len(data), item["bytes"])
            self.assertEqual((item["sample_rate"], item["channels"], item["sample_width"]), (44100, 2, 3))

    def test_short_effects_preserve_exact_delivered_bytes(self):
        effects = [item for item in self.manifest["files"] if item["asset"].endswith(".wav")]
        self.assertEqual(len(effects), 16)
        for item in effects:
            self.assertEqual(item["sha256"], item["source_sha256"])
            self.assertEqual(item["bytes"], item["source_bytes"])

    def test_long_tracks_use_small_vorbis_derivatives(self):
        tracks = [item for item in self.manifest["files"] if item["asset"].endswith(".ogg")]
        self.assertEqual(len(tracks), 8)
        for item in tracks:
            self.assertLess(item["bytes"], item["source_bytes"] / 5)
            self.assertTrue((ROOT / item["asset"]).read_bytes().startswith(b"OggS"))

    def test_both_menu_tracks_remain_distinct_and_credits_preserved(self):
        entries = {item["source"]: item for item in self.manifest["files"]}
        title = entries["music/music_titlescreen.wav"]
        menu = entries["music/music_mainmenu.wav"]
        self.assertNotEqual(title["source_sha256"], menu["source_sha256"])
        self.assertNotEqual(title["sha256"], menu["sha256"])
        self.assertIn("**mergan** — Music", (ROOT / "CREDITS.md").read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
