<!--
Ghost Catalog
SOM-DOC-11063-v1.0.0
Title: somacomarchy.widgets — the widget board
Status: SHIPPED v0.1.0
-->

# Widgets — the widget board

`somacomarchy.widgets` is the fleet's widget panel: a
**board** of widget cards in three sections — **Fleet**,
**Surfaces**, **Ambient** — that hosts both of the fleet's
widget forms at card size.

- **Declared widgets** (the container's widget grammar,
  SOM-DOC-11054 §11) render as reading cards: value,
  gloss and grade on the face, a tally's legs listed, a
  series drawn as a real card-size sparkline.
- **Single-file QML widgets** (the harvested one-file
  contract, SOM-DOC-11059/11060) render **fully** — the
  whole item is the card's content, the host the
  container's header strip could not be. kosmosoid's
  weather widget rides here byte-unmodified as the
  contract's compatibility proof, beside the fleet's own
  fleet-state widget.

Every reading resolves through the **container's own
probe machinery** (`containerlib`, imported from the
container plugin's tree): the same source grammar, the
same grades, no new data channels. A source that cannot
be read renders its grade's state word on the card, never
a fabricated number; if the machinery itself is absent,
the board says so and every declared card grades
`unknown` with the reason on its face.

```mermaid
flowchart LR
    BOARD["board.json<br/>sections of cards"] --> PROBE["bin/widgets-probe"]
    PROBE -->|"imports"| LIB["containerlib<br/>(the container's tree)"]
    LIB --> FLEET["fleet index · instance store<br/>container records · state files<br/>plugin probe verbs"]
    PROBE --> CONTENT["Content.qml — the board"]
    CONTENT --> CARDS["Card.qml — declared readings"]
    CONTENT --> HOST["WidgetCard.qml — file widgets, fully rendered"]
    PANEL["Panel.qml — standalone window"] --> CONTENT
    CONTAINER["the container (host)"] --> CONTENT
```

## Built on the modules, not around them

The board exists because the fleet was hand-rolling
primitives that maintained modules already provide
(SOM-DOC-11063, the module inventory is in BUILD.md):

- **Quickshell.Widgets** — `ClippingRectangle` is every
  card's shell (the module's card primitive; no fleet QML
  imported it before this panel).
- **QtQuick Flow** — the wrapping card layout. Cards wrap
  or the board scrolls internally at any width; nothing
  overflows. The container header's over-subscription
  disease is the named anti-pattern this layout replaces.
- **qs.Commons** — Style and Color, the shell's theme
  surface, as everywhere in the fleet.
- **ChromeButton** (the chrome spec, SOM-DOC-11062) —
  the panel's only button: seats, Update, Check, Close,
  doc pickers. This panel is that grammar's first full
  citizen; no stock QtQuick.Controls button appears in
  the tree.

## Seats

- **Board** — the board itself.
- **State** — identity, the machinery seam's state,
  update standing, footprint, records, verdicts, and the
  **Check / Update** buttons of the fleet update contract
  (SOM-DOC-11016) against this plugin's own repo.
- **Docs** — this tree's shipped documents.

Every open receipts one record into this panel's own log
(`bin/widgets-open`), mirrored into imbuuid-mem when
present. The board is also a container surface:
`chat-surface.json` registers it, and the container hosts
the same `Content.qml` — one board, two hosts, no fork.

## Install

```sh
omarchy plugin add https://github.com/SoMaCoSF/omarchy-widget-board --enable
```

Then open the Widgets panel from the shell. The container
plugin is the board's data machinery: with it installed,
the readings resolve; without it, the board still opens
and grades its cards `unknown`, stating why.

## Tests

```sh
python3 -m unittest discover -s tests -v
```

## License

MIT. The hosted `widgets/weather.qml` and
`widgets/KLang.qml` are upstream work (MIT, © 2026
kosmosoid), carried unmodified — provenance and pins in
`widgets/README.md`.
