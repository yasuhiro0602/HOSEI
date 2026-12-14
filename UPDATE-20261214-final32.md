# Hosei final32 (2026-12-15) — launch-path alignment

Use this package only. final31 and earlier: do not push.
Version stays 1.0.1 (MARKETING_VERSION unchanged).

## Why
On Yasuhiro's device, Sophia / Aoyama / Komazawa no longer crash,
but Hosei still crashed at launch on final31. A three-way diff of
the whole launch path against the two proven shapes (Sophia
round60, Aoyama master62) found four remaining Hosei-only
differences in WHEN and HOW OFTEN the CLMonitor / SLC machinery
starts at launch. final32 aligns exactly those; the final31
crash measures (fresh v2 monitor name, no condition removal,
single-flight creation, baseline-first-read) are all kept.

## Swift changes (CampusFencePlugin.swift only)
1. Lifecycle gating (Sophia/Aoyama shape): SLC and CLMonitor no
   longer start unconditionally from inside region monitoring on
   every restore/register. They start only under
   authorizedAlways, are restored on relaunch only when their
   persisted "was running" flags (campusFence.slc.v1 /
   campusFence.clmonitor.v1) are set, and are started explicitly
   from registerFences and from the Always-upgrade callback.
2. checkMonitorStates no longer creates a monitor on demand:
   reconcileIfStarted() only reconciles against a monitor that
   start() already created (or is creating); otherwise it is a
   no-op (Aoyama master62's "state queries never create" rule).
3. The events-stream Task uses Sophia round60's [weak self]
   capture into the isolated consumeEvents method (final31 used
   a strong capture).
4. A location delivery with no one-shot fix in flight is treated
   as an SLC wake only while SLC monitoring is running.

## Everything else is final31, unchanged
- Web byte-identical to final31 (master96). capacitor.config.ts
  byte-identical (CapacitorHttp enabled: false — login gate).
  MARKETING_VERSION 1.0.1.
- Hosei's 12 monitor conditions (multi-campus), the durable
  event queue, the v2 monitor name and the baseline guard are
  unchanged.
- Type check: the modified helper was type-checked with the
  local Linux Swift 6.0.3 stub harness (CLMonitor API stubs) —
  0 errors in Swift 5 mode, Swift 6 mode, and Swift 6 mode with
  Sendable stubs. The harness proves isolation/typing of the
  helper, NOT the full Xcode build; CI is still the final
  compile proof.
- The runtime crash cause is still not proven by a .ips log
  (device-side only, requested repeatedly). This package removes
  the last launch-path differences from the proven shapes; it
  is not a proven cure until the device confirms.

## Real-device checks after build
Google + Apple login first (completion gate). Then FIRST: just
launch the app repeatedly (including after force-quit) and
confirm it no longer crashes at launch. Then the usual
attendance checks. Note: CLMonitor/SLC now run only under
"Always" location permission (the proven Sophia/Aoyama shape) —
that is the permission the auto-attendance feature asks for.
