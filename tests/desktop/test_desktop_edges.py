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
        self.assertEqual(self.observed["sharedWorkspaces"], [True, True, ["new"]])
        for case in ("project", "unindented", "reordered", "nested"):
            with self.subTest(case=case):
                self.assertEqual(self.observed[case]["actual"], self.observed[case]["expected"])

    def test_workspace_reconnect(self):
        self.assertEqual(self.observed["reconnect"], [["1", "2"], True, "1", "1", "2"])

    def test_missing_workspace_snapshot(self):
        self.assertEqual(self.observed["missingWorkspaceSnapshot"], [["1", "2"], False])

    def test_silence_preserves_local_notices(self):
        self.assertEqual(self.observed["silenceApplications"], ["local", 0, True])

    def test_obs_reconnect_sends_one_request(self):
        self.assertEqual(self.observed["obsReconnect"], [True, 1, False, False, ""])

    def test_obs_start_requires_confirmation(self):
        launch = self.observed["obsProcessWithoutConfirmation"]
        self.assertFalse(launch["active"])
        self.assertTrue(launch["starting"] and launch["timeout"])
        self.assertEqual(self.observed["obsConfirmation"], [False, False, ""])
        starting, message = self.observed["obsTimeout"]
        self.assertFalse(starting)
        self.assertIn("did not confirm", message)

    def test_hover_survives_notice_replacement(self):
        self.assertEqual(self.observed["nextNoticeWithoutNewHoverEvent"],
                         {"wasPaused": True, "title": "two", "paused": True, "running": False})
        self.assertEqual(self.observed["noticeResume"], [True, True, True])

    def test_update_survives_transient_read_then_completes(self):
        self.assertEqual(self.observed["updateCompletion"],
                         [[True, False, "success"], [True, False, "failed"]])
