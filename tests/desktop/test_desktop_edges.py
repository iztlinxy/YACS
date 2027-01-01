"""Regression checks for the offline desktop diagnostics."""

import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "manual"))
from inspect_desktop_edges import inspect as inspect_desktop


class DesktopEdgeTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with tempfile.TemporaryDirectory() as folder:
            cls.observed = inspect_desktop(folder)

    def test_lost_update_heartbeat(self):
        self.assertEqual(self.observed["staleUpdateAfterReload"], {
            "wasApplying": True, "survived": True, "applying": False,
            "failed": True, "startedAt": 0,
        })

    def test_deleted_wallhaven_preview(self):
        self.assertEqual(self.observed["previewAfterEviction"],
                         {"retrying": True, "error": "", "url": None})
        self.assertEqual(self.observed["thumbnailAfterEviction"], [True, "abc123", True])

    def test_launcher_aliases(self):
        self.assertEqual(self.observed["invalidStoredAlias"], 1)
        self.assertEqual(self.observed["reservedAlias"], ["media"])
        self.assertEqual(self.observed["duplicateAlias"], ["controls"])
        self.assertEqual(self.observed["aliasValidation"], [True, False, False, True, True, "weather"])
        self.assertEqual(self.observed["storedAliases"], [{"controls": "go"}, {"b": "demo"}])

    def test_workspace_block_sequences(self):
        for case in ("project", "unindented", "reordered", "nested"):
            with self.subTest(case=case):
                self.assertEqual(self.observed[case]["actual"], self.observed[case]["expected"])

    def test_update_survives_transient_read_then_completes(self):
        self.assertEqual(self.observed["updateCompletion"],
                         [[True, False, "success"], [True, False, "failed"]])
