# Hosei final52 (2026-12-21) — Web master117: OD-row migration rebuilt in-state + review edit for off-catalog courses + build-change Web cache clear + Web version marker + snapshot Web-version gate (supersedes final51)

Use this package only. final51 and earlier: do not push.
Version stays 1.0.2 (MARKETING_VERSION unchanged).
final51 was pushed and delivered as build 51 (ASC mail
2026-12-21 03:21 JST), so this package produces build 52
if it is the next one pushed.

## The change vs final51

Web: index.html only (master116 -> master117). Every other
Web asset is byte-identical to final51.
Native: ONE file changes on purpose —
plugins/campus-fence .../CampusFencePlugin.swift gains the
build-change Web-cache clear (item 3 below; same shape as
Komazawa Swift master58, CI-proven there). Everything else
native is byte-identical to final51: CapacitorHttp stays
OFF, MARKETING_VERSION stays 1.0.2, the CLMonitor gate
stays closed (clMonitorEnabled = false), Info.plist region
/ localizations / URL scheme unchanged, login paths
untouched.
Deployed to preview as #163 (version
0ff94955-1739-4124-b0d8-0db96f5a6f54; rollback = preview
#162, version 1dc6ac39-53bd-4073-bc90-3acd240b21d6).
Production Worker untouched (preview only, as always).

## 1. OD-row migration rebuilt (cell height, device report)

Yasuhiro installed build 51 and the cells were STILL too
long on his device: the master116 migration did not take
effect under his real saved state. Re-investigation
(investigate-final51-device-20261221.md) narrowed it to
three paths, and all three were REPRODUCED in a real
browser against master116:

1. Kill-before-save: the migration consumed the global
   localStorage flag at restore time but never saved the
   corrected value itself. Measured: >=6 s after boot the
   flag was set while the saved state still held
   ttShowOd=false (in-memory only was true). A kill in
   that window leaves false on disk forever; the next
   boot with that disk state renders showOd=false.
2. Cloud import: syncStatePull/__stateImport overwrote
   the state with a cloud copy holding ttShowOd=false;
   with the flag already consumed, no re-migration ran
   and false became permanent (measured: after import,
   effective value and saved value both false).
3. Guest-key consumption: the boot-time restore runs on
   the guest key when the uid hint is unresolved and
   consumed the flag there; the later restore of the
   user's own state never migrated (measured: after
   account switch, showOd=false).

Fix (master117, index.html): the migration marker now
lives INSIDE the saved state itself (odRowMig, written by
__snapshot, not stripped from cloud sync). On every
__persistRestore — boot, account switch and cloud import
alike — a state without the marker gets TT_SHOW_OD=true
applied, and the corrected state (value + marker) is
saved immediately at the end of that same restore,
bypassing the unchanged-content skip (an imported raw
string can otherwise survive on disk when the corrected
snapshot coincides with the pre-import one). After the
marker exists the setting is never touched again, so a
user who turns the OD row off in settings keeps it off
(verified: marker-present state with ttShowOd=false
restores as false).

Verified in a real browser against master117, same
scenarios: (1) boot from a false/no-marker state persists
ttShowOd=true + odRowMig=1 during the restore itself;
(2) importing a false/no-marker cloud state ends with
effective value true AND disk state true + marker;
(3) guest boot no longer affects the account state —
switching accounts migrates that state on its own
restore (disk true + marker); fresh state defaults to
OD on with the marker. Grid at 440x956 re-measured:
cells 125.95 px, grid 774.5 px, OD row 90.69 px —
identical to the Sophia baseline, as in final51.

ttMaxP audit (same sweep): Hosei has only 5/6 options in
the settings UI (no 4-period option like Aoyama had), and
the restore rule is already the corrected Sophia-verbatim
form (saved 5 adopted; anything else re-derived, so the
old default 6 never sticks). No stuck-value path exists
for ttMaxP in Hosei — no change made.

## 2. Review edit for courses missing from the catalog

The master116 fix opened the editor after loading the
full catalog, but if the course code is NOT in the
catalog at all (e.g. a course removed in a later year),
byCode still returned null and the handler returned
silently — the tap stayed dead. Reproduced on master116
with a review whose code exists in no catalog: catalog
fully loaded, tap edit, nothing happens.

