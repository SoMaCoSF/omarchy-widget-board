#!/usr/bin/env python3
# Ghost Catalog: SOM-DOC-11063 | somacomarchy.widgets | SoMaCoSF
"""Suite for somacomarchy.widgets (the widget board).

Run from the tree root:

    python3 -m unittest discover -s tests -v

The probe tests run the shipped bins as subprocesses
against a fixture HOME: a fixture plugins dir carrying
stub tessera / removeyourdata trees (their probe bins
answer up), a fixture container state dir with seeded
session records, and a fixture state base with a seeded
preflight last-run — so every first-set card resolves
against bytes the test wrote. The degraded test copies
the tree somewhere the container's machinery cannot be
found and proves the board still answers, graded unknown.
The admission test runs the container's own discover()
over a fixture plugins dir holding this tree. The update
check is graded against a local git fixture of this tree
(hermetic — no network). QML is graded structurally (the
render itself is the qml-rig's act, recorded in BUILD.md).
"""

import hashlib
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BIN = os.path.join(ROOT, "bin")

# The machinery this panel reuses lives in the container's
# tree. Locate it the way the product does — the dev
# super-tree sibling, or an installed container tree — and
# let the machinery-dependent tests SKIP with the reason
# stated when no container tree is reachable (a bare clone
# on a clean machine): the fleet's stated-skip discipline.
# The hermetic tests (structure, update contract, degraded
# board) run anywhere.
def _find_container_bin():
    env = os.environ.get("WIDGETS_CONTAINER_LIB")
    candidates = []
    if env:
        candidates.append(env if env.endswith(".py")
                          else os.path.join(env,
                                            "containerlib.py"))
    candidates.append(os.path.join(
        os.path.dirname(ROOT), "container-panel", "bin",
        "containerlib.py"))
    candidates.append(os.path.join(
        os.path.expanduser("~"), ".config", "omarchy",
        "plugins", "somacomarchy.container", "bin",
        "containerlib.py"))
    for path in candidates:
        if os.path.isfile(path):
            return os.path.dirname(path)
    return None


CONTAINER_BIN = _find_container_bin()
clib = None
if CONTAINER_BIN:
    sys.path.insert(0, CONTAINER_BIN)
    import containerlib as clib  # noqa: E402

MACHINERY = unittest.skipUnless(
    clib is not None,
    "no container tree reachable (dev sibling or installed) "
    "— the machinery-dependent tests skip; the board's own "
    "degraded path is what a machinery-less box runs")

WEATHER_SHA = ("8b8a82d859cbc1b03ab429a2484cbf2a419aded318f"
               "c220b22876385231a84dc")
KLANG_SHA = ("97f2f5afd06b976813041e0e745a8fcefda74495ef73"
             "203c20b423b9830ffc21")
FLEET_STATE_SHA = ("d628e96d4531e310ec051d40d9906f97addbbd"
                   "49ec74525724edc6302c3bd713")


def run_bin(name, env, args=(), cwd=ROOT):
    full = dict(os.environ)
    full.update(env)
    proc = subprocess.run(
        [sys.executable, os.path.join(BIN, name)] + list(args),
        capture_output=True, text=True, env=full, cwd=cwd,
        timeout=60)
    return proc


def _write(path, text, executable=False):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(text)
    if executable:
        os.chmod(path, 0o755)


