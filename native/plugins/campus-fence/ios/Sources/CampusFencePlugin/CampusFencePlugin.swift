import Capacitor
import CoreLocation
import Foundation
import UIKit
import WebKit

/// CampusFence — geofence wake-up for the Mikata auto-attendance feature.
///
/// Design (2026-12-08, replaces the continuous background watcher on iOS):
/// - The JS side registers a few generous CLCircularRegions ("fences")
///   covering the campus. Region monitoring is done by iOS itself, so no
///   location updates run while the app is in the background and the iOS
///   location arrow does NOT stay lit.
/// - When the device enters a fence, iOS wakes (or relaunches, if the app
///   was terminated) the app; this plugin then takes ONE one-shot fix via
///   `requestLocation()` and hands it to JS as a `fenceEnter` event. The JS
///   side runs the exact same precise judgement (`geoOnCampusAt`) and
///   attendance gate as the foreground path, so the generous fence radius
///   never decides attendance by itself.
/// - Coordinates are used for that single judgement only. They are never
///   stored on disk (only buffered in memory, capped, until the JS side
///   collects them) and never sent anywhere.
/// - `startUpdatingLocation` is never called anywhere in this plugin.
///
/// Terminated-app relaunch: region definitions + the enabled flag are kept
/// in UserDefaults. On `load()` (which also runs when iOS relaunches the
/// app for a region event) monitoring is restored and `requestState` is
/// asked for each region; an `.inside` answer is treated as an entry, the
/// resulting fix is buffered, and the JS side drains it via
/// `getPendingFixes()` right after its boot-time `registerFences` call.
///
/// master88 (final22) — maximising the chance of a wake, honestly:
/// - Significant Location Change (SLC) monitoring runs alongside the
///   fences while attendance is enabled. SLC is a second, independent
///   relaunch source (cell-tower scale movement), so an app that iOS
///   declines to relaunch for a region event may still be relaunched
///   for a big move, and vice versa. An SLC delivery is persisted as a
///   timestamp-only `slc` event (its coordinates are coarse — hundreds
///   of metres to kilometres — and are NEVER stored or used as
///   attendance evidence), the fences are re-registered, and one
///   precise one-shot fix is attempted through the usual machinery.
/// - `requestState` answers are persisted as `stateInside` events
///   (master85/87 persisted them as plain `enter`, which JS ignored).
///   On the JS side a `stateInside` only OPENS a presence interval:
///   it proves "inside the generous fence right now", not "present
///   during the class period", so the interval records attendance
///   only once a precise fix confirms it or an exit event closes it.
/// - What is NOT guaranteed (Apple DTS position): if the user
///   force-quits the app by swiping it away, iOS sets a flag that
///   suppresses background relaunch, and there is no documented way
///   around it. The fences + SLC above maximise the chance within
///   what iOS offers; the `stateInside` path is the fallback that
///   still works on the next manual launch.
///
/// master89 (final23) — CLMonitor retroactive reconciliation (iOS 17+):
/// - CLMonitor conditions and their records are persisted by iOS
///   across app launches, independently of this plugin's own state.
///   On every start (and on demand via `checkMonitorStates`) the
///   plugin recreates the monitor, re-registers the same campus
///   conditions, and compares `record(for:)` with what the app has
///   already handled: a satisfied record the app never saw an entry
///   for is persisted as a `monitorInside` event, so an entry that
///   happened while the app was not running can still open a
///   presence interval at the next launch.
/// - Honest limits: CLMonitor carries no entry timestamp the app can
///   recover after the fact, and per the hub's research a change
///   that was never delivered is not reflected in `lastEvent`. So
///   the recoverable case is "still inside at next launch" (the
///   interval opens at detection time and still needs a precise fix
///   or an exit to record — the same honest rules as `stateInside`).
///   An entry AND exit that both happened while the app was dead,
///   with the device already outside at the next launch, cannot be
///   reconstructed. Real-time recording after a force quit is NOT
///   promised anywhere.
/// - iOS 16 and earlier: CLMonitor does not exist; the master85/88
///   path (CLCircularRegion + durable events + SLC + requestState)
///   is the fallback and is unchanged.
@objc(CampusFencePlugin)
public class CampusFencePlugin: CAPPlugin, CAPBridgedPlugin, CLLocationManagerDelegate {
    public let identifier = "CampusFencePlugin"
    public let jsName = "CampusFence"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "registerFences", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "unregisterFences", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "getPendingFixes", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "getAuthorizationStatus", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "requestCurrentFix", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "openAppSettings", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "requestAlwaysAuthorization", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "getPendingEvents", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "checkRegionStates", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "checkMonitorStates", returnType: CAPPluginReturnPromise)
    ]

    private let defaultsRegionsKey = "campusFence.regions.v1"
    private let defaultsEnabledKey = "campusFence.enabled.v1"
    /// Durable fence-event queue (master85): enter / exit / fix events are
    /// persisted to UserDefaults the moment they happen, so the attendance
    /// judgement no longer depends on the WebView JS being alive at entry
    /// time. The JS side drains the queue with `getPendingEvents()` on
    /// every register / foreground resume and judges each event by its
    /// own timestamp. Capped at 500 events (oldest dropped; raised from 100 in master98/final37, chain audit 2026-12-16 weakness A).
    private let defaultsEventsKey = "campusFence.events.v1"
    /// Persisted "was running" flags for SLC / CLMonitor (final32,
    /// Sophia round60 / Aoyama master62 shape and key names): on a
    /// relaunch they are restored only when they were running
    /// before the process died, instead of being started
    /// unconditionally by every region-monitoring restore.
    private let defaultsSLCKey = "campusFence.slc.v1"
    private let defaultsMonitorKey = "campusFence.clmonitor.v1"
    /// final52 (2026-12-21, Komazawa master58 shape): last launched app
    /// "short (build)" string — the gate for the one-time WKWebView
    /// HTTP-cache clear on build change.
    private let defaultsLaunchedBuildKey = "mikata.launchedBuild.v1"

    private let manager = CLLocationManager()
    private var managerReady = false

    /// Significant Location Change monitoring state (master88). SLC is
    /// started/stopped together with the fences; it is a wake-up source
    /// only, never an evidence source.
    private var slcStarted = false

    /// CLMonitor state (master89, iOS 17+ only). The monitor name is
    /// fixed so the SAME persisted monitor (conditions + records) is
    /// recreated on every launch. final31: the name moved to v2 and
    /// the v1 monitor is left completely untouched (see monitorName).
    ///
    /// final26: the helper is stored as Any because its type does not
    /// exist on the iOS 15 deployment target; every access is inside
    /// an @available(iOS 17.0, *) helper method or a plain
    /// `if #available` block. ALL CLMonitor API interaction lives
    /// inside CampusMonitorHelper (end of this file) — this class
    /// never names the CLMonitor type, never awaits, and never calls
    /// an @available method from inside a closure. (final25's inline
    /// version failed CI SwiftCompile with exit code 65; this
    /// isolation is the form Sophia round56/57 proved in CI.)
    /// final30: the helper is an actor now (Sophia round59
    /// crash-audit form — its state is serialized and monitor
    /// creation is single-flight); call sites hand it plain values
    /// via Task { await ... }.
    /// final31: the monitor name is NEW (v2). The v1 monitor,
    /// created by the master89–final30 builds, is never touched
    /// again — not opened, not deleted, not re-registered
    /// (Aoyama master62 finding: a new build that opens the old
    /// monitor and cleans up its persisted conditions/records at
    /// launch is the suspected every-launch crash site).
    private static let monitorName = "campusFence.monitor.v2"
    private var monitorStarted = false

    /// final34 — CLMonitor DISABLED BY DEFAULT (source-level
    /// gate). Builds 33-35 all died the same death on device
    /// (.ips App-2026-12-15-021537 / 025658 / 033518):
    /// EXC_CRASH/SIGABRT from an NSAssertionHandler failure
    /// inside CLMonitor.init, faulting on the cooperative
    /// thread pool. Build 35 (final33) still crashed with the
    /// creation task MainActor-pinned — the pin did not change
    /// the creation context on a real device (faulting queue
    /// and App frame layout unchanged). final34 therefore
    /// stops calling the creation path at all: this constant
    /// is a compile-time `false`, and every route that could
    /// reach CLMonitor creation funnels through
    /// `monitorGateClosed` below. The CLMonitor code itself
    /// (helper, v2 name, baseline guard, MainActor creation)
    /// is kept intact and unreachable, so re-enabling is a
    /// one-line flip once a creation context is proven on a
    /// real device. Attendance judgement continues on the
    /// pre-CLMonitor path: CLCircularRegion fences (12) +
    /// SLC + the Web-side evidence-log judgement — the
    /// master85-88 design that shipped through final22 and
    /// never crashed at launch.
    private static let clMonitorEnabled = false

    /// True whenever CLMonitor must not be created or
    /// started: the final34 source-level gate is closed, or
    /// the runtime kill switch (crashfix-20261214) was set.
    private var monitorGateClosed: Bool {
        !Self.clMonitorEnabled
            || UserDefaults.standard.bool(forKey: "campusFence.monitor.disabled.v1")
    }
    private var monitorHelperHolder: Any?

    /// Fixes that arrived while no JS listener was attached yet
    /// (terminated-app relaunch). In memory only, capped at 5.
    private var pendingFixes: [PluginCallResultData] = []

    /// Explicit one-shot request from JS (`requestCurrentFix`), if any.
    /// Served by the same one-shot machinery as a fence entry; the call is
    /// resolved with the fix, or rejected (with the authorization status
    /// attached) when no fix could be produced.
    private var currentFixCall: CAPPluginCall?

    /// One-shot fix state (at most one requestLocation in flight).
    private var fixInFlight = false
    private var fixRegionId: String = ""
    private var fixTimeoutWork: DispatchWorkItem?
    private var backgroundTask: UIBackgroundTaskIdentifier = .invalid

    // MARK: - Lifecycle

    @objc public override func load() {
        clearWebHTTPCacheIfBuildChanged()
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.manager.delegate = self
            self.manager.desiredAccuracy = kCLLocationAccuracyBest
            // Deliberately NOT set: allowsBackgroundLocationUpdates — that
            // flag is only for continuous updates, which this plugin never
            // starts. Region monitoring + one-shot fixes do not need it.
            self.managerReady = true
            self.restoreMonitoringIfNeeded(requestState: true)
        }
    }

    /// final52 (2026-12-21, Komazawa master58 shape): on the first launch
    /// after the app version/build changes, remove ONLY the WKWebView HTTP
    /// caches (disk + memory) from the default website data store, so the
    /// new build can never be served the previous build's cached web
    /// files. The removal set contains exactly those two cache types and
    /// nothing else: local storage, session storage, IndexedDB, cookies
    /// and all other website data types are left untouched, so app data
    /// and the Firebase Auth session (IndexedDB-backed web persistence)
    /// survive. Gated by a UserDefaults record of the last launched
    /// "short (build)" string; launches of the same build do nothing.
    private func clearWebHTTPCacheIfBuildChanged() {
        let info = Bundle.main.infoDictionary
        let short = (info?["CFBundleShortVersionString"] as? String) ?? ""
        let build = (info?["CFBundleVersion"] as? String) ?? ""
        let current = short + " (" + build + ")"
        let defaults = UserDefaults.standard
        if defaults.string(forKey: defaultsLaunchedBuildKey) == current { return }
        defaults.set(current, forKey: defaultsLaunchedBuildKey)
        let cacheTypes: Set<String> = [WKWebsiteDataTypeDiskCache, WKWebsiteDataTypeMemoryCache]
        WKWebsiteDataStore.default().removeData(
            ofTypes: cacheTypes,
            modifiedSince: Date(timeIntervalSince1970: 0)) { }
    }

    // MARK: - Plugin methods (called from JS)

    @objc func registerFences(_ call: CAPPluginCall) {
        guard let raw = call.getArray("regions"), !raw.isEmpty else {
            return call.reject("registerFences: 'regions' must be a non-empty array")
        }
        var regions: [PluginCallResultData] = []
        for item in raw {
            guard let dict = item as? [String: Any],
                  let lat = Self.doubleValue(dict["latitude"] ?? dict["lat"]),
                  let lon = Self.doubleValue(dict["longitude"] ?? dict["lon"]),
                  let radius = Self.doubleValue(dict["radiusM"] ?? dict["radius"]) else {
                return call.reject("registerFences: each region needs numeric latitude/longitude/radiusM")
            }
            let id = (dict["id"] as? String) ?? "campus"
            regions.append(["id": id, "latitude": lat, "longitude": lon, "radius": radius])
        }
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return call.resolve() }
            self.ensureManager()
            // Persist so a terminated app can restore monitoring on relaunch.
            UserDefaults.standard.set(regions, forKey: self.defaultsRegionsKey)
            UserDefaults.standard.set(true, forKey: self.defaultsEnabledKey)

            let status = self.manager.authorizationStatus
            if status == .notDetermined {
                // First ask. iOS shows the permission prompt; monitoring is
                // started from locationManagerDidChangeAuthorization once
                // the user decides.
                self.manager.requestAlwaysAuthorization()
            }
            let monitoring = self.startMonitoring(regions: regions)
            self.startSlcIfNeeded()
            self.startMonitorIfNeeded()
            // If we are already inside a fence, that counts as an entry.
            for region in self.monitoredRegions(ours: regions) {
                self.manager.requestState(for: region)
            }
            call.resolve([
                "status": Self.authString(status),
                "monitoring": monitoring
            ])
        }
    }

    @objc func unregisterFences(_ call: CAPPluginCall) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return call.resolve() }
            self.ensureManager()
            let ids = Set(self.persistedRegions().map { $0["id"] as? String ?? "" })
            UserDefaults.standard.set(false, forKey: self.defaultsEnabledKey)
            UserDefaults.standard.removeObject(forKey: self.defaultsRegionsKey)
            for region in self.manager.monitoredRegions where ids.contains(region.identifier) {
                self.manager.stopMonitoring(for: region)
            }
            self.stopMonitor(regionIds: Array(ids))
            self.stopSlc()
            // master121 (final57): do NOT discard pendingFixes here. They are
            // unprocessed evidence for the attendance judgement; turning the
            // feature off must not destroy evidence. They stay queued until
            // the JS side drains them via getPendingFixes. The durable event
            // queue (defaultsEventsKey) is likewise left untouched.
            call.resolve(["status": Self.authString(self.manager.authorizationStatus)])
        }
    }

    @objc func getPendingEvents(_ call: CAPPluginCall) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return call.resolve(["events": []]) }
            let events = self.persistedEvents()
            UserDefaults.standard.removeObject(forKey: self.defaultsEventsKey)
            call.resolve(["events": events])
        }
    }

    /// Explicit region-state check from JS (manual launch / foreground
    /// resume, master88). Requests the current state of every persisted
    /// fence; answers arrive asynchronously in `didDetermineState`,
    /// where an `.inside` answer is persisted as a `stateInside` event
    /// and followed by the usual one-shot fix. Resolves immediately
    /// with the authorization status — the states themselves are
    /// delivered as persisted events, not as this call's result, so a
    /// slow or backgrounded answer is never lost.
    @objc func checkRegionStates(_ call: CAPPluginCall) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return call.resolve(["status": "unknown"]) }
            self.ensureManager()
            self.restoreMonitoringIfNeeded(requestState: true)
            call.resolve(["status": Self.authString(self.manager.authorizationStatus)])
        }
    }

    /// Explicit CLMonitor reconciliation from JS (manual launch /
    /// foreground resume, master89; iOS 17+). Recreates the persisted
    /// monitor and compares `record(for:)` for every fence: a
    /// satisfied record is persisted as a `monitorInside` event, so
    /// an entry missed while the app was not running can still open
    /// a presence interval (which then needs the usual precise-fix /
    /// exit confirmation before anything is recorded). Resolves
    /// immediately; results arrive via the durable event queue. On
    /// iOS < 17 this is a no-op resolving monitor=false — the
    /// CLCircularRegion path remains the fallback.
    @objc func checkMonitorStates(_ call: CAPPluginCall) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return call.resolve(["status": "unknown", "monitor": false]) }
            self.ensureManager()
            var available = false
            // final34: while the CLMonitor gate is closed this
            // resolves monitor=false — the same contract as
            // iOS < 17 and the pre-final23 builds — and the
            // helper is not even instantiated.
            if #available(iOS 17.0, *),
               !self.monitorGateClosed {
                available = true
                self.startMonitorIfNeeded()
                let helper = self.monitorHelper()
                let conditions = self.monitorConditions()
                // final32: reconcileIfStarted — a state query
                // never creates a monitor (Aoyama master62 rule).
                Task { await helper.reconcileIfStarted(conditions: conditions) }
            }
            call.resolve(["status": Self.authString(self.manager.authorizationStatus), "monitor": available])
        }
    }

    @objc func getPendingFixes(_ call: CAPPluginCall) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return call.resolve(["fixes": []]) }
            let fixes = self.pendingFixes
            self.pendingFixes.removeAll()
            call.resolve(["fixes": fixes])
        }
    }

    @objc func getAuthorizationStatus(_ call: CAPPluginCall) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return call.resolve(["status": "unknown"]) }
            self.ensureManager()
            call.resolve(["status": Self.authString(self.manager.authorizationStatus)])
        }
    }

    /// Explicit one-shot position request from JS (the campus map was
    /// opened, or the auto-attendance setting was just turned ON — in
    /// both cases the user is in the foreground and away from any fence
    /// entry, so no fence fix would ever arrive). This reuses the exact
    /// same one-shot machinery as a fence entry — `requestLocation()`,
    /// the 12 s timeout and the fresh-cache fallback in `handleEntry` —
    /// and resolves with the same fix dictionary a `fenceEnter` event
    /// carries. Unlike fence fixes, failures ARE reported back: the
    /// rejection carries the current authorization status so the JS side
    /// can show "no permission" instead of "no fix yet" when access is
    /// denied/restricted.
    @objc func requestCurrentFix(_ call: CAPPluginCall) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return call.reject("plugin unavailable") }
            self.ensureManager()
            let status = self.manager.authorizationStatus
            if status == .denied || status == .restricted {
                return call.reject("location permission not granted", "PERMISSION_DENIED", nil,
                                   ["status": Self.authString(status)])
            }
            if self.currentFixCall != nil {
                return call.reject("requestCurrentFix: a current fix request is already in flight")
            }
            self.currentFixCall = call
            self.handleEntry(regionId: "current")
        }
    }

    /// Open this app's page in the iOS Settings app (master84: the
    /// "設定を開く" buttons on the map tab and in My Page geo settings,
    /// so a user who denied location — or granted When-In-Use only —
    /// can change it). UIApplication.openSettingsURLString needs no
    /// LSApplicationQueriesSchemes entry.
    @objc func openAppSettings(_ call: CAPPluginCall) {
        DispatchQueue.main.async {
            guard let url = URL(string: UIApplication.openSettingsURLString) else {
                return call.reject("openAppSettings: settings URL unavailable")
            }
            UIApplication.shared.open(url, options: [:]) { opened in
                if opened { call.resolve() }
                else { call.reject("openAppSettings: could not open Settings") }
            }
        }
    }

    /// Ask to upgrade When-In-Use to Always (master84). iOS shows the
    /// upgrade prompt only once, so the JS side calls this ONLY after
    /// the user agreed on the in-app explanation card on the map tab.
    /// No-op (resolving the current status) when already Always, or
    /// denied/restricted — those users are guided to Settings instead.
    /// The result arrives via locationManagerDidChangeAuthorization
    /// ("fenceAuth" event), same as the first ask in registerFences.
    @objc func requestAlwaysAuthorization(_ call: CAPPluginCall) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return call.resolve(["status": "unknown"]) }
            self.ensureManager()
            let status = self.manager.authorizationStatus
            if status == .authorizedWhenInUse || status == .notDetermined {
                self.manager.requestAlwaysAuthorization()
            }
            call.resolve(["status": Self.authString(status)])
        }
    }

    // MARK: - Region monitoring setup

    private func ensureManager() {
        if !managerReady {
            manager.delegate = self
            manager.desiredAccuracy = kCLLocationAccuracyBest
            managerReady = true
        }
    }

    private func persistedRegions() -> [PluginCallResultData] {
        return UserDefaults.standard.array(forKey: defaultsRegionsKey) as? [PluginCallResultData] ?? []
    }

    private func restoreMonitoringIfNeeded(requestState: Bool) {
        guard UserDefaults.standard.bool(forKey: defaultsEnabledKey) else { return }
        let regions = persistedRegions()
        guard !regions.isEmpty else { return }
        _ = startMonitoring(regions: regions)
        // final32: SLC / CLMonitor restore only when they were
        // running before this process died (persisted flags,
        // Sophia round60 / Aoyama master62 shape). startMonitoring
        // itself no longer starts them unconditionally.
        if UserDefaults.standard.bool(forKey: defaultsSLCKey) {
            startSlcIfNeeded()
        }
        if UserDefaults.standard.bool(forKey: defaultsMonitorKey) {
            startMonitorIfNeeded()
        }
        if requestState {
            for region in monitoredRegions(ours: regions) {
                manager.requestState(for: region)
            }
        }
    }

    /// Starts monitoring the given regions. Returns how many of them are
    /// now monitored. Does nothing when authorization is denied/restricted
    /// (region monitoring cannot work then; JS is told via the status).
    @discardableResult
    private func startMonitoring(regions: [PluginCallResultData]) -> Int {
        let status = manager.authorizationStatus
        guard status == .authorizedAlways || status == .authorizedWhenInUse else { return 0 }
        guard CLLocationManager.isMonitoringAvailable(for: CLCircularRegion.self) else { return 0 }
        var count = 0
        for region in monitoredRegions(ours: regions) {
            manager.startMonitoring(for: region)
            count += 1
        }
        return count
    }

    /// Starts Significant Location Change monitoring while attendance
    /// is enabled and location is authorized (master88). SLC needs no
    /// extra permission or background mode beyond what region
    /// monitoring already uses. It is deliberately NOT started when
    /// attendance is disabled (the persisted enabled flag is the
    /// user's setting and the single source of truth).
    private func startSlcIfNeeded() {
        guard UserDefaults.standard.bool(forKey: defaultsEnabledKey) else { return }
        // final32: Always only (Sophia round60 / Aoyama master62
        // shape). Under WhenInUse SLC can never relaunch a
        // terminated app, so the proven shapes do not start it;
        // final31 also started it under WhenInUse.
        guard manager.authorizationStatus == .authorizedAlways else { return }
        guard CLLocationManager.significantLocationChangeMonitoringAvailable() else { return }
        if !slcStarted {
            manager.startMonitoringSignificantLocationChanges()
            slcStarted = true
        }
        UserDefaults.standard.set(true, forKey: defaultsSLCKey)
    }

    private func stopSlc() {
        if slcStarted {
            manager.stopMonitoringSignificantLocationChanges()
            slcStarted = false
        }
        UserDefaults.standard.set(false, forKey: defaultsSLCKey)
    }

    // MARK: - CLMonitor (iOS 17+, master89)

    /// Starts the CLMonitor lifecycle once per app run (iOS 17+,
    /// attendance enabled, location authorized). The helper's
    /// long-lived Task creates the persisted monitor, registers the
    /// campus conditions, reconciles records the app may have
    /// missed, and then consumes the monitor's event stream for the
    /// rest of the run. On iOS < 17 this does nothing.
    private func startMonitorIfNeeded() {
        // final34: gated OFF by default (monitorGateClosed =
        // the compile-time gate, OR the crashfix-20261214 kill
        // switch campusFence.monitor.disabled.v1). This method
        // is the ONLY caller of the helper's start(), which is
        // the only path that creates a CLMonitor — so while
        // the gate is closed, no CLMonitor is ever created in
        // this build. The CLCircularRegion + SLC path keeps
        // working.
        if monitorGateClosed { return }
        guard UserDefaults.standard.bool(forKey: defaultsEnabledKey) else { return }
        // final32: Always only (Sophia round60 / Aoyama master62
        // shape — background relaunch and record keeping need
        // Always; under WhenInUse the fences + requestState cover
        // the launch path). final31 also started the monitor
        // under WhenInUse.
        guard manager.authorizationStatus == .authorizedAlways else { return }
        guard !monitorStarted else { return }
        if #available(iOS 17.0, *) {
            monitorStarted = true
            UserDefaults.standard.set(true, forKey: defaultsMonitorKey)
            let helper = monitorHelper()
            let conditions = monitorConditions()
            Task { await helper.start(conditions: conditions) }
        }
    }

    /// Stops the CLMonitor lifecycle (unregisterFences). final31:
    /// the helper's conditions are deliberately NOT removed — no
    /// condition-removal calls exist anymore (Aoyama master62
    /// form); stopping only cancels event consumption and drops
    /// references. The persisted monitor stays registered with
    /// iOS, dormant, and a later registerFences re-subscribes.
    private func stopMonitor(regionIds: [String]) {
        UserDefaults.standard.set(false, forKey: defaultsMonitorKey)
        guard monitorStarted else { return }
        monitorStarted = false
        if #available(iOS 17.0, *) {
            if let helper = monitorHelperHolder as? CampusMonitorHelper {
                Task { await helper.stop() }
            }
        }
        monitorHelperHolder = nil
    }

    /// The persisted fences as plain values for the CLMonitor
    /// helper, using the same centre/radius clamping as the
    /// CLCircularRegion path (monitoredRegions).
    private func monitorConditions() -> [(id: String, latitude: Double, longitude: Double, radius: Double)] {
        return monitoredRegions(ours: persistedRegions()).map {
            (id: $0.identifier, latitude: $0.center.latitude, longitude: $0.center.longitude, radius: $0.radius)
        }
    }

    /// The single CLMonitor helper for this process, created on
    /// first use. Its callbacks arrive on the main queue and only
    /// ever hand plain values back: a satisfied event (stream or
    /// reconciled record) persists a `monitorInside` event — which
    /// on the JS side only OPENS a presence interval, exactly like
    /// `stateInside`, and can never record attendance by itself —
    /// and a stream-satisfied event additionally runs the usual
    /// one-shot fix machinery via `handleEntry`. An unsatisfied
    /// event persists `monitorOutside` (a settle trigger only; it
    /// does not close an interval, because the detection time is
    /// not the exit time).
    @available(iOS 17.0, *)
    private func monitorHelper() -> CampusMonitorHelper {
        if let existing = monitorHelperHolder as? CampusMonitorHelper {
            return existing
        }
        // final30: handlers are injected at init (the helper is an
        // actor now; there are no mutable handler properties to
        // race on). They are only ever invoked from the main queue.
        let helper = CampusMonitorHelper(
            name: Self.monitorName,
            onEvent: { [weak self] regionId, kind in
                guard let self = self else { return }
                if kind == "inside" {
                    self.persistEvent([
                        "type": "monitorInside",
                        "regionId": regionId,
                        "ts": NSNumber(value: Int(Date().timeIntervalSince1970 * 1000))
                    ])
                    self.handleEntry(regionId: regionId)
                } else if kind == "outside" {
                    self.persistEvent([
                        "type": "monitorOutside",
                        "regionId": regionId,
                        "ts": NSNumber(value: Int(Date().timeIntervalSince1970 * 1000))
                    ])
                }
            },
            onReconciledInside: { [weak self] regionId in
                guard let self = self else { return }
                self.persistEvent([
                    "type": "monitorInside",
                    "regionId": regionId,
                    "ts": NSNumber(value: Int(Date().timeIntervalSince1970 * 1000))
                ])
            })
        monitorHelperHolder = helper
        return helper
    }

    private func monitoredRegions(ours regions: [PluginCallResultData]) -> [CLCircularRegion] {
        var result: [CLCircularRegion] = []
        for dict in regions {
            guard let lat = Self.doubleValue(dict["latitude"] ?? dict["lat"]),
                  let lon = Self.doubleValue(dict["longitude"] ?? dict["lon"]),
                  let radius = Self.doubleValue(dict["radius"] ?? dict["radiusM"]) else { continue }
            var r = radius
            let maxDistance = manager.maximumRegionMonitoringDistance
            if maxDistance > 0 {
                r = min(r, maxDistance)
            }
            r = max(r, 100) // iOS regions below ~100 m are unreliable
            let region = CLCircularRegion(
                center: CLLocationCoordinate2D(latitude: lat, longitude: lon),
                radius: r,
                identifier: (dict["id"] as? String) ?? "campus")
            region.notifyOnEntry = true
            // master85: exits are monitored too — the exit timestamp closes
            // the on-campus presence interval the JS side judges against
            // class periods (an entry-only design cannot prove the student
            // was still on campus once the class started).
            region.notifyOnExit = true
            result.append(region)
        }
        return result
    }

    // MARK: - One-shot fix

    private func handleEntry(regionId: String) {
        beginBackgroundTask()
        if fixInFlight {
            // A fix is already on its way; it serves this entry too.
            fixRegionId = regionId
            return
        }
        fixInFlight = true
        fixRegionId = regionId
        manager.requestLocation()
        let timeout = DispatchWorkItem { [weak self] in
            guard let self = self, self.fixInFlight else { return }
            // Fall back to the system's cached location if it is fresh and
            // precise enough; otherwise give up silently (unknown = no
            // record, same policy as the web path).
            if let cached = self.manager.location,
               cached.horizontalAccuracy >= 0, cached.horizontalAccuracy <= 250,
               Date().timeIntervalSince(cached.timestamp) <= 120 {
                self.finishFix(cached)
            } else {
                self.finishWithoutFix()
            }
        }
        fixTimeoutWork = timeout
        DispatchQueue.main.asyncAfter(deadline: .now() + 12, execute: timeout)
    }

    private func finishFix(_ location: CLLocation) {
        fixInFlight = false
        fixTimeoutWork?.cancel()
        fixTimeoutWork = nil
        let fix: PluginCallResultData = [
            "regionId": fixRegionId,
            "latitude": location.coordinate.latitude,
            "longitude": location.coordinate.longitude,
            "accuracy": location.horizontalAccuracy,
            "time": NSNumber(value: Int(location.timestamp.timeIntervalSince1970 * 1000))
        ]
        persistEvent([
            "type": "fix",
            "regionId": fixRegionId,
            "latitude": location.coordinate.latitude,
            "longitude": location.coordinate.longitude,
            "accuracy": location.horizontalAccuracy,
            "time": NSNumber(value: Int(location.timestamp.timeIntervalSince1970 * 1000)),
            "ts": NSNumber(value: Int(location.timestamp.timeIntervalSince1970 * 1000))
        ])
        if let call = currentFixCall {
            // An explicit JS request is waiting: it gets the fix directly
            // (the JS side runs it through the same handleFenceFix path).
            currentFixCall = nil
            call.resolve(fix)
        } else if hasListeners("fenceEnter") {
            notifyListeners("fenceEnter", data: fix)
        } else {
            pendingFixes.append(fix)
            if pendingFixes.count > 5 {
                pendingFixes.removeFirst(pendingFixes.count - 5)
            }
        }
        endBackgroundTask()
    }

    private func finishWithoutFix() {
        fixInFlight = false
        fixTimeoutWork?.cancel()
        fixTimeoutWork = nil
        if let call = currentFixCall {
            // Report the failure (with the authorization status attached)
            // so JS can tell "no permission" apart from "no fix yet".
            // Fence entries stay silent, as before.
            currentFixCall = nil
            call.reject("location unavailable", "UNAVAILABLE", nil,
                        ["status": Self.authString(manager.authorizationStatus)])
        }
        endBackgroundTask()
    }

    private func beginBackgroundTask() {
        if backgroundTask != .invalid { return }
        backgroundTask = UIApplication.shared.beginBackgroundTask(withName: "CampusFenceFix") { [weak self] in
            self?.endBackgroundTask()
        }
    }

    private func endBackgroundTask() {
        if backgroundTask != .invalid {
            UIApplication.shared.endBackgroundTask(backgroundTask)
            backgroundTask = .invalid
        }
    }

    // MARK: - CLLocationManagerDelegate

    public func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {
        persistEvent([
            "type": "enter",
            "regionId": region.identifier,
            "ts": NSNumber(value: Int(Date().timeIntervalSince1970 * 1000))
        ])
        handleEntry(regionId: region.identifier)
    }

    public func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) {
        persistEvent([
            "type": "exit",
            "regionId": region.identifier,
            "ts": NSNumber(value: Int(Date().timeIntervalSince1970 * 1000))
        ])
    }

    public func locationManager(_ manager: CLLocationManager, didDetermineState state: CLRegionState, for region: CLRegion) {
        if state == .inside {
            // master88: persisted as `stateInside`, not `enter` — a
            // state answer is not a boundary crossing. The JS side
            // opens a presence interval from it but only records
            // attendance once a precise fix confirms the stay or an
            // exit closes the interval. The one-shot fix below is the
            // precise evidence path, exactly as for a real entry.
            persistEvent([
                "type": "stateInside",
                "regionId": region.identifier,
                "ts": NSNumber(value: Int(Date().timeIntervalSince1970 * 1000))
            ])
            handleEntry(regionId: region.identifier)
        }
    }

    public func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if fixInFlight {
            guard let location = locations.last else { return }
            if location.horizontalAccuracy < 0 { return } // invalid fix; keep waiting for the timeout fallback
            finishFix(location)
            return
        }
        // No one-shot fix in flight: this delivery is a Significant
        // Location Change wake (master88) — either a live delivery or
        // the delivery that relaunched a terminated app. final32:
        // only while SLC monitoring is actually running (Sophia /
        // Aoyama gate on their slcActive flag); a stray delivery
        // with SLC off is ignored instead of re-running the
        // restore + one-shot machinery. The SLC
        // location is coarse, so its coordinates are discarded here:
        // persist only a timestamp-only `slc` event (the JS side uses
        // it as a drain/recheck trigger), make sure the fences are
        // still registered, and try ONE precise one-shot fix through
        // the usual machinery. Only that fix — after the normal
        // accuracy gate on the JS side — can become attendance
        // evidence.
        guard slcStarted, let location = locations.last else { return }
        persistEvent([
            "type": "slc",
            "ts": NSNumber(value: Int(location.timestamp.timeIntervalSince1970 * 1000))
        ])
        restoreMonitoringIfNeeded(requestState: false)
        handleEntry(regionId: "slc")
    }

    public func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        if let clError = error as? CLError {
            switch clError.code {
            case .locationUnknown:
                return // transient; the one-shot request may still deliver
            case .denied:
                notifyListeners("fenceAuth", data: ["status": Self.authString(manager.authorizationStatus)])
                finishWithoutFix()
                return
            default:
                return
            }
        }
    }

    public func locationManager(_ manager: CLLocationManager, monitoringDidFailFor region: CLRegion?, withError error: Error) {
        // A failed region simply never fires. Nothing to record or show;
        // the precise judgement is unaffected.
    }

    public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        notifyListeners("fenceAuth", data: ["status": Self.authString(status)])
        if status == .authorizedAlways || status == .authorizedWhenInUse {
            // Permission arrived (or was upgraded) after registration:
            // start monitoring the persisted fences now. No requestState
            // here — the JS foreground flow does its own immediate check.
            restoreMonitoringIfNeeded(requestState: false)
            // An upgrade to Always also unlocks SLC wake-ups and
            // CLMonitor (final32, Sophia round60 / Aoyama master62
            // shape).
            if status == .authorizedAlways {
                startSlcIfNeeded()
                startMonitorIfNeeded()
            }
        }
    }

    // MARK: - Durable event queue

    private func persistedEvents() -> [PluginCallResultData] {
        return UserDefaults.standard.array(forKey: defaultsEventsKey) as? [PluginCallResultData] ?? []
    }

    private func persistEvent(_ event: PluginCallResultData) {
        var events = persistedEvents()
        events.append(event)
        // master98/final37: cap raised 100 -> 500 (chain audit
        // 2026-12-16 weakness A). Hosei emits many events per day
        // (slc + fix, stateInside per fence on every launch, enter +
        // fix, exit); at cap 100 a busy few days could push out
        // not-yet-judged events before the Web side drained them.
        if events.count > 500 {
            events.removeFirst(events.count - 500)
        }
        UserDefaults.standard.set(events, forKey: defaultsEventsKey)
    }

    // MARK: - Helpers

    private static func authString(_ status: CLAuthorizationStatus) -> String {
        switch status {
        case .authorizedAlways: return "always"
        case .authorizedWhenInUse: return "whenInUse"
        case .denied: return "denied"
        case .restricted: return "restricted"
        case .notDetermined: return "notDetermined"
        @unknown default: return "unknown"
        }
    }

    private static func doubleValue(_ value: Any?) -> Double? {
        if let number = value as? NSNumber { return number.doubleValue }
        if let double = value as? Double { return double }
        if let int = value as? Int { return Double(int) }
        return nil
    }
}