Fix (master117): the review record itself carries
everything the editor needs (code, teacher, term, the
user's own ratings and comment), so when no catalog
course can be resolved — after a successful load, on
load failure, or when the loader is unavailable — the
editor now opens with a course stub built from the
review, prefilled from that exact record (openCreview
gained an explicit-record parameter; submit updates that
record in place instead of re-deriving it by current
year). The title falls back to the course code, the same
fallback the my-reviews list already uses. Firestore-only
reviews (posted on another device) open the same way.

Verified in a real browser: off-catalog review opens
with ratings + comment prefilled and the update-style
submit label; submitting edits the same record in place
(review count unchanged, no duplicate); same result when
the catalog load is forced to fail; a Firestore-only
review opens prefilled too; the in-timetable control
review still opens as before.

## 3. Native: clear Web HTTP cache when the build changes

Hub-wide instruction (same shape as Komazawa package bb /
Swift master58). CampusFencePlugin.load() now calls
clearWebHTTPCacheIfBuildChanged() first: when the
"short (build)" string differs from the UserDefaults
record, it removes ONLY WKWebsiteDataTypeDiskCache and
WKWebsiteDataTypeMemoryCache from the default website
data store. Local storage, cookies, IndexedDB and every
other data type are untouched, so app data and the
Firebase Auth session survive. Same-build launches do
nothing. The function body is byte-identical to
Komazawa's CI-proven implementation; the Hosei plugin
diff contains only this addition (import WebKit, the
defaults key, the load() call, the function), and the
file passes a Swift syntax parse. Login paths,
CapacitorHttp (OFF) and the CLMonitor gate are unchanged.

## 4. My Page Web version marker

My Page now shows "Web master117" at the bottom (same
placement/shape as Komazawa's "Web master75"), so the
Web content actually running on a device can be identified
by eye. Confirmed present in the preview served HTML.

## 5. Boot snapshot gets a Web-version gate

Re-checked with the pattern that was the confirmed root
cause at Komazawa (their snapshot had no Web-version gate
and their cloud state re-injected snap + ttMaxP):

- Hosei's cloud state does NOT contain the snapshot: the
  tt-snap lives only in its own on-device keys
  (hosei-mikata-ttsnap-v1::<uid>), __snapshot() has no
  snap field, and __stateExport/__stateImport never touch
  it. The Komazawa re-injection path does not exist here.
  (ttMaxP does travel in the cloud state, but Hosei's
  restore re-derives it except for the adopted default 5 —
  see the ttMaxP audit in item 1.)
- But Hosei's snapshot validity had NO Web-version gate
  either: only the data digest and the week. A snapshot
  holds rendered grid HTML + the grid's inline style, so
  after a Web update whose data inputs are unchanged, the
  previous build's baked HTML could still be painted at
  boot. master117 adds the gate in tt-snap-boot: a stored
  Web version (hosei-mikata-webver-v1) is compared with
  "master117"; on the first boot after a version change,
  ONLY the snapshot keys are deleted and the snapshot is
  rebuilt from the live render. Login, timetable, tasks
  and every other state key are untouched.

Verified in a real browser: with the stored version at
the old value, the boot discards the snapshot before it
is read (boot diagnostics report "none", the version
record advances, the account's saved state is byte-
untouched); with the stored version current, the gate
passes through and the pre-existing digest check rejects
a stale snapshot exactly as before ("version-mismatch").

## Regression harnesses (master117, desk / real browser)

103: 60/60, 104: 58/58, 106: 23/23, 114: 24/24 —
112: 79/80 and 110: 26/27 with only the same pre-existing
known failures as master116. No new failures.

## Device proof still required (not done by this package)

Install the build from TestFlight, then on the real
device: Google AND Apple login; timetable cell size at
440x956 against Sophia; My Page review edit for a
non-timetable / off-catalog course; the "Web master117"
marker visible in My Page; auto-attendance on a real
class day. Nothing is "fixed" until the device shows it.
