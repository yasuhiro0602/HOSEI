# Hosei final51 (2026-12-21) — Web master116: cell height redone at device conditions + My Page review-edit fix (supersedes final50)

Use this package only. final50 and earlier: do not push.
Version stays 1.0.2 (MARKETING_VERSION unchanged).
final50 was pushed and delivered as build 50 (ASC mail
2026-12-20 22:02 JST), so this package produces build 51
if it is the next one pushed.

## The change vs final50

Web: index.html and courses-boot.js only (master115 ->
master116). Every other Web asset is byte-identical to
final50, and the native code (Swift, plist, config) is
byte-identical to final50 — CapacitorHttp stays OFF,
MARKETING_VERSION stays 1.0.2, the CLMonitor gate stays
closed (clMonitorEnabled = false), Info.plist region /
localizations / URL scheme unchanged.
Deployed to preview as #161 (rollback = preview #160,
version 015077b5-4f72-45c7-a1af-2831a0f938ce).
Production Worker untouched (preview only, as always).

## 1. Cell height at the real device conditions (redo of final50)

Yasuhiro's device screenshots (2026-12-21 02:15) showed
Hosei cells clearly longer than Sophia's, although final50
reported an exact match. Root cause, found by re-measuring
at HIS conditions (440x956 viewport, top strip visible,
5-period display, real saved state):

- The final50 desk harness seed lacked the saved-state
  version flag, so the app skipped state restoration and
  was measured in a never-restored default state where the
  on-demand (OD) row is shown.
- On his device the saved state restores with the OD row
  OFF: an old migration derived "false" because he has no
  OD course placed, and every later save persisted false.
- The grid height is fixed, so with the OD row missing the
  same height is redistributed over 5 period rows only:
  cells 125.95 px (Sophia, OD row shown) -> 144.50 px
  (+18.55 px, +14.7%). That is the whole discrepancy; the
  CSS rules themselves were already identical to Sophia.

Fix (index.html, one-time migration): if the flag
localStorage "hosei-mikata-odrow-mig-v1" is absent, the OD
row is turned ON once and the flag is set. After the flag
exists the saved setting is never touched again, so a user
who later turns the OD row off in settings keeps it off
(verified). The boot snapshot digest includes the OD-row
setting, so the stale OD-off snapshot is invalidated
automatically.

Verified (real browser, 440x956, strip visible, his-state
seed): cell 144.50 -> 125.95 px, grid 774.5 px, OD row
90.69 px — exactly Sophia round72 under the same
conditions. Other viewports (667/852/932) still produce
computed row templates byte-equal to Sophia; credits-panel
open/close invariance, friend = own cell size, and the
longest-title spill checks are unchanged from final50.

## 2. My Page review edit button unresponsive

Device report: in My Page "my reviews", the edit button
did nothing for some reviews (delete worked). Reproduced
in a real browser: when the full course catalog (17,876
courses) is not loaded yet, byCode() returns null for a
review whose course is not in the timetable, and the edit
handler returned silently — a completely dead tap. Same
defect type as Sophia.

Fixes (exactly the audited three points):
1. Edit handler (renderCrevMine): on a null byCode it no
   longer returns silently. It disables the button, shows
   a "loading" label, loads the full catalog via
   window.__ensureFullCourses, then re-searches and opens
   the editor; on load failure the button is restored.
2. courses-boot.js boot subset: the saved-reviews scan
   used Object.keys on crev, but crev is saved as an
   array, so it only ever produced "0","1",... and no
   reviewed course ever entered the boot subset. Now
   iterates the array, so on-device reviews are editable
   from first launch.
3. switchView: "view-me" added to the __ensureFullCourses
   warm-up triggers, so opening My Page warms the catalog.

Cross-device reviews (posted on another device) already
prefill correctly once the editor opens — crevMineFor
falls back to the Firestore copy filtered by uid + year —
so no change was needed there.

Verified in a real browser with the catalog blocked:
on-device review of a non-timetable course now opens
immediately (fix 2); with the course also removed from
the boot subset, the first tap loads the catalog and the
retry opens the editor with the saved ratings prefilled
(fix 1), a failed load restores the button; the My Page
tab fires the catalog warm-up (fix 3); the in-timetable
control review still opens, and delete still works.
Regression harnesses unchanged from master115 results
(103: 60/60, 104: 58/58, 106: 23/23, 114: 24/24,
iCal: 19/19; 112: 79/80 and 110: 26/27 with only the
same pre-existing known failures as master115).

## Device proof still required (not done by this package)

Install the build from TestFlight, then on the real
device: Google AND Apple login; timetable cell size at
440x956 against Sophia; My Page review edit for a
non-timetable course; auto-attendance on a real class
day. Nothing is "fixed" until the device shows it.
