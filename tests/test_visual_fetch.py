"""Offline fixtures for CC0 download verification and safe partial retries."""
import hashlib
import io
import tempfile
import unittest
import zipfile
from pathlib import Path
from unittest.mock import patch

from tools import fetch_assets as fetch


class FetchTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        override = patch.object(fetch, "ROOT_DIR", self.root)
        override.start()
        self.addCleanup(override.stop)

    def test_repair_and_cache(self):
        dest = self.root / "assets/test.bin"
        dest.parent.mkdir()
        dest.write_bytes(b"old")
        info = {"size": 3, "md5": hashlib.md5(b"new", usedforsecurity=False).hexdigest(), "url": "test"}
        with patch.object(fetch, "http_get_bytes", side_effect=[b"bad", b"new"]) as get:
            with self.assertRaises(ValueError):
                fetch.download_file(info, dest)
            self.assertEqual(dest.read_bytes(), b"old")
            self.assertEqual(fetch.download_file(info, dest), "downloaded")
            self.assertEqual(fetch.download_file(info, dest), "cached")
            self.assertEqual(get.call_count, 2)

    def test_reject_package_escape(self):
        pkg = {"url":"scene.gltf", "include":{"../alien.bin":{"url":"alien.bin"}}}
        with patch.object(fetch, "http_get_json", return_value={"gltf":{"1k":{"gltf":pkg}}}):
            with self.assertRaises(ValueError):
                fetch.fetch_polyhaven_model({"id":"model"}, False)

    def test_decal_only_installs_runtime_channels(self):
        download = {"attribute":"1K-PNG", "fullDownloadPath":"example"}
        folder = {"downloadFiletypeCategories":{"zip":{"downloads":[download]}}}
        meta = {"foundAssets":[{"downloadFolders":{"default":folder}}]}
        buf = io.BytesIO()
        with zipfile.ZipFile(buf, "w") as archive:
            for name in ["Color.png", "NormalGL.png", "Opacity.png", "unused.blend", "unused.tres"]:
                archive.writestr("Leaking006_1K-PNG_" + name, b"fixture")
        with patch.object(fetch, "http_get_json", return_value=meta), patch.object(fetch, "http_get_bytes", return_value=buf.getvalue()):
            result = fetch.fetch_ambientcg_decal({"id":"Leaking006"}, False)
            self.assertTrue(result["ok"])
            self.assertEqual(result["files"], 3)
            self.assertFalse(list(self.root.rglob("*.blend")))
