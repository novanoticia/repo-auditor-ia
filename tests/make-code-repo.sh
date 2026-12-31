#!/usr/bin/env bash
# Build the test repository in a new or empty directory. Only the working tree
# and commit graph are reproducible; Git's local index includes file stats.
# Run with: bash make-code-repo.sh DIRECTORY
set -eu
umask 022
export LC_ALL=C
unset CDPATH
if [ "$#" -ne 1 ] || [ -z "$1" ]; then
    printf 'Expected a directory path.\n' >&2
    exit 2
fi
target=$1
case "$target" in
    -*) target=./$target ;;
esac
mkdir -p "$target"
cd -- "$target"
for item in ./* ./.[!.]* ./..?*; do
    if [ -e "$item" ] || [ -L "$item" ]; then
        printf 'Directory is not empty.\n' >&2
        exit 2
    fi
done

stamp='2025-09-13T08:15:21+0200'
repo() {
    env -i PATH="$PATH" LC_ALL=C HOME=/dev/null \
        GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_ATTR_NOSYSTEM=1 \
        GIT_DEFAULT_HASH=sha1 GIT_AUTHOR_DATE="$stamp" GIT_COMMITTER_DATE="$stamp" \
        git -c user.name='Lena Vogt' -c user.email='l.vogt@example.org' \
        -c init.defaultBranch=main -c commit.gpgSign=false -c core.hooksPath=/dev/null \
        -c core.attributesFile=/dev/null -c core.autocrlf=false "$@"
}
save() {
    repo add -- .
    repo commit -q -m "$1"
}
repo init -q --template=
repo symbolic-ref HEAD refs/heads/main
mkdir hourleaf tests
cat > .gitignore <<'EOF'
__pycache__/
*.egg-info/
build/
dist/
.venv/
EOF
cat > hourleaf/__init__.py <<'EOF'
"""Session-local time sheets for assistant clients."""

__version__ = "0.6.0"
EOF
cat > hourleaf/entries.py <<'EOF'
"""Turn tracker exports into immutable time records."""

import re
from dataclasses import dataclass
from datetime import date, datetime
from functools import lru_cache
from typing import Optional
from unicodedata import normalize

STAMP = (r"[12][0-9]{3}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}"
         r"(?:Z|[+-](?:[01][0-9]|2[0-3]):[0-5][0-9])")


def monday(value):
    if not isinstance(value, str) or not re.fullmatch(r"(?:[12][0-9]{3}|3000)-W[0-9]{2}", value):
        raise ValueError("Expected YYYY-Www")
    return date.fromisocalendar(int(value[:4]), int(value[-2:]), 1)


def timestamp(value):
    if not isinstance(value, str) or not re.fullmatch(STAMP, value):
        raise ValueError("Expected an ISO timestamp with offset and whole seconds")
    return datetime.fromisoformat(value.replace("Z", "+00:00"))


@lru_cache(maxsize=256)
def canonical(text):
    return normalize("NFC", text)


def label(value):
    if not isinstance(value, str) or not value.strip():
        raise ValueError("Expected a nonblank project label")
    return canonical(value.strip())


@dataclass(frozen=True)
class Entry:
    project: str
    start: datetime
    end: datetime
    note: Optional[str]

    @property
    def seconds(self):
        return (self.end - self.start).seconds

    def as_record(self):
        data = {"project": self.project, "start": self.start.isoformat(),
                "end": self.end.isoformat()}
        if self.note is not None:
            data["note"] = self.note
        return data


def parse(row, keep_notes):
    required = {"project", "start", "end"}
    if not isinstance(row, dict) or not required <= row.keys():
        raise ValueError("Each row needs project, start and end")
    if row.keys() - required - {"note"}:
        raise ValueError("Unknown column")
    start, end = timestamp(row["start"]), timestamp(row["end"])
    if end <= start:
        raise ValueError("End must follow start")
    text = row.get("note", "")
    if not isinstance(text, str):
        raise ValueError("Notes must be text")
    note = canonical(text)
    return Entry(label(row["project"]), start, end, note if keep_notes else None)
EOF
cat > hourleaf/ledger.py <<'EOF'
"""Short undo history with a lazily built index for each sheet."""

from collections import defaultdict, deque
from dataclasses import dataclass
from functools import cached_property
from itertools import chain
from typing import Tuple

from .entries import Entry, parse


@dataclass(frozen=True)
class Sheet:
    revision: int = 0
    rows: Tuple[Entry, ...] = ()

    @cached_property
    def years(self):
        index = defaultdict(list)
        for item in enumerate(self.rows, 1):
            index[item[1].start.year].append(item)
        return dict(index)

    def update(self, rows):
        return Sheet(self.revision + 1, tuple(rows))


class Ledger:
    def __init__(self, keep_notes):
        self.keep_notes = keep_notes
        self.current = Sheet()
        self.history = deque(maxlen=4)

    def status(self):
        return {"revision": self.current.revision, "count": len(self.current.rows),
                "canUndo": bool(self.history)}

    def _publish(self, rows):
        updated = self.current.update(rows)
        if updated.rows != self.current.rows:
            self.history.append(self.current)
            self.current = updated
        return self.status()

    def load(self, rows):
        return self._publish(parse(row, self.keep_notes) for row in rows)

    def append(self, rows):
        incoming = (parse(row, self.keep_notes) for row in rows)
        return self._publish(chain(self.current.rows, incoming))

    def amend(self, number, changes):
        entries = list(self.current.rows)
        if number > len(entries):
            raise ValueError("Row not found")
        merged = entries[number - 1].as_record()
        merged.update(changes)
        if merged.get("note") is None:
            merged.pop("note", None)
        entries[number - 1] = parse(merged, self.keep_notes)
        return self._publish(entries)

    def undo(self):
        self.current = self.history.pop()
        return self.status()
EOF
save 'Track sheet revisions and keep recent imports for undo'

cat > hourleaf/reports.py <<'EOF'
"""Tables for the assistant's weekly review."""

from datetime import timedelta
from itertools import groupby
from operator import itemgetter


def select(sheet, week):
    if week is None:
        return enumerate(sheet.rows, 1)
    candidates = sheet.years.get(week.year, ())
    stop = week + timedelta(days=7)
    return ((i, row) for i, row in candidates if week <= row.start.date() < stop)


def recent(items, limit):
    ordered = sorted(items, key=lambda item: item[1].start, reverse=True)
    return [dict(row.as_record(), row=i) for i, row in ordered[:limit]]


def projects(records, after, limit):
    result = []
    for project, group in groupby(records, key=itemgetter("project")):
        if after is not None and project.casefold() <= after.casefold():
            continue
        block = list(group)
        result.append({"project": project, "count": len(block),
                       "seconds": sum(item["seconds"] for item in block),
                       "lastEnd": max(item["end"] for item in block)})
        if len(result) == limit:
            break
    return result
EOF
cat > hourleaf/catalog.py <<'EOF'
"""Public MCP tool catalog."""

from copy import deepcopy

CAPACITY = 5000


def shape(fields, *required):
    return {"type": "object", "properties": fields,
            "required": list(required), "additionalProperties": False}


def tool(name, description, schema):
    return {"name": name, "description": description, "inputSchema": schema}


def edit_fields(schema):
    fields = schema["properties"].copy()
    fields["note"]["type"] = ["string", "null"]
    return dict(shape(fields), minProperties=1)


ROW = shape({
    "project": {"type": "string", "description": "Nonblank project label"},
    "start": {"type": "string", "description": "ISO time, with seconds and offset"},
    "end": {"type": "string", "description": "ISO time, with seconds and offset"},
    "note": {"type": "string"},
}, "project", "start", "end")
REV = {"type": "integer", "minimum": 0,
       "description": "Only write if this is still the revision you read."}
WEEK = {"type": "string", "description": "ISO week of local start, YYYY-Www"}
PAGE_SIZE = 25
LIMIT = {"type": "integer", "minimum": 1, "maximum": 100, "default": PAGE_SIZE}

TOOLS = (
    tool("load_entries", "Replace the current sheet.", shape({
        "entries": {"type": "array", "items": ROW, "maxItems": CAPACITY},
        "ifRevision": REV,
    }, "entries")),
    tool("add_entries", "Append rows to the current sheet.", shape({
        "entries": {"type": "array", "items": ROW, "maxItems": CAPACITY},
        "ifRevision": REV,
    }, "entries")),
    tool("amend_entry", "Edit one row. Set note to null to remove its text.", shape({
        "row": {"type": "integer", "minimum": 1},
        "changes": edit_fields(ROW),
        "ifRevision": REV,
    }, "row", "changes")),
    tool("undo", "Restore the previous sheet.", shape({"ifRevision": REV})),
    tool("list_entries", "Newest starts first, with one-based row numbers.", shape({
        "week": WEEK, "limit": LIMIT, "project": {"type": "string"},
    })),
    tool("project_totals", "Seconds, count and latest finish per project.", shape({
        "week": WEEK, "limit": LIMIT,
        "after": {"type": "string", "description": "Last project of previous page"},
    })),
)


def describe():
    return {"tools": [deepcopy(item) for item in TOOLS]}
EOF
cat > hourleaf/commands.py <<'EOF'
"""Validate arguments and dispatch a single tool call."""

from . import reports
from .catalog import CAPACITY, PAGE_SIZE
from .entries import label, monday
from .ledger import Ledger


class Commands:
    def __init__(self, keep_notes):
        self.ledger = Ledger(keep_notes)

    def execute(self, spec, args):
        schema = spec["inputSchema"]
        if not isinstance(args, dict) or args.keys() - schema["properties"].keys():
            raise ValueError("Unexpected arguments")
        if not set(schema["required"]) <= args.keys():
            raise ValueError("Missing required argument")
        if "ifRevision" in args:
            version = args["ifRevision"]
            if type(version) is not int or version != self.ledger.current.revision:
                raise ValueError("Refresh the sheet before writing")
        return getattr(self, spec["name"])(args)

    def _batch(self, args, occupied=0):
        rows = args["entries"]
        if not isinstance(rows, list):
            raise ValueError("Expected an array of rows")
        if occupied + len(rows) > CAPACITY:
            raise ValueError(f"A sheet can hold {CAPACITY} rows")
        return rows

    def load_entries(self, args):
        return self.ledger.load(self._batch(args))

    def add_entries(self, args):
        rows = self._batch(args, len(self.ledger.current.rows))
        return self.ledger.append(rows)

    def amend_entry(self, args):
        number, changes = args["row"], args["changes"]
        if type(number) is not int or number < 1:
            raise ValueError("Expected a positive row number")
        if not isinstance(changes, dict) or not changes:
            raise ValueError("Expected at least one change")
        return self.ledger.amend(number, changes)

    def undo(self, args):
        if not self.ledger.history:
            raise ValueError("No earlier sheet")
        return self.ledger.undo()

    def _query(self, args):
        week = monday(args["week"]) if "week" in args else None
        limit = args.get("limit", PAGE_SIZE)
        if not isinstance(limit, int) or not 1 <= limit <= 100:
            raise ValueError("Limit must be an integer between 1 and 100")
        return reports.select(self.ledger.current, week), limit

    def _page(self, rows):
        return {"revision": self.ledger.current.revision, "items": rows}

    def list_entries(self, args):
        items, limit = self._query(args)
        if "project" in args:
            project = label(args["project"])
            items = ((i, row) for i, row in items if row.project == project)
        return self._page(reports.recent(items, limit))

    def project_totals(self, args):
        items, limit = self._query(args)
        after = label(args["after"]) if "after" in args else None
        rows = sorted((r for _, r in items), key=lambda r: (r.project.casefold(), r.project))
        records = (dict(r.as_record(), seconds=r.seconds) for r in rows)
        return self._page(reports.projects(records, after, limit))
EOF
stamp='2025-09-15T17:04:02+0200'
save 'Add weekly review tables and sheet commands'

cat > hourleaf/server.py <<'EOF'
"""Line-oriented MCP transport and the in-process request API."""

import json
import os
import sys

from . import __version__, catalog
from .commands import Commands

PROTOCOL = "2025-06-18"


class UnknownMethod(Exception):
    pass


def error(request_id, code, message):
    return {"jsonrpc": "2.0", "id": request_id,
            "error": {"code": code, "message": message}}


def content(text, failed=False):
    return {"content": [{"type": "text", "text": text}], "isError": failed}


class Server:
    """One client session. In discard mode, keep no note text between calls."""

    def __init__(self, discard_notes=False):
        self.commands = Commands(keep_notes=not discard_notes)

    def dispatch(self, method, params):
        if method == "initialize":
            return {"protocolVersion": PROTOCOL, "capabilities": {"tools": {}},
                    "serverInfo": {"name": "hourleaf", "version": __version__}}
        if method == "ping":
            return {}
        if method == "tools/list":
            return catalog.describe()
        if method == "tools/call":
            name = params.get("name")
            spec = next((t for t in catalog.TOOLS if t["name"] == name), None)
            if spec is None:
                raise ValueError("Unknown tool")
            try:
                data = self.commands.execute(spec, params.get("arguments", {}))
            except ValueError as exc:
                return content(str(exc), failed=True)
            return content(json.dumps(data))
        raise UnknownMethod

    def handle(self, message):
        if (not isinstance(message, dict) or message.get("jsonrpc") != "2.0"
                or not isinstance(message.get("method"), str)):
            return error(None, -32600, "Invalid request")
        if "id" not in message:
            return None
        request_id = message["id"]
        if type(request_id) not in (str, int):
            return error(None, -32600, "Invalid request ID")
        params = message.get("params", {})
        if not isinstance(params, dict):
            return error(request_id, -32602, "Expected named parameters")
        try:
            result = self.dispatch(message["method"], params)
        except ValueError as exc:
            return error(request_id, -32602, str(exc))
        except UnknownMethod:
            return error(request_id, -32601, "Unknown method")
        return {"jsonrpc": "2.0", "id": request_id, "result": result}


def invalid_number(value):
    raise ValueError("Not a JSON number")


def main():
    mode = os.getenv("HOURLEAF_NOTES", "keep")
    if mode not in ("keep", "discard"):
        sys.exit("HOURLEAF_NOTES must be keep or discard")
    server = Server(discard_notes=mode == "discard")
    for line in sys.stdin.buffer:
        try:
            message = json.loads(line.decode("utf-8"), parse_constant=invalid_number)
        except (ValueError, RecursionError):
            reply = error(None, -32700, "Parse error")
        else:
            reply = server.handle(message)
            del message
        del line
        if reply is not None:
            sys.stdout.buffer.write(json.dumps(reply).encode("utf-8") + b"\n")
            sys.stdout.buffer.flush()


if __name__ == "__main__":
    main()
EOF
cat > pyproject.toml <<'EOF'
[build-system]
requires = ["setuptools>=61"]
build-backend = "setuptools.build_meta"

[project]
name = "hourleaf"
version = "0.6.0"
description = "A session-local time sheet for MCP"
requires-python = ">=3.9"
dependencies = []

[project.scripts]
hourleaf = "hourleaf.server:main"

[tool.setuptools]
packages = ["hourleaf"]
EOF
stamp='2025-09-16T20:44:06+0200'
save 'Serve Hourleaf tools over stdio'

cat > tests/test_hourleaf.py <<'EOF'
import json
import subprocess
import sys
import unittest

from hourleaf.server import Server


def entry(name, hour):
    return {"project": name, "start": f"2025-08-12T{hour}:00:00Z",
            "end": f"2025-08-12T{hour}:30:00Z"}


def request(method, **params):
    return {"jsonrpc": "2.0", "id": 1, "method": method, "params": params}


class SessionTests(unittest.TestCase):
    def setUp(self):
        self.server = Server()

    def result(self, name, **args):
        msg = request("tools/call", name=name, arguments=args)
        result = self.server.handle(msg)["result"]
        self.assertFalse(result["isError"])
        return json.loads(result["content"][0]["text"])

    def test_connection(self):
        info = self.server.handle(request("initialize"))["result"]
        self.assertIn("tools", info["capabilities"])
        catalog = self.server.handle(request("tools/list"))["result"]
        self.assertEqual({t["name"] for t in catalog["tools"]},
                         {"list_entries", "load_entries", "project_totals",
                          "amend_entry", "add_entries", "undo"})

    def test_week_sheet(self):
        rows = [entry("Index", "08"), entry("Cover", "14"), entry("Index", "09")]
        result = self.result("load_entries", entries=rows)
        self.assertEqual(result["count"], 3)
        totals = self.result("project_totals", week="2025-W33")["items"]
        self.assertEqual([t["project"] for t in totals], ["Cover", "Index"])
        self.assertEqual([t["seconds"] for t in totals], [1800, 3600])
        self.assertEqual(self.result("list_entries", week="2025-W34")["items"], [])

    def test_follow_up(self):
        self.result("load_entries", entries=[entry("Index", "08"), entry("Cover", "14")])
        page = self.result("list_entries", project="Cover")
        self.result("amend_entry", row=page["items"][0]["row"],
                    changes={"note": "Press check"}, ifRevision=page["revision"])
        latest, = self.result("list_entries", limit=1)["items"]
        self.assertEqual(latest["note"], "Press check")

    def test_revert_import(self):
        self.result("load_entries", entries=[entry("Cover", "09")])
        self.result("load_entries", entries=[])
        status = self.result("undo")
        self.assertEqual(status["count"], 1)

    def test_invalid_week(self):
        msg = request("tools/call", name="project_totals", arguments={"week": "2025-W60"})
        self.assertTrue(self.server.handle(msg)["result"]["isError"])

    def test_afternoon_batch(self):
        status = self.result("load_entries", entries=[entry("Cover", "09")])
        result = self.result("add_entries", entries=[entry("Index", "16")],
                             ifRevision=status["revision"])
        self.assertEqual(result["count"], 2)
        items = self.result("list_entries")["items"]
        self.assertEqual([r["row"] for r in items], [2, 1])

    def test_read_then_write(self):
        status = self.result("load_entries", entries=[entry("Index", "10")])
        self.result("add_entries", entries=[entry("Cover", "13")])
        msg = request("tools/call", name="amend_entry", arguments={
            "row": 1, "changes": {"note": "Check"}, "ifRevision": status["revision"],
        })
        self.assertTrue(self.server.handle(msg)["result"]["isError"])


class TransportTests(unittest.TestCase):
    def test_startup(self):
        messages = [
            request("initialize", protocolVersion="2025-06-18", capabilities={},
                    clientInfo={"name": "Desk", "version": "1.1"}),
            {"jsonrpc": "2.0", "method": "notifications/initialized"},
            {"jsonrpc": "2.0", "method": "ping", "id": 2},
        ]
        stream = "".join(json.dumps(item) + "\n" for item in messages)
        run = subprocess.run(
            [sys.executable, "-m", "hourleaf.server"],
            input=stream, capture_output=True, text=True, timeout=5, check=True,
        )
        first, last = map(json.loads, run.stdout.splitlines())
        self.assertEqual(first["result"]["protocolVersion"], "2025-06-18")
        self.assertEqual(last, {"jsonrpc": "2.0", "id": 2, "result": {}})
EOF
cat > README.md <<'EOF'
# Hourleaf

A local time sheet for an assistant that helps with weekly reviews. Import
the rows from your tracker, check project totals and correct a missed stop.
Each connection starts empty. Copy any changes you need before closing it.

## Running

From the checkout run `python3 -m hourleaf.server` with Python 3.9 or newer.
Use this command and working directory in a trusted desktop MCP client.
The server speaks UTF-8 JSON-RPC over stdio (MCP 2025-06-18). Use one
request at a time. No network access or third-party packages are needed.
To run the tests use `python3 -m unittest discover -s tests`.

## Importing a sheet

Example arguments for `load_entries`:

```json
{"entries":[{"project":"Layout","start":"2025-09-01T08:30:00Z","end":"2025-09-01T09:15:00Z","note":"Proofs"}]}
```

Timestamps use YYYY-MM-DDTHH:MM:SS followed by Z or ±HH:MM (years 1000
through 2999). Use an empty array to clear the sheet. Project names are
trimmed and normalized to NFC. Set `HOURLEAF_NOTES=discard` to work without
the note column in your results. Otherwise the server uses `keep`.
For later batches, use `add_entries` with the same format. A sheet can
hold up to 5000 entries including rows added during a review.

## A review session

- Ask `list_entries` for recent work. It returns up to 20 rows by default.
  Add a project or week filter to narrow the review.
- Use the row number from the result with `amend_entry` and supply only
  the fields that need changing. Use `undo` to step back through up to
  four changes, including imports.
- Use `project_totals` to compare projects. Overlapping intervals and
  repeated entries are separate work records.

Tool results are JSON in a text block. Call `tools/list` for parameters.
EOF
stamp='2025-09-18T11:05:33+0200'
save 'Document tracker imports and exercise the editorial workflow'

repo rev-parse HEAD
