"""Run all desktop regression tests. Individual suites also support unittest discovery."""

import unittest
from pathlib import Path


if __name__ == "__main__":
    suite = unittest.defaultTestLoader.discover(str((Path(__file__).resolve().parent / "desktop")), pattern="test_desktop_*.py")
    result = unittest.TextTestRunner(verbosity=2 if "-v" in __import__("sys").argv else 1).run(suite)
    raise SystemExit(not result.wasSuccessful())
