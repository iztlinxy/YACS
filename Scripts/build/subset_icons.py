"""Regenerate the checked-in icon font with fonttools==4.60.1 and full Git history."""
from io import BytesIO
from pathlib import Path
import re
import subprocess

from fontTools import subset
from fontTools.ttLib import TTFont

ROOT = Path(__file__).resolve().parents[2]
SOURCE = "5aad04506a0f406ebfc8c7810892ec1e755650611e837063a1514476940b146c"
FONT = "yasb/fonts/MaterialSymbolsRounded.ttf"


def main():
    original = subprocess.check_output(["git", "show", f"{SOURCE}:{FONT}"], cwd=ROOT)
    font = TTFont(BytesIO(original), recalcTimestamp=False)
    catalog = (ROOT / "yasb/settings/Symbols.qml").read_text(encoding="utf-8")
    icons = {int(code, 16) for code in re.findall(r'\\u([0-9a-fA-F]{4})', catalog)}
    if not icons or not icons <= font.getBestCmap().keys():
        raise ValueError("Empty catalog or unsupported Material Symbols codepoint")

    options = subset.Options()
    options.name_IDs = ["*"]
    options.name_languages = ["*"]
    options.layout_features = []  # YACS uses codepoints, not name ligatures.
    builder = subset.Subsetter(options)
    builder.populate(unicodes=icons | {32})
    builder.subset(font)
    font["name"].setName("Modified by YACS: Material Symbols Rounded icon subset", 10, 3, 1, 1033)
    output = BytesIO()
    font.save(output)
    result = TTFont(output)
    if not icons <= result.getBestCmap().keys() or {a.axisTag for a in result["fvar"].axes} != {
        "FILL", "GRAD", "opsz", "wght"
    }:
        raise ValueError("Incomplete variable icon font")
    (ROOT / FONT).write_bytes(output.getvalue())
    print(f"{len(icons)} icons, {len(original)} -> {len(output.getvalue())} bytes")


if __name__ == "__main__":
    main()
