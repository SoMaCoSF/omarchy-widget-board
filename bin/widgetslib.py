#!/usr/bin/env python3
# Ghost Catalog: SOM-DOC-11063 | somacomarchy.widgets | SoMaCoSF
"""Shared logic for somacomarchy.widgets: the widget board.

The board's data is the CONTAINER's widget machinery, reused
not re-derived (the founder's easier-way ruling, 2026-12-03):
this library locates containerlib in the container plugin's
tree and resolves this tree's board.json through its
widget_report / resolve_widgets / file_widget_rows — the
same source grammar (fleet: / instances: / state: / verb: /
records:), the same grades, the same state words. No new
data channel is opened for the board; a card whose source
cannot be read renders its grade's state word, never a
fabricated number (SOM-DOC-11054 §11, W5).

When containerlib cannot be found, the probe still answers:
the machinery is stated absent with the searched paths, and
every declared card grades `unknown` with that reason — the
board never pretends a reading it did not resolve.

State lives in this panel's own state dir
(<state home>/omarchy/widgets): ui-state.json (settings),
records.jsonl (this panel's acts), verdicts.jsonl (update
verdicts, appended by bin/widgets-update), update-check.json
(the persisted check, written by bin/widgets-update-check
through updatelib).

Environment overrides (tests, and the fleet's standing
seams):
  WIDGETS_CONTAINER_LIB   path to containerlib.py (or its
                          bin dir) — the machinery seam
  WIDGETS_STATE_DIR       this panel's state dir
  WIDGETS_PLUGINS_DIR     the shell's plugins dir
  WIDGETS_MEM_ADD         the imbuuid-mem mem-add bin
"""

import importlib.util
import json
import os
import subprocess
import sys
from datetime import datetime

PLUGIN_ID = "somacomarchy.widgets"
SURFACE = "widgets"
REPO_URL = "https://github.com/SoMaCoSF/omarchy-widget-board"


# ----------------------------------------------------------------
# Paths (the fleet's conventions, mirrored from containerlib).

def state_home():
    return os.environ.get("XDG_STATE_HOME") or os.path.join(
        os.path.expanduser("~"), ".local", "state")


def state_dir():
    return os.environ.get("WIDGETS_STATE_DIR") or os.path.join(
        state_home(), "omarchy", "widgets")


def plugin_dir():
    return os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def plugins_dir():
    env = os.environ.get("WIDGETS_PLUGINS_DIR")
    if env:
        return env
    parent = os.path.dirname(plugin_dir())
    home_plugins = os.path.join(os.path.expanduser("~"),
                                ".config", "omarchy", "plugins")
    if os.path.isdir(parent) and os.path.basename(parent) == "plugins":
        return parent
    return home_plugins


def records_path():
    return os.path.join(state_dir(), "records.jsonl")


def settings_path():
    return os.path.join(state_dir(), "ui-state.json")


def now_iso():
    return datetime.now().astimezone().isoformat(timespec="seconds")


def _read_json(path):
    try:
        with open(path, "r", encoding="utf-8") as fh:
            return json.load(fh)
    except (OSError, ValueError):
        return None


def manifest_of(root):
    data = _read_json(os.path.join(root, "manifest.json"))
    return data if isinstance(data, dict) else {}


# ----------------------------------------------------------------
# The machinery seam: containerlib, located and imported.

def containerlib_candidates():
    """Where containerlib.py is looked for, in order: the
    explicit seam, the installed container tree beside this
    one in the plugins dir, and the dev super-tree sibling
    (the workspace layout the fleet's suites run in)."""
    out = []
    env = os.environ.get("WIDGETS_CONTAINER_LIB")
    if env:
        out.append(env if env.endswith(".py")
                   else os.path.join(env, "containerlib.py"))
    out.append(os.path.join(plugins_dir(), "somacomarchy.container",
                            "bin", "containerlib.py"))
    out.append(os.path.join(os.path.dirname(plugin_dir()),
                            "container-panel", "bin",
                            "containerlib.py"))
    return out


def load_containerlib():
    """(module, path) or (None, searched paths). The import
    is by file location so the container's own path logic
    (its plugin dir, its records) resolves against ITS tree,
    exactly as its own probe runs it."""
    searched = containerlib_candidates()
    for path in searched:
        if not os.path.isfile(path):
            continue
        try:
            spec = importlib.util.spec_from_file_location(
                "somacomarchy_containerlib", path)
            module = importlib.util.module_from_spec(spec)
            spec.loader.exec_module(module)
            return module, path
        except Exception:
            continue
    return None, searched


# ----------------------------------------------------------------
# Settings (the container's ui-state discipline).

