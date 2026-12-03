<!--
Ghost Catalog
SOM-DOC-11063-v1.0.0
Title: BUILD — somacomarchy.widgets v0.1.0, the widget board
Status: SHIPPED v0.1.0 (2026-12-03)
-->

# BUILD — somacomarchy.widgets v0.1.0

The founder's order (2026-12-03 ~01:09 PT): *"are there
other ux modules we should be utilizing here — there has
to be an easier way — why dont you try and build a whole
widget panel right now."* Two halves: inventory + USE the
existing UX modules, and produce the panel-scale widget
surface. This file is the record of both.

**Verdict: SHIPPED v0.1.0.** The board renders in the rig
at 1440, 1280 and 1024 (renders read, §5); the suite is
green in the tree and in a fresh clone (§6); the
keybinding validator is clean (§4).

```mermaid
flowchart TD
    ORDER["founder order 2026-12-03<br/>modules first + a whole widget panel"] --> INV["§1 module inventory<br/>verdicts with evidence"]
    INV --> BOARD["§2 the board<br/>sections, cards, sources"]
    BOARD --> FILES["§3 the tree"]
    FILES --> RENDER["§5 renders read<br/>1440 · 1280 · 1024 wrap proof"]
    RENDER --> SHIP["v0.1.0 pushed<br/>suite green tree + clone"]
```

## 1. The module inventory (the founder's question, answered)

What exists, what this panel uses, what it rejected and
why. Evidence standard: greps and reads run 2026-12-03
against this workspace's trees and the shell fork.

| Module | Verdict | Evidence / reason |
|---|---|---|
| **Quickshell.Widgets** | **USED** — every card's shell is its `ClippingRectangle` | A real Quickshell module (the card/clipping primitive). Before tonight, **zero** fleet QML imported it (grep over every panel tree: no hits) — the founder's suspicion was correct: the primitive existed and the fleet hand-rolled `Rectangle` + `clip` instead. `Card.qml` and `WidgetCard.qml` both root in it. |
| **qs.Commons** (Style, Color) | **USED** | The shell's theme surface, as everywhere in the fleet: font scale, spacing, `foreground` / `accent` / `urgent` / `popups.background`. The board invents no theme of its own. |
| **qs.Ui** (the shell's component kit: Button, Toggle, Dropdown, PanelSectionHeader, PopupCard, … 33 files) | **NOT TAKEN** | The shell's own plugins import it heavily (43×), so it exists and is rich. Two bars: (1) the chrome law — SOM-DOC-11062 specced ChromeButton as THE panel button grammar precisely to end per-panel chrome drift; adopting `qs.Ui.Button` here would fork the grammar in the panel built to prove it. (2) It is the shell's in-tree kit, not a plugin-facing surface: parts of it bind shell internals (BarWidget, PluginBarApi, the shell's Model.js), and every fleet panel to date is guaranteed only qs.Commons by the plugin contract as practiced. Recorded as a candidate for a future chrome-spec revision, not this panel. |
| **QtQuick.Layouts + QtQuick Flow** | **USED** — the board's layout spine | `Flow` is the maintained wrap primitive: cards take the width they are given and wrap; a `Flickable` owns the vertical scroll. This is the direct cure for the container header's disease, which was hand-managing widths chip by chip until the identity line starved. |
| **QtQuick.Controls** | **NOT TAKEN** | The chrome law again: no stock `Button`/`ComboBox` anywhere in the tree (suite-asserted). The ComboBox class is additionally convicted in the container's own record — its popup ballooned into a giant empty rectangle on the founder's box, reproduced in this rig (container BUILD v0.4.1). Scrolling is Flickable's own; no Controls scrollbar is needed at this size. |
| **QtQuick.Shapes / QtQuick.Effects** | **NOT NEEDED** | Nothing on the board needs them: the hex mark and the sparkline are Canvas, the fleet's established way. |
| **The container's probe machinery** (`containerlib`) | **USED, as data** | `bin/widgetslib.py` locates and imports `containerlib` from the container plugin's tree (seam order: `$WIDGETS_CONTAINER_LIB` → installed sibling → dev sibling) and resolves `board.json` through its `widget_report` / `resolve_widgets` / `file_widget_rows`, against the same ctx its own probe gathers. Same source grammar, same grades — **no new data channel, no re-derived fleet logic.** |
| **ChromeButton** (SOM-DOC-11062) | **USED — the panel's only button** | Carried byte-identical from `container-panel/chrome-proposal/qml/ChromeButton.qml` (sha256 `15e718be…`). Seats, Update, Check, Close, doc pickers — this panel is the chrome grammar's first full citizen. |
| **Quickshell.Io** | **USED** | Process / StdioCollector / FileView — the fleet's process and file surface, and the hosted widgets' own. |
| Hand-rolled, honestly | Sparkline.qml; the card layouts; widgetslib.py | No module draws a series line; the container's strip had already hand-rolled the same Canvas at chip size — `Sparkline.qml` is that code at card size (same normalisation). Card interiors are composition, not primitives. `widgetslib.py` is the fleet's per-panel library pattern. |