// MARK: - CLMonitor helper (iOS 17+, final31: fresh monitor / no removal / baseline)

/// Owns every CLMonitor interaction for CampusFencePlugin.
///
/// final31 — crash response aligned with Aoyama master62 and
/// Sophia round60:
/// - FRESH MONITOR NAME: the plugin now uses
///   `campusFence.monitor.v2`. The previous builds' monitor
///   (`campusFence.monitor.v1`) accumulated persisted records
///   under older code shapes; the Aoyama finding was that a new
///   build which opens that old monitor and cleans up (removes)
///   its conditions crashes at the same place on every launch.
///   final31 therefore NEVER instantiates a CLMonitor under the
///   old name: it is not opened, not deleted, not
///   re-registered. iOS keeps it dormant.
/// - NO CONDITION REMOVAL ANYWHERE: there is no
///   `monitor.remove` call in this file. stop() only cancels
///   the events task and drops references (Aoyama master62
///   form). The CLCircularRegion path is unchanged.
/// - SINGLE CREATION: the helper is an actor; monitor creation
///   is single-flight via a stored Task (final30 form kept).
/// - EVENTS LOOP IN AN ISOLATED METHOD (Sophia round60 form):
///   the loop runs in `consumeEvents(...)`, an actor-isolated
///   method, with an `eventsGeneration` counter so a stale
///   consumer winding down cannot clear a fresh consumer's
///   eventsTask. (final30 ran the loop inside the Task closure
///   in Sophia round59's shape; round59 failed Sophia's CI and
///   round60 moved the loop out — final31 follows round60.)
/// - BASELINE-FIRST-READ (Aoyama master62 form): the first
///   record ever read from the fresh monitor for a condition
///   only establishes a baseline (stored in UserDefaults) and
///   is NEVER reported: it is the monitor's initial state
///   evaluation produced by the name switch itself, not an
///   entry or exit the user made. The same record read again
///   stays suppressed; only a record that CHANGES afterwards
///   is a real transition and is reported.
///
/// Handlers are injected at init — there are no mutable handler
/// properties to race on — and are only ever invoked on the main
/// queue. `monitor.add` is awaited without `try`, the events
/// stream is consumed with `for try await` inside do/catch
/// (CLMonitor.Events is a throwing sequence), `record(for:)` is
/// Optional while `record.lastEvent` is not. The emergency kill
/// switch (campusFence.monitor.disabled.v1, plugin class above)
/// is kept.
///
/// final33 — MAIN-ACTOR CREATION (.ips-proven): the three device
/// crash logs App-2026-12-15-021537 / 021546 / 021551 (build 33,
/// 2026-12-15 02:15 JST) are all the same EXC_CRASH/SIGABRT: an
/// NSAssertionHandler failure inside CLMonitor.init, on a thread
/// whose queue is com.apple.root.user-initiated-qos.cooperative
/// — the monitor was created from a Swift Concurrency
/// cooperative-pool task, the final32 creation shape. Sophia
/// round60 and Aoyama master62 root their creation chains in
/// main-queue plugin calls; final33 pins Hosei's creation to
/// the MainActor explicitly, so CLMonitor.init runs on the main
/// thread (see ensureMonitor).
///
/// final34 — GATED OFF BY DEFAULT: build 35 (final33) crashed
/// on device with the identical signature (.ips
/// App-2026-12-15-033518: CLMonitor.init assertion, faulting
/// queue still com.apple.root.user-initiated-qos.cooperative),
/// so the MainActor pin did not take effect on device. The
/// plugin class now gates this whole path off
/// (`clMonitorEnabled = false` / `monitorGateClosed`):
/// startMonitorIfNeeded() — the only caller of this helper's
/// start() — returns before the helper is used, and
/// checkMonitorStates reports monitor=false. This helper is
/// unreachable in final34 and is kept only so the path can
/// be re-enabled deliberately once a creation context is
/// proven on a real device.
@available(iOS 17.0, *)
actor CampusMonitorHelper {
    /// Called on the main queue for each monitor event: kind is
    /// "inside" (condition satisfied) or "outside" (unsatisfied).
    private let onEvent: (String, String) -> Void
    /// Called on the main queue for each condition whose persisted
    /// record's last event is satisfied at reconciliation time.
    private let onReconciledInside: (String) -> Void

    private let name: String
    private var monitor: CLMonitor?
    /// Single-flight monitor creation: concurrent ensureMonitor
    /// callers all await the SAME task instead of each creating a
    /// monitor. Assigned synchronously (no suspension between the
    /// nil-check and the assignment), which the actor serializes.
    private var monitorTask: Task<CLMonitor, Never>?
    private var eventsTask: Task<Void, Never>?
    /// Incremented on every start()/stop() so a stale events
    /// consumer winding down can tell it no longer owns
    /// `eventsTask` (Sophia round60).
    private var eventsGeneration = 0
    /// CLServiceSession (iOS 18+), boxed as Any so this iOS 17 actor
    /// needs no iOS 18-annotated stored property. (final29: aligned
    /// with Sophia round58 — background event delivery on iOS 18+
    /// expects the app to hold a service session for Always access.)
    private var sessionHolder: Any?

    /// UserDefaults key for the per-condition reconcile baselines
    /// of the final31 (v2) monitor: condition id -> "state|dateMs"
    /// of the first record ever read from it (Aoyama master62's
    /// baseline guard, adapted to Hosei's multi-fence design).
    private static let baselineDefaultsKey = "campusFence.clmonitorBaseline.v2"

    init(name: String,
         onEvent: @escaping (String, String) -> Void,
         onReconciledInside: @escaping (String) -> Void) {
        self.name = name
        self.onEvent = onEvent
        self.onReconciledInside = onReconciledInside
    }

    /// Creates the monitor (once), registers the conditions,
    /// reconciles records the app may have missed, and starts
    /// consuming the events stream. Safe to call repeatedly; only
    /// the first call starts the stream.
    func start(conditions: [(id: String, latitude: Double, longitude: Double, radius: Double)]) {
        if eventsTask != nil { return }
        eventsGeneration += 1
        let generation = eventsGeneration
        // final32: Sophia round60's capture form — [weak self]
        // into the isolated consumeEvents method (final31 used a
        // strong capture; the loop itself has lived in the
        // isolated method since final31, so this is now exactly
        // the proven shape).
        eventsTask = Task { [weak self] in
            await self?.consumeEvents(conditions: conditions, generation: generation)
        }
    }

    /// Consumes the monitor's events stream. This is an
    /// actor-isolated method (Sophia round60 form): the round59 /
    /// final30 form ran the loop inside the Task closure itself,
    /// a nonisolated context in which mutating `eventsTask` at
    /// the end of the loop is an actor-isolation error. Running
    /// the loop here makes every state access local to the actor.
    private func consumeEvents(conditions: [(id: String, latitude: Double, longitude: Double, radius: Double)], generation: Int) async {
        let monitor = await ensureMonitor()
        await addConditions(monitor: monitor, conditions: conditions)
        await reconcileRecords(monitor: monitor, conditions: conditions)
        // CLMonitor.Events is a THROWING async sequence: iterating
        // it requires `try`, and the thrown error must be handled.
        // Whether the stream ends by error or by finishing, clear
        // eventsTask afterwards so a later start() can subscribe
        // again instead of leaving a dead task registered as
        // "running" — but only if this consumer is still the
        // current generation (a stop()/start() cycle must not
        // have its fresh task's handle cleared by the old consumer
        // winding down). Records remain persisted in iOS; the
        // next launch reconciles again.
        do {
            for try await event in await monitor.events {
                let kind: String
                switch event.state {
                case .satisfied: kind = "inside"
                case .unsatisfied: kind = "outside"
                default: continue
                }
                let handler = onEvent
                let regionId = event.identifier
                DispatchQueue.main.async {
                    handler(regionId, kind)
                }
            }
        } catch {
            // Stream is dead; fall through to the clear below.
        }
        if eventsGeneration == generation {
            eventsTask = nil
        }
    }

    /// One-shot reconciliation (checkMonitorStates): re-registers
    /// the conditions and reports every condition whose persisted
    /// record's last event is satisfied (subject to the baseline
    /// guard in reconcileRecords).
    ///
    /// final32: this NEVER creates a monitor (Aoyama master62's
    /// rule for fetchLastState, applied to Hosei's reconcile):
    /// final31's reconcile() called ensureMonitor(), so a JS
    /// state query could create a CLMonitor on demand, outside
    /// the start() lifecycle. reconcileIfStarted reconciles only
    /// against a monitor start() already created, or one whose
    /// creation is already in flight; when neither exists it
    /// returns without doing anything.
    func reconcileIfStarted(conditions: [(id: String, latitude: Double, longitude: Double, radius: Double)]) async {
        guard let monitor = await existingMonitor() else { return }
        await addConditions(monitor: monitor, conditions: conditions)
        await reconcileRecords(monitor: monitor, conditions: conditions)
    }

    /// The process's existing monitor, or the one whose creation
    /// is already in flight; nil when neither exists. Never
    /// creates (Aoyama master62 fetchLastState semantics).
    private func existingMonitor() async -> CLMonitor? {
        if let existing = monitor { return existing }
        if let task = monitorTask {
            let created = await task.value
            if monitor == nil { monitor = created }
            return created
        }
        return nil
    }

    /// Stops consuming events. Deliberately removes NOTHING: no
    /// condition-removal calls exist anywhere in final31
    /// (Aoyama master62 form). The monitor and its conditions
    /// stay registered with iOS; a stopped helper just drops its
    /// references, and a later start() re-creates the monitor
    /// object and re-subscribes.
    func stop() {
        eventsGeneration += 1
        eventsTask?.cancel()
        eventsTask = nil
        monitor = nil
        monitorTask = nil
        sessionHolder = nil
    }

    /// Returns this process's single monitor, creating it if needed.
    /// Single-flight: the nil-checks and the monitorTask assignment
    /// happen in one synchronous segment, which actor isolation
    /// serializes — concurrent callers await the same creation task.
    private func ensureMonitor() async -> CLMonitor {
        if let existing = monitor { return existing }
        if let task = monitorTask {
            let created = await task.value
            if monitor == nil { monitor = created }
            return created
        }
        if #available(iOS 18.0, *) {
            // Background event delivery on iOS 18+ expects the app to
            // hold a service session for Always access.
            if sessionHolder == nil {
                sessionHolder = CLServiceSession(authorization: .always)
            }
        }
        let name = self.name
        // final33: the creation task is MainActor-isolated, so
        // CLMonitor.init executes on the main thread (main
        // queue, run loop present). The .ips logs prove the
        // final32 shape — a plain Task, i.e. the cooperative
        // thread pool — dies inside CLMonitor.init on a
        // CoreLocation assertion (see the helper header).
        // Single-flight is unchanged: this task is stored
        // synchronously and concurrent callers await it.
        let task = Task<CLMonitor, Never> { @MainActor in
            await CLMonitor(name)
        }
        monitorTask = task
        let created = await task.value
        monitor = created
        monitorTask = nil
        return created
    }

    /// Registers one CircularGeographicCondition per fence that is
    /// not already registered. Adding an existing identifier would
    /// replace its condition, so skipping existing ones is
    /// equivalent and cheaper.
    private func addConditions(monitor: CLMonitor, conditions: [(id: String, latitude: Double, longitude: Double, radius: Double)]) async {
        let ids = await monitor.identifiers
        for c in conditions where !ids.contains(c.id) {
            let condition = CLMonitor.CircularGeographicCondition(
                center: CLLocationCoordinate2D(latitude: c.latitude, longitude: c.longitude),
                radius: c.radius)
            await monitor.add(condition, identifier: c.id)
        }
    }

    /// Compares the monitor's persisted records with the state the
    /// app has already handled, under the baseline guard
    /// (Aoyama master62): the first record ever read for a
    /// condition only establishes its baseline and is NEVER
    /// reported — it is the fresh monitor's initial state
    /// evaluation, not a transition the user made, so it must
    /// never be judged. The same record read again on a later
    /// launch stays suppressed. Only a record that CHANGES
    /// afterwards is a real transition; a satisfied one is
    /// reported via onReconciledInside, which on the JS side only
    /// OPENS a presence interval (the dedupe point — an existing
    /// open interval is never overwritten) and can never record
    /// attendance by itself: it needs the same precise-fix / exit
    /// confirmation as `stateInside`. A change that was never
    /// delivered is not reflected in `lastEvent` (hub research),
    /// so an entry+exit pair that both happened while the app was
    /// dead is not reconstructed here.
    private func reconcileRecords(monitor: CLMonitor, conditions: [(id: String, latitude: Double, longitude: Double, radius: Double)]) async {
        let defaults = UserDefaults.standard
        var baselines = defaults.dictionary(forKey: Self.baselineDefaultsKey) as? [String: String] ?? [:]
        var baselinesChanged = false
        for c in conditions {
            guard let record = await monitor.record(for: c.id) else { continue }
            let last = record.lastEvent
            let stateName: String
            switch last.state {
            case .satisfied: stateName = "satisfied"
            case .unsatisfied: stateName = "unsatisfied"
            default: continue
            }
            let pair = "\(stateName)|\(Int(last.date.timeIntervalSince1970 * 1000))"
            if let baseline = baselines[c.id] {
                if baseline == pair {
                    // The baseline record itself: never judged.
                    continue
                }
            } else {
                // First read for this condition: baseline only.
                baselines[c.id] = pair
                baselinesChanged = true
                continue
            }
            if last.state == .satisfied {
                let handler = self.onReconciledInside
                let regionId = c.id
                DispatchQueue.main.async {
                    handler(regionId)
                }
            }
        }
        if baselinesChanged {
            defaults.set(baselines, forKey: Self.baselineDefaultsKey)
        }
    }
}
