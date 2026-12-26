"""Desktop regression tests for launcher."""

import unittest

from desktop_support import (
    QJSEngine,
    YASB,
)


class LauncherTests(unittest.TestCase):
    def test_launcher(self):
        engine = QJSEngine()
        script = (YASB / "modules/launcher/Actions.js").read_text(encoding="utf-8")
        result = engine.evaluate(script + "\nmatching")
        self.assertTrue(result.isCallable(), result.toString())
        for term, first in [
            ("musica", "media"), (" FONDOS ", "wallpapers"), ("weather", "weather"),
            ("CALCULADORA", "calculator"), ("ventanas", "windows"),
            ("Music", "media"), ("Random wallpaper", "random"), ("Unit converter", "units"),
        ]:
            self.assertEqual(result.call([term]).toVariant()[0]["id"], first)
        self.assertEqual(result.call(["shutdown"]).toVariant(), [])
        actions = result.call([""]).toVariant()
        self.assertEqual({a["page"] for a in actions if "page" in a}, set(range(4)))
        self.assertEqual(len(actions), len({a["id"] for a in actions}))


if __name__ == "__main__":
    unittest.main()