class Fixture(unittest.TestCase):
    """The fixture box: stub service plugins, seeded
    container records, a seeded preflight last-run."""

    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="widgets-test-")
        self.addCleanup(shutil.rmtree, self.tmp, True)
        self.home = os.path.join(self.tmp, "home")
        self.plugins = os.path.join(self.tmp, "plugins")
        self.cstate = os.path.join(self.tmp, "container-state")
        self.sbase = os.path.join(self.tmp, "state-base")
        self.wstate = os.path.join(self.tmp, "widgets-state")
        for pid, bin_name in (
                ("somacomarchy.tessera", "tessera-probe"),
                ("somacomarchy.removeyourdata", "ryd-probe")):
            _write(os.path.join(self.plugins, pid,
                                "manifest.json"),
                   json.dumps({"id": pid, "version": "0.0.0"}))
            _write(os.path.join(self.plugins, pid, "bin",
                                bin_name),
                   "#!/bin/sh\necho '{\"server\": {\"up\": true}}'\n",
                   executable=True)
        from datetime import datetime, timezone
        now = datetime.now(timezone.utc).astimezone() \
            .isoformat(timespec="seconds")
        records = [{"seq": i + 1, "ts": now,
                    "id": "fixture-%d" % i, "kind": "panel",
                    "source": "somacomarchy.container",
                    "surface": "chat", "sessionUuid": "sess-1",
                    "act": "send", "summary": "fixture act",
                    "body": {}}
                   for i in range(3)]
        _write(os.path.join(self.cstate, "records.jsonl"),
               "".join(json.dumps(r) + "\n" for r in records))
        _write(os.path.join(self.sbase, "preflight",
                            "last-run.json"),
               json.dumps({"verdict": "PASS — all rows ok",
                           "heals": "none recorded"}))
        self.env = {
            "HOME": self.home,
            "CONTAINER_PLUGINS_DIR": self.plugins,
            "CONTAINER_STATE_DIR": self.cstate,
            "CONTAINER_STATE_HOME": self.sbase,
            "WIDGETS_PLUGINS_DIR": self.plugins,
            "WIDGETS_STATE_DIR": self.wstate,
            "WIDGETS_CONTAINER_LIB": os.path.join(
                CONTAINER_BIN, "containerlib.py")
            if CONTAINER_BIN else "/nonexistent/containerlib.py",
        }

    def probe(self):
        proc = run_bin("widgets-probe", self.env)
        self.assertEqual(proc.returncode, 0, proc.stderr)
        return json.loads(proc.stdout)

    def cards(self, probe):
        out = {}
        for section in probe["board"]["sections"]:
            for card in section["cards"]:
                out[card["id"]] = (section["id"], card)
        return out


@MACHINERY
class TestProbe(Fixture):
    def test_probe_shape_and_machinery(self):
        probe = self.probe()
        self.assertEqual(probe["plugin"]["id"],
                         "somacomarchy.widgets")
        self.assertEqual(probe["machinery"]["state"], "found")
        self.assertEqual(probe["board"]["problems"], [])
        self.assertEqual(
            [s["id"] for s in probe["board"]["sections"]],
            ["fleet", "surfaces", "ambient"])

    def test_declared_cards_resolve(self):
        cards = self.cards(self.probe())
        updates = cards["updates"][1]
        self.assertEqual(updates["grade"], "ok")
        self.assertTrue(updates["text"].isdigit())
        services = cards["services"][1]
        self.assertEqual(services["grade"], "ok")
        self.assertEqual(services["text"], "2/2 up")
        self.assertEqual(len(services["legs"]), 2)
        activity = cards["activity"][1]
        self.assertEqual(activity["grade"], "ok")
        self.assertEqual(len(activity["points"]), 24)
        self.assertEqual(sum(activity["points"]), 3)
        self.assertEqual(activity["text"], "3")
        sessions = cards["sessions"][1]
        self.assertEqual(sessions["grade"], "ok")
        verdict = cards["verdict"][1]
        self.assertEqual(verdict["grade"], "ok")
        self.assertEqual(verdict["text"], "PASS — all rows ok")
        heal = cards["last-heal"][1]
        self.assertEqual(heal["grade"], "ok")
        self.assertEqual(heal["text"], "none recorded")

    def test_file_cards_resolve(self):
        cards = self.cards(self.probe())
        for wid, section in (("fleet-state", "fleet"),
                             ("weather", "ambient")):
            sec, card = cards[wid]
            self.assertEqual(sec, section)
            self.assertEqual(card["form"], "file")
            self.assertFalse(card["missing"])
            self.assertTrue(os.path.isfile(card["path"]))

    def test_open_receipts_and_settings_roundtrip(self):
        proc = run_bin("widgets-open", self.env)
        self.assertEqual(proc.returncode, 0, proc.stderr)
        record = json.loads(proc.stdout)
        self.assertEqual(record["act"], "open")
        self.assertIn("imbuuid-mem is not installed",
                      record["memReceipt"])
        probe = self.probe()
        self.assertEqual(probe["records"]["count"], 1)
        proc = run_bin("widgets-state", self.env,
                       args=("set", "activeTab", "state"))
        self.assertEqual(proc.returncode, 0, proc.stderr)
        probe = self.probe()
        self.assertEqual(probe["settings"]["activeTab"],
                         "state")

    def test_docs_whitelist(self):
        proc = run_bin("widgets-docs", self.env)
        listing = json.loads(proc.stdout)
        names = [d["name"] for d in listing["docs"]]
        self.assertIn("README.md", names)
        self.assertIn("board.json", names)
        proc = run_bin("widgets-docs", self.env,
                       args=("../manifest.json",))
        self.assertIn("error", json.loads(proc.stdout))


