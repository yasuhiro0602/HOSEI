# Hosei final31 (2026-12-14) — CLMonitor crash response

Use this package only. final30 and earlier: do not push.
Version stays 1.0.1 (MARKETING_VERSION unchanged).

## Why
Yasuhiro updated to a new build (presumed final30; which-final
confirmation pending) and it still crashed on his device.
Aoyama's investigation points at the persisted CLMonitor state
left by the older builds: a new build that opens the old
monitor and cleans up (removes) its conditions at launch
crashes at the same place on every launch. Sophia's round59
actor form also failed CI (events loop inside a Task closure);
round60 fixed it by moving the loop into an isolated method.
final30's helper follows the round59 shape and still contains
a condition-removal path, so final31 aligns both points.

## Swift changes (CampusFencePlugin.swift only)
1. Fresh monitor name: campusFence.monitor.v1 ->
   campusFence.monitor.v2. The v1 monitor is never touched
   again — not opened, not deleted, not re-registered; iOS
   keeps it dormant.
2. No condition removal anywhere: helper.stop() drops the
   monitor.remove(id) calls entirely; it only cancels the
   events task and drops references (Aoyama master62 form).
   The CLCircularRegion path is unchanged.
3. Events loop moved into the actor-isolated consumeEvents()
   with an eventsGeneration guard, so a stale consumer cannot
   clear a fresh consumer's eventsTask (Sophia round60 form).
   Monitor creation stays single-flight (stored Task, actor).
4. Baseline-first-read: the first record read per condition
   from the fresh v2 monitor only establishes a UserDefaults
   baseline (campusFence.clmonitorBaseline.v2) and is never
   reported, so the name switch itself cannot produce a false
   attendance/absence. The same record read again stays
   suppressed; only a changed record is reported.
Kill switch campusFence.monitor.disabled.v1 kept. Multi-fence
conditions, reconcile semantics beyond the baseline guard,
event kinds and timestamps unchanged.

## Everything else is final30, unchanged
- Web byte-identical to final30 (master96). capacitor.config.ts
  byte-identical (CapacitorHttp enabled: false — login gate).
  MARKETING_VERSION 1.0.1.
- Type check: the new helper body was type-checked with the
  local Linux Swift 6.0.3 stub harness (CLMonitor API stubs) —
  0 errors in Swift 5 and Swift 6 modes. The harness proves
  isolation/typing of the helper, NOT the full Xcode build;
  CI is still the final compile proof.
- The runtime crash cause is still not proven by a .ips log
  (device-side only, requested). This package is built on the
  presumption that the crashed build was final30.

## Real-device checks after build
Google + Apple login first (completion gate). Then FIRST:
just launch the app repeatedly (including after force-quit)
and confirm it no longer crashes at launch. Then the usual
attendance checks (enter campus before class, stay through
the start time, leave, reopen later -> auto attendance; the
first monitor read after install is a baseline, so judge
from the second transition onward).
