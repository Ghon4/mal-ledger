"""Legacy helper retained for reference only.

The deliverable docs/architecture.pdf was rendered from docs/architecture.md
via HTML + headless Chrome (proper formatting). Do not regenerate the PDF
with this script — it produces a minimal Courier dump and is not the source
of the committed architecture.pdf.
"""

from __future__ import annotations

from pathlib import Path

# Unicode -> ASCII replacements for Courier Type1 PDF text.
_UNICODE_MAP = {
    "\u00d7": "x",  # ×
    "×": "x",
    "\u2014": "--",  # em dash
    "\u2013": "--",  # en dash
    "\u2026": "...",
    "\u2018": "'",
    "\u2019": "'",
    "\u201c": '"',
    "\u201d": '"',
    "\u00a0": " ",
    "na\u00efvely": "naively",
    "naïvely": "naively",
    "\u2022": "*",
}


def to_ascii(s: str) -> str:
    for src, dst in _UNICODE_MAP.items():
        s = s.replace(src, dst)
    raw = "".join(ch if ord(ch) < 128 else "?" for ch in s)
    return raw.encode("ascii", "replace").decode("ascii").replace("?", "")


def esc(s: str) -> str:
    return s.replace("\\", "\\\\").replace("(", "\\(").replace(")", "\\)")


def wrap_words(line: str, width: int = 88) -> list[str]:
    line = to_ascii(line.rstrip())
    if not line:
        return [""]
    words = line.split(" ")
    rows: list[str] = []
    cur = ""
    for w in words:
        if not cur:
            if len(w) <= width:
                cur = w
            else:
                while len(w) > width:
                    rows.append(w[:width])
                    w = w[width:]
                cur = w
            continue
        candidate = f"{cur} {w}"
        if len(candidate) <= width:
            cur = candidate
        else:
            rows.append(cur)
            if len(w) <= width:
                cur = w
            else:
                while len(w) > width:
                    rows.append(w[:width])
                    w = w[width:]
                cur = w
    if cur:
        rows.append(cur)
    return rows


def main() -> None:
    raise SystemExit(
        "Do not use this script to regenerate docs/architecture.pdf. "
        "The committed PDF was rendered from architecture.md via HTML + "
        "headless Chrome."
    )


if __name__ == "__main__":
    main()
