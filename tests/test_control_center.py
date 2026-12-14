import importlib.util
import os
import unittest
from pathlib import Path
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
SPEC = importlib.util.spec_from_file_location("pcfree_server", ROOT / "control-center" / "server.py")
server = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(server)


class WindowsConfigurationTests(unittest.TestCase):
    def test_windows_10_pro_is_valid(self):
        self.assertTrue(server.VALIDATORS["WINDOWS_VERSION"].fullmatch("10"))

    def test_windows_10_ltsc_is_valid(self):
        self.assertTrue(server.VALIDATORS["WINDOWS_VERSION"].fullmatch("10l"))

    def test_windows_10_enterprise_is_valid(self):
        self.assertTrue(server.VALIDATORS["WINDOWS_VERSION"].fullmatch("10e"))

    def test_invalid_windows_release_is_rejected(self):
        self.assertIsNone(server.VALIDATORS["WINDOWS_VERSION"].fullmatch("Windows 10"))

    def test_codespaces_selects_software_runtime(self):
        with patch.dict(os.environ, {"CODESPACES": "true"}):
            self.assertEqual(server.runtime_mode(), "codespaces-software")

    def test_codespaces_forces_forwarded_viewer_bind_address(self):
        with patch.dict(os.environ, {"CODESPACES": "true"}):
            self.assertEqual(server.read_env()["WEB_BIND_ADDRESS"], "0.0.0.0")


if __name__ == "__main__":
    unittest.main()
