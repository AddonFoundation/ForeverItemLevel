# Changelog

## 0.1.8 (alpha)

* Declared both Forever 1.60.1 (16001) and 1.60.2 PTR (16002) in the TOC. PTR runtime validation is pending.

## 0.1.7 (alpha)

* Increased the character stats average font by two points.

## 0.1.6 (alpha)

* Display equipped average above the General section of the Forever character stats pane. Reserve space above the scroll box and restore its original anchor when the character feature is disabled. Keep the paper doll average as a fallback when the stats pane is closed or unavailable.

## 0.1.5 (alpha)

* Resolve cached averages directly from the displayed unit tooltip GUID, including world-cursor tooltips without a usable unit token. Refresh after tooltip processing, on tooltip show, and after a matching inspection response. Added a separate unit tooltip display diagnostic.

## 0.1.4 (alpha)

* Deferred background inspection requests until after mouseover and tooltip processing, preferred the matching mouseover token, and removed the separate achievement-interaction distance check. The server still enforces inspection eligibility and range.
* Added the native inspected equipped average API for GUID-matched ready responses, with the equipment scan as fallback.

## 0.1.3 (alpha)

* Added icon and outside paper doll layouts, a lower-left average, and upper-left bag and bank labels. Existing non-default anchors select custom style during migration.
* Added gold item level text after the item name when the tooltip exposes its name row and lacks the native effective level.
* Updated mouseover inspection to start from the unit tooltip as well as the mouseover event, recover from unanswered requests, retry incomplete equipment and accept the tooltip unit token when GUID lookup has no token. Added mouseover diagnostics.

## 0.1.2 (alpha)

* Kept interface 16001 and the existing SavedVariables name. The installed baseline identified itself as 0.1.0 and still contained the unconditional tooltip hook described in the handoff.
* Replaced unconditional legacy tooltip scripts with typed processor callbacks and per-frame legacy capability checks. Rebuilt comparisons use effective link levels and check existing rendered lines.
* Replaced the half-second full-UI scan with equipment and item-data events, visible-container reads and coalesced refreshes. Bag and bank adapters use their respective button iterators and clear retired overlays.
* Added a native equipped-average probe and a documented fallback. Unresolved occupied slots and unconfirmed inspections show a pending state.
* Added GUID-matched inspection snapshots, short-lived mouseover caching and coordination with observed inspection requests.
* Split event dispatch, item data, equipment panels, inspection, tooltips and inventory into separate files. Added feature toggles, quality coloring control, reset, debug and runtime status.
