"""Check local desktop references against a built ZIP without extracting it."""

import argparse
import posixpath
import re
from collections import Counter
from pathlib import Path
from zipfile import ZipFile

import yaml


def validate(package):
    names = set(package.namelist())
    folders = {parent.as_posix() for name in names for parent in Path(name).parents}
    counts = Counter()
    errors = []

    def check(source, target, kind, directory=False):
        path = posixpath.normpath(posixpath.join(posixpath.dirname(source), target))
        if path not in names and not (directory and path in folders):
            errors.append(f"{source}: missing {path}")
        counts[kind] += 1

    # Include untracked source files so a working desktop cannot mask omissions.
    root = Path(__file__).resolve().parents[1]
    for file in (root / "yasb").rglob("*"):
        if file.name == "qmldir" or file.suffix in {".qml", ".js", ".ps1", ".svg", ".ttf"}:
            if file.is_file() and file.relative_to(root).as_posix() not in names:
                errors.append(f"Not packaged: {file.relative_to(root).as_posix()}")

    for source in sorted(names):
        if not source.endswith((".qml", ".js", "/qmldir")):
            continue
        code = package.read(source).decode("utf-8-sig")
        for target in re.findall(r"""(?m)^\s*\.?import\s+["']([^"']+)["']""", code):
            check(source, target, "imports", directory=True)
        for target in re.findall(r"""Qt\.resolvedUrl\(["']([^"']+)["']\)""", code):
            check(source, target, "URLs", directory=target.endswith("/"))
        if source.endswith("/qmldir"):
            for line in code.splitlines():
                fields = line.partition("#")[0].split()
                if not fields or not fields[-1].endswith(".qml"):
                    continue
                check(source, fields[-1], "registrations")
                path = posixpath.join(posixpath.dirname(source), fields[-1])
                if path in names:
                    singleton = re.search(rb"(?m)^\s*pragma\s+Singleton\b", package.read(path))
                    if bool(singleton) != ("singleton" in fields):
                        errors.append(f"Singleton mismatch: {path}")

    config = "yasb/config.yaml"
    for bar in yaml.safe_load(package.read(config))["bars"].values():
        check(config, f"layouts/{bar['layout']}.qml", "layouts")
        for group in bar["widgets"].values():
            for widget in group:
                check(config, f"widgets/{widget}/{widget}.qml", "widgets")
    if errors:
        raise ValueError("\n".join(errors))
    return dict(counts)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("zip", type=Path)
    with ZipFile(parser.parse_args().zip) as archive:
        print(validate(archive))
