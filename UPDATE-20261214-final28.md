# Hosei final28 (2026-12-14) — Swift compile fix for final27

Use this package only. final27 and earlier: do not push.
Version stays 1.0.1 (MARKETING_VERSION unchanged).

## What changed vs final27 (ONLY CampusFencePlugin.swift)
final27's GitHub build (run 49272686649) failed in SwiftCompile
of CampusFencePlugin.swift (3 failures, exit code 65) — the
crashfix-20261214 helper rewrite itself did not compile. The
constructs it introduced are the problem:
- NSLock lock()/unlock() called from asynchronous contexts:
  obtainMonitor() is async and the events-stream cleanup runs
  inside a Task. NSLocking methods are unavailable from async
  contexts in the current SDK's concurrency checking.
- CLMonitor carried as a Task<CLMonitor, Never> value
  (monitorTask / obtainMonitor() / stop()): CLMonitor is not
  Sendable, so it cannot cross as a Task result under the same
  checking.
Fix: the helper (CampusMonitorHelper) is restored to the exact
shape that has already passed CI three times — Hosei final26
(Build 29, delivered), Sophia round57, and Aoyama master59
(Builds 39/40, delivered):
- single stored `monitor: CLMonitor?`, created via
  ensureMonitor(); single events stream — start() is a no-op
  while eventsTask != nil and the stream's catch clears
  eventsTask so a later start() can resubscribe;
- `for try await` inside do/catch (CLMonitor.Events is a
  throwing sequence); monitor.add awaited without try;
  record(for:) Optional, record.lastEvent non-optional;
- callbacks delivered on the main queue as plain values.
The crashfix INTENT (preventing the diagnosed data race) is
realized through those proven constructs plus the fact that all
plugin entry points run on the main queue; the emergency kill
switch (UserDefaults campusFence.monitor.disabled.v1 stops only
the CLMonitor path) is kept unchanged in the plugin class.
Local verification: the helper was type-checked against
CLMonitor API stubs with a Swift 6.0.3 toolchain — zero errors
and zero warnings in both Swift 5 and Swift 6 modes, identical
in cleanliness to the Aoyama master59 bridge and the final26
helper, while the crashfix helper produced errors only at the
constructs above. The stubs cannot reproduce the Apple SDK
exactly, so the final compile confirmation is this package's
GitHub build. The runtime crash cause itself remains the
leading candidate, not proven (no .ips log yet).

## Everything else is final27, unchanged
- (1) Crash-fix attempt for the launch-time crash (see above —
  the diagnosis stands; only the helper's implementation shape
  changed back to the CI-proven one).
- (2) Task color field removed (master95, Sophia round58 form):
  color row and renderTaskColorPicker removed from the task
  sheet; saved colors still drive card rendering; editing writes
  back the saved color; new tasks use the standard color.
  Course color UI untouched.
- (3) Usage time measurement + admin display (master95):
  startUsageTimer at login, visible-only <=15 s deltas on a 5 s
  tick, flush at >=30 s / hidden / pagehide as
  { sec: increment } merge into users/{uid}/activity/{day};
  dashboard usage section (today's total, per-day average over
  recorded days in the last 14 days) and admin user-detail usage
  (today / 7 d / 30 d / total + last recorded day);
  permission-denied shows the "Firestore rules v11 required"
  hint. Measurement starts with final27/final28 clients; no past
  data exists and none is fabricated. The v11 rules draft stays
  at ~/workspace/hosei-no-mikata/firestore.rules.v11-draft (not
  in this package); publish it only if the hint appears.

## Package facts
- Web: master95 = preview #138 (index MD5
  7858db9b29ee49370554aaa55479c949, sw.js stamp 7858db9b29) —
  byte-identical to final27. Production untouched (master80).
- Native: byte-identical to final27 EXCEPT
  CampusFencePlugin.swift. capacitor.config.ts byte-identical
  (CapacitorHttp enabled: false — login gate).
- Verified for final27 content: harness95a 13/13, harness95b
  20/20, all inline/module scripts pass syntax checks.

## Real-device checks after build
Google + Apple login first (completion gate). Then:
1. Crash: launch repeatedly (incl. after force-quit and on
   campus entry) — check the launch-time crash is gone.
2. Task color behavior and admin usage display as in final27.
