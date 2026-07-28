"""Cria o modulo preservado de One Piece com os IDs extraidos 1..105."""

from pathlib import Path
import re


ROOT = Path(__file__).resolve().parents[1]
source = ROOT / "cliente" / "src" / "app" / "logic" / "roster_one_piece.lua"
target = ROOT / "cliente" / "src" / "app" / "logic" / "roster_one_piece_extracted.lua"

records = []
for line in source.read_text(encoding="utf-8-sig").splitlines():
    match = re.search(r"\{\s*id\s*=\s*(\d+),", line)
    if match and int(match.group(1)) <= 105:
        records.append(line.strip())

if len(records) != 99:
    raise SystemExit(f"Esperados 99 registros extraidos; encontrados {len(records)}")

content = [
    "-- Lote preservado da engenharia reversa: IDs One Piece ate 105 (com lacunas).",
    "-- Gerado por tools/preserve_extracted_one_piece_roster.py.",
    "return {",
]
content.extend("    " + record for record in records)
content.extend(("}", ""))
target.write_text("\n".join(content), encoding="utf-8")
print(f"Preservados {len(records)} registros em {target}")