## 2. The board as built

Sections and cards (declared in `board.json`, in the
container's widget grammar — the probe resolves, the QML
only renders):

| Section | Card | Form | Source |
|---|---|---|---|
| Fleet | updates | declared count | `fleet:updatesPending` |
| Fleet | services | declared tally | `verb:…tessera-probe:server.up` + `verb:…ryd-probe:server.up` |
| Fleet | activity | declared series | `records:sessionUuid@24h` → 24 points, card-size sparkline |
| Fleet | fleet-state | **file** | `widgets/fleet-state.qml` (ours; face-only → its face is the card's content) |
| Surfaces | sessions | declared count | `instances:conversation` |
| Surfaces | verdict | declared state | `state:preflight/last-run.json:verdict` |
| Surfaces | last-heal | declared state | `state:preflight/last-run.json:heals` |
| Ambient | weather | **file** | `widgets/weather.qml` (kosmosoid, byte-unmodified) — rendered **fully**: current conditions, hourly columns, five days |

Grades ride every declared card's face; a non-ok grade's
text is the grade's state word (W5). File cards carry
their load state (`loaded` / `missing` / `error` with the
error text on the card, W13 — one rule across both of our
hosts: a faceless root is nonconforming here too). The
card host injects the same `center` superset the
container injects (W11/W12, portable subset + `readings`),
so a file written for the desk or the notification center
renders here unchanged — weather is the proof: it loads,
fetches, and renders whole.

Hosting: `Panel.qml` (standalone window; seats Board /
State / Docs) and the container both host the same
windowless `Content.qml` — the registration in
`chat-surface.json` was verified admissible by the
container's own `discover()` in the suite.

## 3. The tree

```
Panel.qml  Content.qml  Probe.qml  Service.qml
Card.qml  WidgetCard.qml  Sparkline.qml  ChromeButton.qml
board.json  manifest.json  chat-surface.json
bin/  widgets-probe  widgets-state  widgets-open
      widgets-docs  widgets-update-check  widgets-update
      widgetslib.py  updatelib.py
widgets/  fleet-state.qml  weather.qml  KLang.qml  README.md
tests/test_widgets.py   renders/   README.md  BUILD.md  LICENSE
```

Update: the fleet contract (SOM-DOC-11016) via
`bin/updatelib.py`, carried from the CLI carrier's copy
with identity adapted; the apply is the generic
check → fetch → snapshot (state dir, never the plugins
dir) → install → enable, with verdicts appended to
`verdicts.jsonl`. Records: `bin/widgets-open` receipts
each open into this panel's `records.jsonl`, mirrored
into imbuuid-mem when present (the fixture render's State
seat shows the receipts landing).

## 4. Keybindings

Declared in `chat-surface.json` (`container.keys`) and
mirrored in the fleet registry
(`keybindings/somacomarchy.widgets.json`): Alt+1/2/3
seats in declared order, Ctrl+R refresh (Board),
Ctrl+U / Ctrl+Shift+U the update pair (State) — the
SOM-DOC-11058 panel grammar. The validator (with this
panel added to its surface map, `.bk-11063` kept) reports
**VALID: 9 surfaces, widgets 6 keys, 0 collisions,
0 shadows**.

## 5. Render record (the render law)

Rig: `qml-rig` offscreen, fixture HOME (fixture plugins +
a genuinely admitted preflight instance + seeded session
records + stub tessera/RYD probes answering up +
`WIDGETS_CONTAINER_LIB` at the workspace containerlib).
Renders **read** before ship:

- `renders/after-0.1.0-board-1440.png` — all 8 cards;
  weather fully rendered with live Open-Meteo data;
  sparkline drawn from the fixture records; grades on
  faces; no overflow, no clipped text.
- `renders/after-0.1.0-board-1280.png` — the same, clean
  at 1280.
- `renders/after-0.1.0-board-1024.png` — **the wrap
  proof**: Fleet wraps 3 + 1, the board scrolls
  internally, nothing crosses the window's edge.
- `renders/after-0.1.0-state-1440.png` — the State seat:
  identity, machinery path, footprint, and the open
  receipts accumulating (one per render's open).
- `renders/after-0.1.0-docs-1440.png` — the Docs seat
  (taken before README/BUILD existed; it shows the seat
  honestly reporting the missing README — re-rendered
  clean after both were written).

Two rig-fidelity gaps were found and fixed in the rig
itself (each a real-shell API the rig lacked; the board's
QML was correct against the shell in all three):
`Color.urgent` added to the rig's Color stub (the shell's
Color carries it, `#a55555`), `Process.exited` added to
the rig's Quickshell.Io Process (weather's `onExited`
handler), and a layout-faithful `Quickshell.Widgets`
stub (`ClippingRectangle` = Rectangle + clip) so the
module import resolves offscreen. One gap stands, stated:
the rig's Quickshell singleton stub has no `env()`, so in
rig renders weather's location file falls back to its
designed default place; on the shell, `env()` is native
and the Omarchy weather location resolves.