def load_settings():
    data = _read_json(settings_path())
    return data if isinstance(data, dict) else {}


def save_setting(key, value):
    data = load_settings()
    data[key] = value
    os.makedirs(state_dir(), exist_ok=True)
    with open(settings_path(), "w", encoding="utf-8") as fh:
        json.dump(data, fh, indent=1, sort_keys=True)
        fh.write("\n")
    return data


# ----------------------------------------------------------------
# Records + the imbuuid-mem mirror (the container's pattern:
# one append-only log of this panel's own acts, each record
# mirrored best-effort; the receipt string rides the record).

def read_records():
    records = []
    try:
        with open(records_path(), "r", encoding="utf-8",
                  errors="replace") as fh:
            lines = fh.readlines()
    except OSError:
        return records
    for line in lines:
        line = line.strip()
        if not line:
            continue
        try:
            records.append(json.loads(line))
        except ValueError:
            continue  # per-line tolerant (the v0.10.0 lesson)
    return records


def _mint_record_id():
    """A PROVISIONAL IMBUUID-shaped record id (version
    nibble 8, os.urandom) — the harness's own posture."""
    import uuid as _uuid
    raw = bytearray(_uuid.uuid4().bytes)
    raw[6] = (raw[6] & 0x0F) | 0x80
    raw[8] = (raw[8] & 0x3F) | 0x80
    hexed = raw.hex()
    return "%s-%s-%s-%s-%s" % (hexed[0:8], hexed[8:12],
                               hexed[12:16], hexed[16:20],
                               hexed[20:32])


def mem_add_path():
    env = os.environ.get("WIDGETS_MEM_ADD")
    if env:
        return env if os.path.isfile(env) else None
    path = os.path.join(plugins_dir(), "somacomarchy.imbuuid-mem",
                        "bin", "mem-add")
    return path if os.path.isfile(path) else None


def _mirror_to_mem(record):
    path = mem_add_path()
    if not path:
        return "absent — imbuuid-mem is not installed"
    body = {"surface": SURFACE, "act": record["act"],
            "recordId": record["id"]}
    body.update(record.get("body") or {})
    try:
        proc = subprocess.run(
            [path, "--kind", "panel", "--source", PLUGIN_ID,
             "--summary", record["summary"],
             "--body", json.dumps(body)],
            capture_output=True, text=True, timeout=20)
    except (OSError, subprocess.SubprocessError) as exc:
        return "failed — mem-add did not run: %s" % exc
    if proc.returncode != 0:
        return "failed — mem-add exited %d" % proc.returncode
    return "written"


def append_record(act, summary, body=None):
    os.makedirs(state_dir(), exist_ok=True)
    records = read_records()
    record = {
        "seq": (records[-1]["seq"] + 1) if records else 1,
        "ts": now_iso(),
        "id": _mint_record_id(),
        "kind": "panel",
        "source": PLUGIN_ID,
        "surface": SURFACE,
        "act": act,
        "summary": summary,
        "body": body or {},
    }
    record["memReceipt"] = _mirror_to_mem(record)
    with open(records_path(), "a", encoding="utf-8") as fh:
        fh.write(json.dumps(record) + "\n")
    return record


# ----------------------------------------------------------------
# The board declaration: board.json in this tree — sections
# of cards in the container's widget grammar (declaration
# entries {id, type, source, gloss} and file entries
# {id, file}), read through containerlib's own shape pass so
# a malformed card is a stated problem, never a crash and
# never a silent blank.

def board_declaration():
    data = _read_json(os.path.join(plugin_dir(), "board.json"))
    if not isinstance(data, dict) \
            or not isinstance(data.get("sections"), list):
        return None
    return data


def _unknown_reading(entry, reason):
    return {"id": entry.get("id"), "type": entry.get("type"),
            "gloss": entry.get("gloss"),
            "source": entry.get("source"), "grade": "unknown",
            "text": "unknown", "problem": reason}


