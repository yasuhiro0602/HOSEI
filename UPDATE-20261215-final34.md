# Hosei final34 (2026-12-15) — CLMonitor gated OFF by default (proven-launching build first)

Use this package only. final33 and earlier: do not push.
Version stays 1.0.1 (MARKETING_VERSION unchanged).

## Why — build 35 (final33) died the same death
Yasuhiro supplied the final33 crash log:
App-2026-12-15-033518.ips (build 35, com.yotuya.hosei,
2026-12-15 03:35 JST). It is identical in shape to builds
33/34: EXC_CRASH / SIGABRT, exception backtrace through
NSAssertionHandler into **CLMonitor.init(_:)**, faulting
thread queue still
`com.apple.root.user-initiated-qos.cooperative`, App frame
offsets essentially unchanged. final33's MainActor pin on
the creation task did NOT change the creation context on a
real device. Rather than guess at the creation context a
third time, final34 first establishes a build that provably
launches: it never creates a CLMonitor at all.

## Swift change (CampusFencePlugin.swift only)
- New compile-time gate in the plugin class:
  `private static let clMonitorEnabled = false`, funnelled
  through `monitorGateClosed` (the gate OR the existing
  `campusFence.monitor.disabled.v1` kill switch).
- `startMonitorIfNeeded()` — the only caller of the
  helper's `start()`, and therefore the only path that can
  create a CLMonitor — returns immediately while the gate
  is closed. Every entry point (registerFences, relaunch
  restore, authorization upgrade, checkMonitorStates)
  funnels through it, so no CLMonitor is created or
  started anywhere in this build.
- `checkMonitorStates` resolves `monitor: false` while
  gated — the same contract as iOS < 17 and the
  pre-final23 builds — so the JS side uses the region path
  and nothing else changes.
- The CLMonitor implementation itself is NOT removed: the
  helper, the v2 monitor name, the no-removal rule, the
  baseline first-read guard and final33's MainActor
  creation task all stay in the file, unreachable.
  Re-enabling is a one-line flip of `clMonitorEnabled`,
  to be done only after a creation context is proven on a
  real device.

## What keeps working (the pre-CLMonitor attendance path)
Location attendance judgement continues exactly as in the
builds up to final22, which never crashed at launch:
CLCircularRegion fences (12, all campuses) + SLC wake-ups
+ the Web-side evidence-log judgement at class start time
(master85-93: enter/exit events persisted natively, judged
by their own timestamps, absence trust conditions, 60-min
un-exited cap). The only capability paused while the gate
is closed is CLMonitor's retroactive record reconciliation
(monitorInside) — an additional recovery path, not the
primary judgement path. SLC and region monitoring are
unchanged (Always-only start, persisted-flag restore,
[weak self], SLC delivery guard all kept).

## Everything else is final33, unchanged
- Web byte-identical to final33 (master96).
  capacitor.config.ts byte-identical (CapacitorHttp
  enabled: false — login gate). MARKETING_VERSION 1.0.1.
- Type check: the helper was re-checked with the local
  Linux Swift 6.0.3 stub harness (0 errors, Swift 5 mode
  and Swift 6 mode with Sendable stubs), and the full
  plugin file was type-checked against the full stub set —
  the error set is identical to final33's (stub artifacts
  only, no new errors). The harness proves typing, NOT the
  full Xcode build; CI is still the final compile proof.

## Real-device checks after build — this is the decisive test
Google + Apple login first (completion gate). Then launch
the app repeatedly (including after force-quit).
- If final34 launches cleanly where builds 33-35 crashed
  at launch, that CONFIRMS CLMonitor creation was the
  crash cause: it is the only behaviour this build removes.
- If it still crashes at launch, CLMonitor is exonerated
  and the next .ips (build 36+) becomes the primary
  evidence — please share the newest App-*.ips in that
  case.
Then the usual attendance checks on the region + SLC path
(Always permission; CLMonitor reconciliation is off, so
judgement relies on fence enter/exit events and fixes,
as in the final22-era builds).