## 6. Test record

`tests/test_widgets.py` — 16 tests: the probe against a
fixture box (every first-set card resolving against bytes
the test wrote: tally 2/2 up, series summing to the
seeded acts, verdict text exact), the degraded board (an
isolated tree with no machinery reachable: probe still
answers, all declared cards `unknown` with the reason),
the declaration's shape through `containerlib` itself,
the widget files' sha256 pins, container admission
through the real `discover()`, the keybinding validator +
map/registration mirror, the update contract graded
against a local git fixture (current, then available on a
bumped manifest), and the QML structure (windowless
Content, Flow present, ClippingRectangle in both card
hosts, no ComboBox / stock Button anywhere).

Tree: **16/16 OK, no skips** (machinery + registry both
reachable in the dev layout). Fresh clone: **16 ran, OK
with 9 stated skips** — the machinery-dependent tests
(probe-against-fixture, declaration shape, admission)
and the registry tests skip with their reasons when no
container tree or registry is beside the clone, the
fleet's stated-skip discipline; the hermetic tests
(structure, update contract, the degraded board) run and
pass anywhere.

## 7. Remainders (honest)

- **The repo name moved.** The brief named
  `SoMaCoSF/omarchy-widgets`; that name is **already
  taken** on the account by an unrelated pre-existing
  project (created 2026-09-26, "Desktop widgets for
  Omarchy: a themed grid on your wallpaper" — not this
  plugin, and not overwritten: NEVER OVERWRITE). v0.1.0
  ships as **`SoMaCoSF/omarchy-widget-board`**; the plugin
  id is unchanged (`somacomarchy.widgets`), and a rename
  back is a founder call if the older repo is ever
  retired.
- **Box acceptance is the founder's.** The rig proves
  layout and data; the shell on OMEN-02 proves the panel.
  Nothing here has run in the real shell yet.
- **No bar widget.** v0.1.0 ships service + panel only;
  a bar presence for the board is a later call.
- **qs.Ui stays on the table** for the chrome spec's
  next revision (§1) — if the founder wants the shell's
  own kit adopted, that is a grammar decision, not a
  panel-local one.
- **The fleet index row is Witness's act** — this build
  ships the repo; the index bump lands with the fleet
  record, not here.

## QML load gate — v0.1.1 (2026-12-03)

- **The gate (fleet law).** Founder order, 2026-12-03
  ~04:28 PT: every panel ships with a load gate, after
  somacomarchy.forma's panel failed to launch on the
  founder's box for a type-mismatched QML initializer no
  structural test could see (forma 0.4.3 proved the
  pattern). `tests/qml_load_gate.py` loads Panel.qml, Service.qml and Content.qml
  under a real Qt6 runtime — the fleet qml-rig's venv,
  stubs and registered types, the surfaces' own processes
  running against a fixture HOME — captures every Qt
  warning, and fails on any invalid-assignment warning
  or any surface that errors or fails to create.
  `tests/test_widgets_qml_gate.py` drives it from the suite (stated
  skip when no rig is reachable, the fleet discipline).
- **Result.** First run on the v0.1.0 bytes: PASS —
  all three surfaces created, zero component errors,
  zero invalid assignments. Recorded warnings come from
  the hosted file widgets (the pinned, byte-unmodified
  weather.qml / KLang.qml): the rig's Quickshell stub
  has no `env()` function those files call, and
  weather.qml's `Unable to assign double to int` lines
  fire inside the hosted widget, not in the board's own
  surfaces. The hosted files stay byte-unmodified by
  design (SOM-DOC-11059 pin); the board's own surfaces
  are clean. No defect found in the board; no QML
  changed.
- **Grades, honestly.** Suite tally in the ship record.
  The gate proves the surfaces INSTANTIATE under a real
  Qt runtime; layout, look and feel on the device remain
  the founder's box grade, as every wave before.
