from pathlib import Path
import sys

WANTED = {
    "data/location.json": Path("data/location.json"),
    "data/survival.json": Path("data/survival.json"),
    "RUBEZH_MASTER_BIBLE.md": Path("docs/RUBEZH_MASTER_BIBLE.md"),
}

def extract(text: str, name: str) -> str:
    marker = f"===FILE=== {name}"
    start = text.find(marker)
    if start < 0:
        raise KeyError(name)
    body = text.find("\n", start)
    end = text.find("\n===END===", body)
    if body < 0 or end < 0:
        raise ValueError(f"Broken section: {name}")
    return text[body + 1:end]

def main() -> int:
    if len(sys.argv) < 2:
        print("Usage: python tools/extract_old_patch.py RUBEZH_PATCH_v0.4.0.txt")
        return 2
    source = Path(sys.argv[1])
    root = Path(__file__).resolve().parents[1]
    text = source.read_text(encoding="utf-8", errors="replace")
    for old_name, rel in WANTED.items():
        out = root / rel
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_text(extract(text, old_name), encoding="utf-8")
        print("OK", rel)
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
