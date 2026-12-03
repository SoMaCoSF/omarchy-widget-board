<!--
Ghost Catalog
SOM-DOC-11063-v1.0.0
Title: widgets/ — the board's hosted widget files and their provenance
Status: SHIPPED with widgets v0.1.0
-->

# widgets/ — hosted widget files

The board's file-form widgets (SOM-DOC-11054 §11, W10–W14)
live here. `board.json` names them; `bin/widgets-probe`
resolves their paths against this tree; `Content.qml`'s
WidgetCard loads each file's text and builds it with
`Qt.createQmlObject` under the card, injecting this panel's
`center` (the container's superset shape, SOM-DOC-11054
§11 W11/W12) — so a file written for the desktop host or
the notification-center host renders here unchanged.

```mermaid
flowchart LR
    DECL["board.json<br/>file entry {id, file}"] --> PROBE["widgets-probe<br/>path resolved, existence stated"]
    PROBE --> HOST["Content.qml + WidgetCard.qml<br/>loads the file's text, injects center"]
    HOST --> CARD["the card renders the widget<br/>FULLY — or its error on its face"]
```

## Provenance

- `fleet-state.qml` — **ours** (SoMaCoSF), carried
  byte-identical from the container tree (sha256
  `d628e96d4531e310ec051d40d9906f97addbbd49ec74525724edc6302c3bd713`).
  The fleet's readings (updates, services, last heal) as
  one file in the contract, consuming the center superset's
  `readings` extension and degrading to a subset face on
  foreign hosts.
- `weather.qml` — **upstream, UNMODIFIED.**
  kosmosoid/omarchy-desktop-widgets at pin
  `004e85622e1a99adc91559aef275a140eca2c1a0`,
  sha256 `8b8a82d859cbc1b03ab429a2484cbf2a419aded318fc220b22876385231a84dc`.
  MIT, Copyright (c) 2026 kosmosoid (LICENSE read at the
  pin, holder verified 2026-12-03). The compatibility
  proof for the hosted contract: it loads in this host
  against the portable subset and renders fully at card
  size — the seat the container's strip could not give it.
- `KLang.qml` — **upstream, UNMODIFIED**, same pin,
  sha256 `97f2f5afd06b976813041e0e745a8fcefda74495ef73203c20b423b9830ffc21`.
  The weather widget's sibling i18n part; the contract's
  files resolve their siblings against their own
  directory, so it rides beside the file it serves.