class TestDegraded(unittest.TestCase):
    """No containerlib anywhere: the board still answers,
    every declared card graded unknown with the reason, the
    file cards still resolved against the tree."""

    def test_machinery_absent(self):
        tmp = tempfile.mkdtemp(prefix="widgets-degraded-")
        self.addCleanup(shutil.rmtree, tmp, True)
        tree = os.path.join(tmp, "isolated", "widgets-panel")
        shutil.copytree(ROOT, tree,
                        ignore=shutil.ignore_patterns(".git"))
        env = {"HOME": os.path.join(tmp, "home"),
               "WIDGETS_CONTAINER_LIB":
                   os.path.join(tmp, "nope", "containerlib.py"),
               "WIDGETS_PLUGINS_DIR": os.path.join(tmp, "nope"),
               "WIDGETS_STATE_DIR": os.path.join(tmp, "state")}
        proc = subprocess.run(
            [sys.executable,
             os.path.join(tree, "bin", "widgets-probe")],
            capture_output=True, text=True,
            env=dict(os.environ, **env), timeout=60)
        self.assertEqual(proc.returncode, 0, proc.stderr)
        probe = json.loads(proc.stdout)
        self.assertEqual(probe["machinery"]["state"],
                         "absent")
        self.assertTrue(probe["board"]["problems"])
        for section in probe["board"]["sections"]:
            for card in section["cards"]:
                if card.get("form") == "file":
                    self.assertFalse(card["missing"])
                else:
                    self.assertEqual(card["grade"], "unknown")
                    self.assertEqual(card["text"], "unknown")
                    self.assertIn("containerlib",
                                  card["problem"])


class TestDeclaration(unittest.TestCase):
    @MACHINERY
    def test_board_declaration_clean(self):
        decl = json.load(open(os.path.join(ROOT, "board.json")))
        problems = []
        ids = set()
        for section in decl["sections"]:
            decls, probs = clib.widget_report(section["cards"])
            problems.extend(probs)
            for entry in decls:
                self.assertNotIn(entry["id"], ids)
                ids.add(entry["id"])
        self.assertEqual(problems, [])
        self.assertEqual(ids, {"updates", "services",
                                "activity", "fleet-state",
                                "sessions", "verdict",
                                "last-heal", "weather"})

    def test_widget_file_pins(self):
        def sha(name):
            with open(os.path.join(ROOT, "widgets", name),
                      "rb") as fh:
                return hashlib.sha256(fh.read()).hexdigest()
        self.assertEqual(sha("weather.qml"), WEATHER_SHA)
        self.assertEqual(sha("KLang.qml"), KLANG_SHA)
        self.assertEqual(sha("fleet-state.qml"),
                         FLEET_STATE_SHA)

    @MACHINERY
    def test_container_admission(self):
        tmp = tempfile.mkdtemp(prefix="widgets-admit-")
        self.addCleanup(shutil.rmtree, tmp, True)
        link = os.path.join(tmp, "somacomarchy.widgets")
        os.symlink(ROOT, link)
        old = os.environ.get("CONTAINER_PLUGINS_DIR")
        os.environ["CONTAINER_PLUGINS_DIR"] = tmp
        try:
            admitted, others = clib.discover()
        finally:
            if old is None:
                del os.environ["CONTAINER_PLUGINS_DIR"]
            else:
                os.environ["CONTAINER_PLUGINS_DIR"] = old
        surfaces = {s["surface"]: s for s in admitted}
        self.assertIn("widgets", surfaces)
        self.assertEqual(
            surfaces["widgets"]["container"]["content"],
            "Content.qml")
        reg = json.load(open(os.path.join(
            ROOT, "chat-surface.json")))
        closed = {"capture", "detach", "duplicate",
                  "artifacts", "chat"}
        self.assertTrue(
            set(reg["container"]["capabilities"]) <= closed)


KB_DIR = os.path.join(os.path.dirname(ROOT), "keybindings")
REGISTRY = unittest.skipUnless(
    os.path.isfile(os.path.join(KB_DIR,
                                "somacomarchy.widgets.json")),
    "the fleet keybindings registry is not beside this tree "
    "(dev super-tree layout) — the map ships in the registry, "
    "not in this repo")


@REGISTRY
class TestKeybindings(unittest.TestCase):
    def test_validator_clean(self):
        kb_dir = KB_DIR
        proc = subprocess.run(
            [sys.executable,
             os.path.join(kb_dir, "validate_keybindings.py")],
            capture_output=True, text=True, timeout=60)
        self.assertEqual(proc.returncode, 0, proc.stdout)
        self.assertIn("somacomarchy.widgets", proc.stdout)
        self.assertIn("VALID", proc.stdout)

    def test_map_mirrors_registration(self):
        kb_dir = KB_DIR
        kmap = json.load(open(os.path.join(
            kb_dir, "somacomarchy.widgets.json")))
        reg = json.load(open(os.path.join(
            ROOT, "chat-surface.json")))
        pairs = {(k["key"], k["action"]) for k in kmap["keys"]}
        reg_pairs = {(k["key"], k["action"])
                     for k in reg["container"]["keys"]}
        self.assertEqual(pairs, reg_pairs)


