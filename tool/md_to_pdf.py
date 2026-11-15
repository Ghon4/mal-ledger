"""Minimal markdown-ish text -> PDF (Courier) without third-party deps.

Wraps on word boundaries and replaces Unicode with ASCII so pdftotext
does not show "?" artifacts.
"""

from __future__ import annotations

from pathlib import Path

# Unicode -> ASCII replacements for Courier Type1 PDF text.
_UNICODE_MAP = {
    "\u00d7": "x",  # ×
    "\u00d7": "x",
    "×": "x",
    "\u2014": "--",  # em dash
    "\u2013": "--",  # en dash
    "\u2026": "...",
    "\u2018": "'",
    "\u2019": "'",
    "\u201c": '"',
    "\u201d": '"',
    "\u00a0": " ",
    "\u00e4": "a",
    "\u00ef": "i",
    "na\u00efvely": "naively",
    "naïvely": "naively",
    "\u2022": "*",
}


def to_ascii(s: str) -> str:
    for src, dst in _UNICODE_MAP.items():
        s = s.replace(src, dst)
    # Drop any remaining non-latin1 that would become "?"
    out = []
    for ch in s:
        o = ord(ch)
        if o < 128:
            out.append(ch)
        elif o < 256:
            out.append(ch)
        else:
            out.append("?")
    # Second pass: if we still have odd chars, force ascii
    raw = "".join(out)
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
                # Hard-break very long tokens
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
    src = Path("docs/architecture.md")
    dst = Path("docs/architecture.pdf")
    lines: list[str] = []
    for raw in src.read_text(encoding="utf-8").splitlines():
        lines.extend(wrap_words(raw))

    pages = [lines[i : i + 52] for i in range(0, max(len(lines), 1), 52)]

    objs: dict[int, bytes] = {}
    objs[1] = b"<< /Type /Catalog /Pages 2 0 R >>"
    objs[3] = b"<< /Type /Font /Subtype /Type1 /BaseFont /Courier >>"

    page_ids: list[int] = []
    next_id = 4
    for page_lines in pages:
        content_id = next_id
        next_id += 1
        page_id = next_id
        next_id += 1
        page_ids.append(page_id)

        y = 770.0
        parts = [f"BT /F1 9 Tf 40 {y:.1f} Td 11 TL"]
        first = True
        for line in page_lines:
            e = esc(to_ascii(line))
            if first:
                parts.append(f"({e}) Tj")
                first = False
            else:
                parts.append(f"T* ({e}) Tj")
        parts.append("ET")
        stream = "\n".join(parts).encode("latin-1", "replace")
        objs[content_id] = (
            f"<< /Length {len(stream)} >>\nstream\n".encode("ascii")
            + stream
            + b"\nendstream"
        )
        objs[page_id] = (
            f"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] "
            f"/Contents {content_id} 0 R "
            f"/Resources << /Font << /F1 3 0 R >> >> >>"
        ).encode("ascii")

    kids = " ".join(f"{pid} 0 R" for pid in page_ids)
    objs[2] = (
        f"<< /Type /Pages /Kids [{kids}] /Count {len(page_ids)} >>"
    ).encode("ascii")

    out = bytearray(b"%PDF-1.4\n")
    offsets = {0: 0}
    for oid in sorted(objs):
        offsets[oid] = len(out)
        out.extend(f"{oid} 0 obj\n".encode("ascii"))
        out.extend(objs[oid])
        out.extend(b"\nendobj\n")

    xref_pos = len(out)
    max_id = max(objs)
    out.extend(f"xref\n0 {max_id + 1}\n".encode("ascii"))
    out.extend(b"0000000000 65535 f \n")
    for oid in range(1, max_id + 1):
        out.extend(f"{offsets[oid]:010d} 00000 n \n".encode("ascii"))
    out.extend(
        (
            f"trailer\n<< /Size {max_id + 1} /Root 1 0 R >>\n"
            f"startxref\n{xref_pos}\n%%EOF\n"
        ).encode("ascii")
    )
    dst.write_bytes(out)
    print(f"Wrote {dst} ({len(out)} bytes, {len(page_ids)} pages)")


if __name__ == "__main__":
    main()
