# Hosei final48 (2026-12-20) — Web master113: credits panel / room chip / friend timetable / LMS attendance items (supersedes final47)

Use this package only. final47 and earlier: do not push.
Version stays 1.0.2 (MARKETING_VERSION unchanged). Build 42
was already delivered on 2026-12-19 (afternoon). The CI build
number is max+1, so: if none of final42–47 was pushed, this
package produces build 43; add +1 for each of them that was
pushed (all six pushed -> build 49).

## The change vs final47

Web: index.html only (master112 -> master113). Every other
Web asset is byte-identical to final47, and native code
(Swift, plist, config) is byte-identical to final47.
Deployed to preview as #158 (rollback = preview #157,
version ca982957-93f0-48bd-881a-571ed9d4f76f).

### 1. Credits panel no longer squashes the timetable

final46/47 removed #fitgrid-js, but the credits bar still
lived inside .tt-fill (a fixed-height flex column), so
opening the breakdown flex-shrank the grid to its
min-height. Measured in a real browser on master112:
period cells 109.52px -> 83.19px, grid 678.5px -> 540px.
Fix: the credits bar is moved OUT of .tt-fill into normal
flow (below it), and .tt-fill is min-height
calc(100% + 20px) instead of a fixed height. Measured on
master113 (headless Chrome, 393px wide, viewports
667/852/932): grid height and every cell height are
IDENTICAL with the panel closed and open (852px viewport:
678.5px / 109.52px both ways); the panel expands below
the grid, never overlaps it, and the page grows by exactly
the breakdown height (scroll height 882 -> 1449).

### 2. Placeholder room chip is centred

Real syllabus data contains 34 courses whose room is the
placeholder "未定" (one of them, X6009, actually renders in
the grid). It rendered as a left-anchored chip (measured:
left gap 5px, right gap 28.81px). Placeholder rooms
("未定" / "（教室名なし）" forms) now get the .rm-none
class at all four chip render sites (timetable normal +
on-demand cells, review grid, friend grid) and are centred
with equal margins (measured after fix: left 16.91px /
right 16.91px). Normal room chips are unchanged. Rooms
that are empty or "（…記載なし）" still render no chip.

### 3. Friend timetable at the same size as your own

The shared friend timetable used the generic grid rules:
70px fixed rows and 11.2px/9px title text, so long titles
were crushed to one line. The friend grid now carries the
same row template and a height derived from the own
grid's measured geometry (own grid minus its on-demand
row), and the own grid's title sizes (11.9px / f-m 11.4px /
f-s 10.4px, same line-heights). Measured on master113:
friend period cells 109.52px = own 109.52px (852px),
123.5px = 123.5px (932px), 73.89px vs 74.25px (667px);
title font 11.9px = own; long titles render exactly as in
the own grid (same title component); room chip never
overlaps the title (24–36px clear). The own timetable is
untouched.

### 4. LMS "出欠" items are no longer imported as tasks

Hosei has no Moodle-specific import; the import paths are
the Hoppii .ics file import and the generic iCal URL feed,
which share one pipeline (icalParse -> icalApplyEvents ->
icalApplyItems) that turned ANY imported event into a
task — including Moodle-style attendance sessions. Now,
with the same predicate as Sophia (title exactly "出欠",
or "出欠" at the start/end next to a separator, or a
CATEGORIES entry of "attendance"), attendance events are
skipped at import, are kept out of the local cache, and —
because imported tasks are rebuilt from the cache on every
apply — attendance items already imported disappear on the
next refresh/cache re-apply. Hand-made tasks (no icalUid)
are never touched, including a hand-made task literally
titled "出欠". Harness: 19/19 (import path, cache
re-apply path, manual-task preservation, predicate units).

## Verification (desk)

- Real-browser measurement (headless Chrome for Testing,
  CDP, seeded real courses): credits panel open/close cell
  invariance at 3 viewports; placeholder chip gaps
  5/28.81px -> 16.91/16.91px; friend-vs-own size parity
  (above). Files: verify113-20261220/measure*.json.
- Regression harnesses on master113: harness112 80/80,
  harness104 58/58, harness103 60/60, harness106 23/23,
  harness110 26/27 (the one failure asserts the style-block
  diff vs master110 is exactly one block; master113 adds
  exactly one intended block, master113-fixes),
  harness111-on113 42/47 (4 failures pre-exist on master112
  — final46-era parity assertions; 1 is the intentional
  TT_MAXP reference added by the friend-grid sizing).
- ical attendance harness (new): 19/19.
- Live preview #158: served index MD5 matches master113
  three times in a row (47e581d32aa29ce11259a106413048ce);
  sw.js VERSION = 47e581d32a. Production untouched.
- Native audit: capacitor.config.ts CapacitorHttp
  enabled:false (byte-identical to final47), Info.plist
  region ja / localizations [ja, en], URL scheme matches
  GoogleService-Info.plist REVERSED_CLIENT_ID,
  MARKETING_VERSION 1.0.2, CLMonitor gate off.

## Still device-gated (unchanged)

Google + Apple login on the new build; real-class-day
auto-attendance proof; the credits panel, friend
timetable, room chips and LMS import on a real device.