class TestUpdateCheck(unittest.TestCase):
    """The fleet update contract against a local git
    fixture of this tree: equal versions grade current; a
    bumped fixture manifest grades available."""

    def _fixture_repo(self, tmp, version):
        repo = os.path.join(tmp, "repo")
        shutil.copytree(
            ROOT, repo,
            ignore=shutil.ignore_patterns(".git", "tests",
                                          "__pycache__"))
        manifest = json.load(open(os.path.join(
            repo, "manifest.json")))
        manifest["version"] = version
        with open(os.path.join(repo, "manifest.json"),
                  "w", encoding="utf-8") as fh:
            json.dump(manifest, fh)
        subprocess.run(["git", "init", "-q", repo],
                       check=True)
        subprocess.run(["git", "-C", repo, "add", "-A"],
                       check=True)
        subprocess.run(
            ["git", "-C", repo, "-c", "user.email=t@t",
             "-c", "user.name=t", "commit", "-qm", "fixture"],
            check=True)
        return repo

    def test_check_grades(self):
        tmp = tempfile.mkdtemp(prefix="widgets-update-")
        self.addCleanup(shutil.rmtree, tmp, True)
        local = json.load(open(os.path.join(
            ROOT, "manifest.json")))["version"]
        env = {"HOME": os.path.join(tmp, "home"),
               "WIDGETS_PANEL_STATE_DIR":
                   os.path.join(tmp, "state1"),
               "WIDGETS_PANEL_REPO_URL":
                   self._fixture_repo(tmp, local)}
        proc = run_bin("widgets-update-check", env)
        self.assertEqual(proc.returncode, 0, proc.stderr)
        self.assertEqual(json.loads(proc.stdout)["state"],
                         "current")
        env = {"HOME": os.path.join(tmp, "home"),
               "WIDGETS_PANEL_STATE_DIR":
                   os.path.join(tmp, "state2"),
               "WIDGETS_PANEL_REPO_URL":
                   self._fixture_repo(os.path.join(tmp, "b"),
                                      "9.9.9")}
        proc = run_bin("widgets-update-check", env)
        self.assertEqual(proc.returncode, 0, proc.stderr)
        self.assertEqual(json.loads(proc.stdout)["state"],
                         "available")


class TestQmlStructure(unittest.TestCase):
    def read(self, name):
        with open(os.path.join(ROOT, name),
                  encoding="utf-8") as fh:
            return fh.read()

    def test_content_is_windowless_and_wraps(self):
        content = self.read("Content.qml")
        self.assertNotIn("FloatingWindow", content)
        self.assertNotIn("ComboBox", content)
        self.assertIn("Flow {", content)
        self.assertIn("Flickable", content)
        self.assertIn("widgetCenter", content)

    def test_cards_use_the_modules(self):
        card = self.read("Card.qml")
        self.assertIn("import Quickshell.Widgets", card)
        self.assertIn("ClippingRectangle", card)
        self.assertIn("Sparkline", card)
        host = self.read("WidgetCard.qml")
        self.assertIn("import Quickshell.Widgets", host)
        self.assertIn("ClippingRectangle", host)
        self.assertIn("Qt.createQmlObject", host)
        self.assertIn("property var center", host)

    def test_panel_chrome_and_rig_contract(self):
        panel = self.read("Panel.qml")
        self.assertIn("ChromeButton", panel)
        self.assertNotIn("ComboBox", panel)
        self.assertNotIn("\n        Button {", panel)
        self.assertIn("function open(", panel)
        self.assertIn("function showSeat(", panel)
        self.assertIn("property string view", panel)
        self.assertIn('sequences: ["Alt+1"]', panel)
        self.assertIn('sequences: ["Ctrl+Shift+U"]', panel)
        for name in os.listdir(ROOT):
            if name.endswith(".qml"):
                self.assertNotIn("ComboBox", self.read(name),
                                 name)

    def test_manifest_shape(self):
        manifest = json.load(open(os.path.join(
            ROOT, "manifest.json")))
        self.assertEqual(manifest["id"],
                         "somacomarchy.widgets")
        self.assertEqual(manifest["version"], "0.1.0")
        self.assertEqual(manifest["kinds"],
                         ["service", "panel"])
        for entry in manifest["entryPoints"].values():
            self.assertTrue(os.path.isfile(
                os.path.join(ROOT, entry)), entry)


if __name__ == "__main__":
    unittest.main()
