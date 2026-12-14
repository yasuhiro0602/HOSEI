# Hosei final33 (2026-12-15) — CLMonitor creation on the MainActor

Use this package only. final32 and earlier: do not push.
Version stays 1.0.1 (MARKETING_VERSION unchanged).

## Why — the crash site is now proven by .ips
Yasuhiro supplied three device crash logs, all identical:
App-2026-12-15-021537 / 021546 / 021551 (build 33,
com.yotuya.hosei, 2026-12-15 02:15 JST). Each is
EXC_CRASH / SIGABRT (abort() called); the exception backtrace
runs through Foundation's NSAssertionHandler into
**CLMonitor.init(_:)**, and the faulting thread's queue is
`com.apple.root.user-initiated-qos.cooperative` — the monitor
was being created on a Swift Concurrency cooperative
thread-pool thread, where CoreLocation's internal assertion
in CLMonitor.init fires. This is the confirmed crash site,
not a hypothesis.

## Swift change (CampusFencePlugin.swift only)
- ensureMonitor(): the single-flight creation task is now
  MainActor-isolated —
  `Task<CLMonitor, Never> { @MainActor in await CLMonitor(name) }`
  — so CLMonitor.init executes on the main thread (main queue,
  with a run loop). Single-flight is unchanged: the task is
  still stored synchronously and every concurrent caller
  awaits the same one.
- Context from the proven shapes: Sophia round60 creates the
  monitor inside its stored creation Task from an actor whose
  start() is invoked from main-queue plugin methods; Aoyama
  master62's plugin calls the helper's start() synchronously
  on the main queue and creates inside its stored creation
  Task. Hosei final32 kept the stored-Task shape but rooted
  the chain in the helper actor's cooperative executor, which
  is exactly the context the .ips shows crashing. final33
  pins creation to the MainActor explicitly.

## Everything else is final32, unchanged
- final31/final32 measures all kept: fresh v2 monitor name
  (the old v1 monitor is never opened, deleted, or
  re-registered), no condition-removal calls anywhere,
  baseline first-read guard (first record per condition is
  never judged), Always-only SLC/CLMonitor start, persisted
  "was running" restore flags, state queries never create a
  monitor (reconcileIfStarted), [weak self] events task, SLC
  delivery guard.
- Web byte-identical to final32 (master96).
  capacitor.config.ts byte-identical (CapacitorHttp
  enabled: false — login gate). MARKETING_VERSION 1.0.1.
- Type check: the modified helper was type-checked with the
  local Linux Swift 6.0.3 stub harness — 0 errors in Swift 5
  mode and in Swift 6 mode with Sendable stubs (the
  MainActor-annotated creation closure was probe-checked in
  both modes first). The harness proves typing/isolation of
  the helper, NOT the full Xcode build; CI is still the
  final compile proof.

## Real-device checks after build
Google + Apple login first (completion gate). Then FIRST:
just launch the app repeatedly (including after force-quit)
and confirm it no longer crashes at launch — the .ips says
the crash was CLMonitor creation at startup, so repeated
clean launches are the direct proof. Then the usual
attendance checks (CLMonitor/SLC run only under "Always"
location permission, as in final32).
