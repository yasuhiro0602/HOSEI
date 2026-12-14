# Hosei final30 (2026-12-14) — Sophia round59 crash-audit alignment

Use this package only. final29 and earlier: do not push.
Version stays 1.0.1 (MARKETING_VERSION unchanged).

## Judgement on the three Sophia round59 fixes
1. CLMonitor serialization (double-creation race): MISSING in
   final29 -> aligned in this package (Swift, see below).
2. State-get thread unification (hop to main): ALREADY PRESENT in
   Hosei — every @objc plugin method, including checkMonitorStates
   (the getMonitorState equivalent), already hops to the main queue
   first. No change.
3. Defer heavy recovery/reconcile while backgrounded: MISSING in
   final29 -> aligned in this package (Web master96, see below).
Admin tap (Sophia #391: detail rendered, view switch not called):
re-checked — Hosei's dashboard tap already switches the view
(admShowView35 after admuOpenUser) and the search path is already
inside the admin-user view. No change needed.

## Swift change (CampusFencePlugin.swift only)
CampusMonitorHelper is now an actor, in Sophia round59's shape,
adapted to Hosei's multi-condition design:
- Handlers (onEvent / onReconciledInside) are injected at init as
  private lets — no mutable handler properties to race on.
- ensureMonitor() is single-flight: concurrent callers await the
  SAME stored creation Task instead of each creating a CLMonitor;
  the nil-check and the Task assignment happen in one synchronous
  segment, which the actor serializes. (The monitorTask construct
  rejected in final28 was crashfix carrying the monitor OUT of an
  async function as a Task value across isolation boundaries; here
  the Task never leaves the actor.)
- eventsTask is cleared when the events stream ends for ANY reason
  (error or finish), so a later start() can resubscribe.
- Plugin call sites now hand plain values via Task { await ... }
  (start / reconcile / stop). Kill switch
  campusFence.monitor.disabled.v1 kept. Multi-fence conditions,
  reconcile semantics, event kinds and timestamps unchanged.
- One literal deviation from Sophia's round59 text, documented:
  the events task uses a STRONG self capture instead of
  [weak self] + guard-let. The weak-self form makes the task
  closure nonisolated, so the final `self.eventsTask = nil` is a
  hard compile error — proven by stub typecheck (the identical
  line in Sophia's own helper extracted verbatim produces the
  identical error) and a minimal repro; the strong form is
  clean. The retain cycle is broken by stop(). Stub typecheck
  (Linux Swift 6.0.3, CLMonitor API stubs): final30 helper has
  NO Swift-5-mode errors and no diagnostics beyond Sophia's own
  helper (remaining Swift-6-mode items are stub artifacts —
  the stub CLMonitor is not Sendable, the real one is — and
  appear identically in Sophia's file). Final confirmation is
  this package's GitHub build.

## Web change (master96, preview #139; production untouched)
drainNativeGeoEvents() now defers while document.visibilityState
is "hidden": on a fence/SLC background relaunch the durable-queue
drain + region-state check + CLMonitor reconcile no longer run
(and judge) in the background time budget; they run when the app
comes to the foreground (one-shot visibilitychange listener, plus
the existing visible-path listener). Native records persist
regardless, so nothing is lost by deferring. This is Sophia's
geoDrainHidden()/deferGeoDrainUntilVisible() adapted to Hosei's
drain entry point.

## Everything else is final29, unchanged
- Web base: master95 (final27/28/29 web) + the deferral above.
- capacitor.config.ts byte-identical (CapacitorHttp
  enabled: false — login gate). MARKETING_VERSION 1.0.1.
- The runtime crash cause is still the leading candidate, not
  proven: no .ips log has been obtained yet (device-side only,
  requested from Yasuhiro), and the crash timing is unanswered.
  Swift compile is confirmed by this package's GitHub build.

## Real-device checks after build
Google + Apple login first (completion gate). Then: launch
repeatedly (incl. after force-quit and on campus entry) and check
the launch-time crash is gone; background relaunch (enter campus
with the app terminated) then open the app and check the stored
events are judged after foregrounding; admin dashboard tap ->
user detail timetable; task color / usage displays as before.
