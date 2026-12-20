# Hosei final50 (2026-12-20) — Web master115: timetable cell size unified to Sophia (supersedes final49)

Use this package only. final49 and earlier: do not push.
Version stays 1.0.2 (MARKETING_VERSION unchanged). Build 42
was already delivered on 2026-12-19 (afternoon). The CI build
number is max+1, so: if none of final42–49 was pushed, this
package produces build 43; add +1 for each of them that was
pushed (all eight pushed -> build 51).

## The change vs final49

Web: index.html only (master114 -> master115). Every other
Web asset is byte-identical to final49, and native code
(Swift, plist, config) is byte-identical to final49.
Deployed to preview as #160 (rollback = preview #159,
version 5f4e79cc-d5c7-48ed-9396-f2f5c653955d).

### Cell size unified to Sophia (Yasuhiro's order, 2026-12-20)

Measured with a real browser (headless Chromium, 393 px wide)
against Sophia round72, the current Sophia build:

Before (master114), Hosei differed from Sophia in exactly
three sizing rules, and every period cell came out ~0.7–0.8 px
taller at every viewport:

- timetable header row: Hosei 21 px vs Sophia 22 px
- lunch row: Hosei 17 px vs Sophia 18 px
- #view-tt top padding: Hosei 0 px vs Sophia 2 px (grid
  started 2 px higher, so the grid was 2 px taller overall)

master115 aligns all three (renderTT row template, and the
cellfit values), plus the next-strip padding/margin in the
same cellfit block (5/5/4 -> Sophia's 7/7/6), which is what
the grid loses when the strip is visible. After the change
the measured geometry is identical to Sophia at every
viewport, with and without the strip visible:

- grid height 536.61 / 721.61 / 801.61 px (667 / 852 / 932)
- period cells 82.11 / 116.70 / 130.69 px, cell width 67 px
- header 22 px, lunch 18 px, on-demand row 72 / 84.03 /
  94.09 px, gaps 2 px, columns 28 px + 5 x 67 px
- strip visible (Mon 10:35, break): grid 670.5 px, cells
  107.77 px, strip 37.11 px — identical to Sophia

Column widths, gaps and the fr distribution rule were
already identical and are unchanged.

### Friend timetable

The friend grid now takes its cell height from the own
grid's measured geometry (recorded by renderTT as
window.__ttGeom) instead of the fitted formula, which
drifted whenever the strip above the grid was hidden.
Measured after the change: friend cell height equals the
own cell height exactly at 667/852/932. Friend cell width
stays 66.59 px vs own 67 px (0.41 px from the sheet's 1 px
panel border — unchanged from master113's accepted state).

### Text spill guard (Yasuhiro's added condition)

Verified with the longest real titles and room strings in
the Hosei catalog (English titles up to 81 displayed chars,
room strings up to a 67-char URL) at 667 and 852:

- master114 had a distortion bug here: with a very long
  title placed, the grid height became indefinite
  (a side effect of master113's min-height .tt-fill) and
  every row stretched to the tallest content — grid
  889 px tall at a 667 px viewport, all cells 146 px.
  master115 makes the .tt-fill height definite again
  (height: calc(100% + 20px); the credits bar lives
  outside .tt-fill, so the master113 no-squash fix is
  preserved — grid height is unchanged open vs closed).
  With the worst-case titles placed, the grid now stays
  at exactly 536.61 / 721.61 px.
- Course cells now clip their content (overflow: hidden on
  #tt-grid / #sheet-friend course cells), so a title or
  room chip never paints outside its cell. Verified by
  hit-testing: points outside a cell never hit that cell's
  title. Room chips stay fully inside their cells in all
  measured cases; the change badge (top: 4 px, inside the
  cell) is unaffected. Normal-length titles render
  exactly as before.

## Verification (desk)

- Real-browser measurements: verify115-20261220/
  (measure-sophia.js, measure-hosei.js, measure-spill.js).
  Sophia round72 vs Hosei master114 vs master115 at
  393x667/852/932, plus a frozen-clock strip-visible run.
- Regression harnesses on master115: harness103 60/60,
  harness104 58/58, harness106 23/23, harness114-nextstrip
  24/24, harness-ical 19/19, harness112 79/80 and
  harness110 26/27 (the two single failures are the known
  line/style identity checks against lines that the
  master114/master115 changes intentionally replace;
  the functional checks inside them all pass — same as
  recorded for final48/final49).
- Diff master114 -> master115 is confined to index.html
  (renderTT rows + geometry record, friend grid sizing,
  cellfit padding/strip values in both duplicated blocks,
  and the master115-fixes style block). All other files
  byte-identical.
- Live preview #160: served index MD5 matches master115
  three times in a row (5b2aac472f781ed222d4d5b67d06cd2a);
  sw.js VERSION = 5b2aac472f. Production untouched.
- Native audit: capacitor.config.ts CapacitorHttp
  enabled:false (byte-identical to final49), Info.plist
  region ja / localizations [ja, en], URL scheme matches
  GoogleService-Info.plist REVERSED_CLIENT_ID,
  MARKETING_VERSION 1.0.2, CLMonitor gate off.

## Still device-gated (unchanged)

Google + Apple login on the new build; real-class-day
auto-attendance proof; the unified cell size on a real
device.
