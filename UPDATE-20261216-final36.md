# Hosei final36 (2026-12-16) — version 1.0.2; content identical to final35

Use this package only. final35 and earlier: do not push.
final35 (version 1.0.1) compiled fine but Apple rejected the
TestFlight upload with error 90062: version 1.0.1 is already
approved, so its train is closed and new builds must carry a
higher version. final36 changes ONLY MARKETING_VERSION
1.0.1 -> 1.0.2 (x2 in project.pbxproj). Web (master97,
Sophia round61 attendance-drain port) and native code are
byte-identical to final35/final34.

## What changed vs final34 — Web only
- index.html: master96 → master97. Single insertion hunk
  (+16 lines) in `geoRecheck`: the periodic recheck (5-min
  interval + foreground return) now drains the native
  persistent event queue first —
  `if (tickPlugin) drainPendingFenceFixes(tickPlugin);` —
  guarded by `geoDrainHidden()` so the final30 background
  deferral rule is kept. This is Sophia round61 item 3
  (geoPeriodStartTick → processStoredPresence) in Hosei's
  shape: events that arrived while no live listener was
  attached (queued enter/exit, SLC, monitor events) are now
  judged at the next recheck instead of waiting for the
  next fence registration or foreground drain.
- Round61 items 1 (retroactive judgement), 2 (ack limits)
  and 4 (CLMonitor reconcile window) were audited against
  Hosei's design and are already satisfied (DEPLOY-LOG
  §1136, port-round61-20261216/ANALYSIS.md): Hosei judges
  every day/period in the evidence log on each drain, has
  no per-record ack (log pruning only after 10 days), and
  buckets monitor events by their own event date. Hosei's
  intentional 10-day evidence window (master93) is kept.
- All other web assets byte-identical to final34
  (terms/privacy, courses-*, plan-*, i18n-en, splash.jpg,
  icons). sw.js / manifest.webmanifest are NOT copied by
  sync-www.sh and stay as in final34.

## Native — byte-identical to final34 (do not re-audit)
- Swift untouched: CLMonitor stays gated OFF
  (`clMonitorEnabled = false`); attendance runs on
  CLCircularRegion fences (12) + SLC + the Web evidence
  log. Build 36 (final34) is device-confirmed to launch
  without the CLMonitor.init crash of builds 33-35.
- capacitor.config.ts untouched: CapacitorHttp
  `enabled: false` (LOGIN GATE — the global fetch/XHR
  patch breaks Firebase signInWithCredential).
- GoogleService-Info.plist is already in the repo (real
  file, REVERSED_CLIENT_ID matches Info.plist); this
  package does not carry it, same as final34.

## Verification (build script, all asserted)
- native/ tree byte-identical to final34 (incl. all Swift).
- index.html byte-identical to master97 and to the live
  preview #140 served bytes (MD5
  08059a3d67c1b1cb7fb3c6255bd8b334); round61 drain hunk
  present exactly once in geoRecheck.
- MARKETING_VERSION = 1.0.2 (x2 in project.pbxproj; was 1.0.1 in final35).

## Real-device checks after the new TestFlight build
Google + Apple login first (completion gate — login code is
unchanged, but every build must re-prove it). Then repeated
launches, and the attendance checks on the region + SLC
path (Always permission). The master97 change only widens
WHEN queued events get judged; judgement rules (start-time
spec, absence trust conditions, 60-min cap) are unchanged.
