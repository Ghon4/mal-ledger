"""Minimal markdown-ish text → PDF (Courier) without third-party deps."""

from __future__ import annotations

from pathlib import Path


def esc(s: str) -> str:
    return s.replace("\\", "\\\\").replace("(", "\\(").replace(")", "\\)")


def wrap(line: str, width: int = 92) -> list[str]:
    if not line:
        return [""]
    out: list[str] = []
    while len(line) > width:
        out.append(line[:width])
        line = line[width:]
    out.append(line)
    return out


def main() -> None:
    src = Path("docs/architecture.md")
    dst = Path("docs/architecture.pdf")
    lines: list[str] = []
    for raw in src.read_text(encoding="utf-8").splitlines():
        lines.extend(wrap(raw))

    pages = [lines[i : i + 52] for i in range(0, max(len(lines), 1), 52)]

    # Object IDs: 1=Catalog, 2=Pages, 3=Font, then content/page pairs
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
            e = esc(line)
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

    # Assemble PDF with xref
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
        f"trailer\n<< /Size {max_id + 1} /Root 1 0 R >>\n"
        f"startxref\n{xref_pos}\n%%EOF\n".encode("ascii")
    )
    dst.write_bytes(out)
    print(f"Wrote {dst} ({len(out)} bytes, {len(page_ids)} pages)")


if __name__ == "__main__":
    main()
