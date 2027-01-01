"""Pakuje foldery osmiu addonow bez repozytoriow i danych lokalnych."""
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile

from build_prism_windows import FAMILY

ROOT = Path(__file__).resolve().parent.parent


def main():
    target = ROOT.parent / "Bystander-pryzmat-8-addonow.zip"
    with ZipFile(target, "w", compression=ZIP_DEFLATED, compresslevel=6) as archive:
        for name in FAMILY:
            addon = ROOT.parent / name / name
            if not (addon / (name + ".toc")).is_file():
                raise FileNotFoundError(addon)
            for path in sorted(addon.rglob("*")):
                if path.is_file() and not any(part.startswith(".") or part == "__pycache__" for part in path.relative_to(addon).parts):
                    archive.write(path, Path(name) / path.relative_to(addon))
        archive.write(ROOT / "docs" / "prism-suite.txt", "PRZECZYTAJ.txt")
    with ZipFile(target) as archive:
        damaged = archive.testzip()
        if damaged:
            raise ValueError(damaged)
        for name in FAMILY:
            assert name + "/" + name + ".toc" in archive.namelist()
    print(target)
    print(round(target.stat().st_size / 1024 / 1024, 1), "MiB, 8 addonow, kontrola ZIP OK")


if __name__ == "__main__":
    main()