def resolve_board(lib):
    """(sections, problems) with lib = containerlib: each
    section's cards in declaration order, readings resolved
    against the context the container's own probe gathers
    (fleet rows, the instance store, the record log) — the
    same ctx shape, no new channel."""
    decl = board_declaration()
    if decl is None:
        return [], ["board.json is missing or unreadable — "
                    "the board has no declaration"]
    ctx = None
    sections, problems = [], []
    for section in decl["sections"]:
        if not isinstance(section, dict) \
                or not isinstance(section.get("cards"), list):
            problems.append("board section %r is malformed — "
                            "skipped" % (section.get("id")
                                         if isinstance(section, dict)
                                         else section))
            continue
        entries = section["cards"]
        decls, shape_problems = lib.widget_report(entries)
        problems.extend(shape_problems)
        if ctx is None:
            fleet_rows = lib.fleet_view()
            ctx = {
                "fleetRows": fleet_rows,
                "fleetIndexOk": bool(lib.fleet_index()),
                "instancesData": lib.load_instances(),
                "records": lib.read_records(),
                "recordsOk": os.path.isfile(lib.records_path()),
            }
        readings, _ = lib.resolve_widgets(entries, ctx)
        by_id = {r["id"]: r for r in readings}
        files, file_problems = lib.file_widget_rows(
            decls, plugin_dir(), PLUGIN_ID)
        problems.extend(file_problems)
        file_by_id = {r["id"]: r for r in files}
        cards = []
        for entry in decls:
            if lib.widget_form(entry) == "file":
                row = file_by_id.get(entry["id"])
                if row is not None:
                    cards.append(row)
            else:
                reading = by_id.get(entry["id"])
                if reading is not None:
                    cards.append(reading)
        sections.append({
            "id": section.get("id"),
            "title": section.get("title") or section.get("id"),
            "cards": cards,
        })
    return sections, problems


def degraded_board(reason):
    """The board when the machinery cannot be reached:
    every declared card present, graded unknown with the
    reason on its face — the shape of the board survives,
    the readings honestly do not."""
    decl = board_declaration()
    sections = []
    if decl is None:
        return sections
    for section in decl["sections"]:
        if not isinstance(section, dict) \
                or not isinstance(section.get("cards"), list):
            continue
        cards = []
        for entry in section["cards"]:
            if not isinstance(entry, dict):
                continue
            if "file" in entry:
                path = os.path.normpath(os.path.join(
                    plugin_dir(), str(entry.get("file"))))
                cards.append({
                    "id": entry.get("id"), "form": "file",
                    "file": entry.get("file"), "path": path,
                    "url": "file://" + path, "owner": PLUGIN_ID,
                    "missing": not os.path.isfile(path)})
            else:
                cards.append(_unknown_reading(entry, reason))
        sections.append({
            "id": section.get("id"),
            "title": section.get("title") or section.get("id"),
            "cards": cards,
        })
    return sections


# ----------------------------------------------------------------
# The probe assembly.

def build_probe():
    manifest = manifest_of(plugin_dir())
    lib, found = load_containerlib()
    if lib is not None:
        machinery = {"state": "found", "path": found}
        sections, problems = resolve_board(lib)
    else:
        machinery = {
            "state": "absent",
            "reason": "containerlib (the container's probe "
                      "machinery) was not found in any of: "
                      + "; ".join(found),
        }
        sections = degraded_board(machinery["reason"])
        problems = [machinery["reason"]]
    records = read_records()
    update_check = _read_json(os.path.join(
        state_dir(), "update-check.json"))
    return {
        "plugin": {"id": PLUGIN_ID,
                   "version": manifest.get("version"),
                   "repo": REPO_URL},
        "machinery": machinery,
        "board": {"sections": sections, "problems": problems,
                  "declaration": "board.json in this tree, in "
                                 "the container's widget "
                                 "grammar (SOM-DOC-11054 §11)"},
        "update": update_check,
        "settings": load_settings(),
        "records": {"count": len(records),
                    "recent": records[-10:]},
        "mem": {"present": mem_add_path() is not None},
    }


def state_blocks():
    """The State seat's blocks (ST discipline): identity,
    update standing, health, footprint, records, verdicts —
    read from bytes, never from claims."""
    probe = build_probe()
    files = []
    root = plugin_dir()
    for dirpath, _dirnames, filenames in os.walk(root):
        if ".git" in dirpath:
            continue
        for name in filenames:
            path = os.path.join(dirpath, name)
            try:
                files.append({"path": os.path.relpath(path, root),
                              "bytes": os.path.getsize(path)})
            except OSError:
                continue
    verdicts = []
    vpath = os.path.join(state_dir(), "verdicts.jsonl")
    try:
        with open(vpath, "r", encoding="utf-8",
                  errors="replace") as fh:
            for line in fh:
                line = line.strip()
                if line:
                    try:
                        verdicts.append(json.loads(line))
                    except ValueError:
                        continue
    except OSError:
        pass
    return {
        "plugin": probe["plugin"],
        "machinery": probe["machinery"],
        "update": probe["update"],
        "footprint": {"tree": root, "stateDir": state_dir(),
                      "files": len(files),
                      "bytes": sum(f["bytes"] for f in files)},
        "records": probe["records"],
        "mem": probe["mem"],
        "verdicts": verdicts[-10:],
    }
