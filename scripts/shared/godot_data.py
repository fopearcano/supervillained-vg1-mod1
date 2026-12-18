"""The Godot game's data files, read and written by the Python tools (docs/godot-port/README.md, section 7; phase 16).

The twin of scripts/shared/godotData.ts (its header has the format): godot/data/<name>.json is one JSON object,
{"source": ..., ...value}, one top-level key to a line and a big table (an array or object whose JSON is longer than
100 characters) one entry to a line; a safe integer is a JSON number, every other double the string
"d:<16 hex digits>" (its IEEE-754 bits); `source` says where the data came from and a tool that rewrites a file keeps
it. A file written unchanged is byte-identical to what the export (scripts/godot/dump/run.mjs) wrote.

    from godot_data import read, text_of, write, encode, map_value   (sys.path: scripts/shared)

Strings are written as JavaScript's JSON.stringify writes them (json.dumps with ensure_ascii=False gives the same
text: the quote, the backslash and the control characters escaped, nothing else), and an object's keys in JavaScript's
order: integer-like keys first, ascending, then the others in insertion order.
"""
from __future__ import annotations

import json
import math
import re
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DATA_DIR = Path("godot/data")
SPLIT = 100
SAFE = 2 ** 53 - 1
_BITS = re.compile(r"^d:[0-9a-f]{16}\Z")
_INDEX = re.compile(r"^(0|[1-9][0-9]*)\Z")


def bits(x: float) -> str:
    """A double's bits as "d:<16 hex digits>" (every NaN the canonical quiet NaN)."""
    if math.isnan(x):
        return "d:7ff8000000000000"
    return "d:" + struct.pack(">d", x).hex()


def from_bits(s: str) -> float:
    return struct.unpack(">d", bytes.fromhex(s[2:]))[0]


def enc_number(x: int | float) -> int | str:
    """A safe integer plain (not -0), anything else as its bits."""
    if isinstance(x, bool):
        raise TypeError("a boolean is not a number")
    if isinstance(x, int):
        return x if -SAFE <= x <= SAFE else bits(float(x))
    if math.isfinite(x) and x.is_integer() and -SAFE <= x <= SAFE and not (x == 0 and math.copysign(1.0, x) < 0):
        return int(x)
    return bits(x)


def _js_keys(d: dict) -> list:
    """An object's keys in JavaScript's order: integer-like keys (array indices) first, ascending, then the rest."""
    ints = [k for k in d if isinstance(k, str) and _INDEX.match(k) and int(k) < 2 ** 32 - 1]
    rest = [k for k in d if k not in set(ints)]
    return sorted(ints, key=int) + rest


def encode(v, where: str = "data"):
    """A value as a data file holds it: lists and dicts walked, key order kept (JS's), every number through enc_number."""
    if isinstance(v, bool) or v is None:
        return v
    if isinstance(v, (int, float)):
        return enc_number(v)
    if isinstance(v, str):
        if _BITS.match(v):
            raise ValueError(f"{where}: the text {v} would be read as a double")
        return v
    if isinstance(v, (list, tuple)):
        return [encode(x, f"{where}[{k}]") for k, x in enumerate(v)]
    if isinstance(v, dict):
        return {k: encode(v[k], f"{where}.{k}") for k in _js_keys(v)}
    raise TypeError(f"{where}: a {type(v).__name__} is not data")


def decode(v):
    """A data value with every "d:<16 hex digits>" string read back to its double (JsData.decode)."""
    if isinstance(v, str):
        return from_bits(v) if _BITS.match(v) else v
    if isinstance(v, list):
        return [decode(x) for x in v]
    if isinstance(v, dict):
        return {k: decode(x) for k, x in v.items()}
    return v


def _json(v) -> str:
    return json.dumps(v, ensure_ascii=False, separators=(",", ":"))


def serialize(source: str, value: dict) -> str:
    """The text of a data file (run.mjs, serializeData); `value` already encoded (`encode`)."""
    if "source" in value:
        raise ValueError('data file: "source" is the file\'s own key')
    lines = ['{"source":' + _json(source)]
    for k, v in value.items():
        flat = _json(v)
        key = _json(k)
        if len(flat) > SPLIT and isinstance(v, list) and v:
            lines.append(key + ":[\n" + ",\n".join(_json(x) for x in v) + "\n]")
        elif len(flat) > SPLIT and isinstance(v, dict) and v:
            lines.append(key + ":{\n" + ",\n".join(_json(kk) + ":" + _json(x) for kk, x in v.items()) + "\n}")
        else:
            lines.append(key + ":" + flat)
    return ",\n".join(lines) + "\n}\n"


def path_of(name: str, root: Path = ROOT) -> Path:
    """<root>/godot/data/<name>.json (`path_of('maps/city')`)."""
    return Path(root) / DATA_DIR / f"{name}.json"


def read(name: str, root: Path = ROOT) -> tuple[str, dict] | None:
    """A data file's source and value (every double decoded), or None when it does not exist."""
    p = path_of(name, root)
    if not p.is_file():
        return None
    raw = json.loads(p.read_text(encoding="utf-8"))
    source = raw.pop("source")
    return source, decode(raw)


def text_of(name: str, source: str, value: dict, root: Path = ROOT) -> str:
    """The text the file would have with `value` (plain): the source it has now kept (a new file gets `source`)."""
    old = read(name, root)
    return serialize(old[0] if old else source, encode(value, name))


def write(name: str, source: str, value: dict, root: Path = ROOT, check: bool = False) -> bool:
    """Writes a data file (unless `check`); returns whether its text changes."""
    text = text_of(name, source, value, root)
    p = path_of(name, root)
    if p.is_file() and p.read_text(encoding="utf-8") == text:
        return False
    if not check:
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(text, encoding="utf-8", newline="\n")
    return True


def rows_checksum(rows: list[str]) -> int:
    """FNV-1a, 32 bits, over the UTF-8 bytes of the rows joined with "\\n" (a map file's `checksum`)."""
    h = 0x811C9DC5
    for b in "\n".join(rows).encode("utf-8"):
        h ^= b
        h = (h * 0x01000193) & 0xFFFFFFFF
    return h


def map_value(fields: dict) -> dict:
    """A map file's value: the map's own fields in its order, then width, height and checksum (as the export wrote)."""
    rows = fields["rows"]
    own = {k: v for k, v in fields.items() if k not in ("width", "height", "checksum")}
    return {**own, "width": max(len(r) for r in rows), "height": len(rows), "checksum": rows_checksum(rows)}
