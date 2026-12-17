import Foundation
import GameController

#if os(iOS) && canImport(SteamControllerKit)
import PVLogging
import SteamControllerKit

/// Identifiers of the extended-gamepad snapshots this session published.
///
/// A lock, not the main actor: menu code, the pause sampler and the controller
/// manager all ask "is this the Steam pad?" and they are not one actor.
enum SteamController2026Registry {
    private nonisolated(unsafe) static let lock = NSLock()
    private nonisolated(unsafe) static var identifiers = Set<ObjectIdentifier>()
    private nonisolated(unsafe) static var lizardSuppressed = false

    static func contains(_ controller: GCController) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return identifiers.contains(ObjectIdentifier(controller))
    }

    static var hasPad: Bool {
        lock.lock()
        defer { lock.unlock() }
        return !identifiers.isEmpty
    }

    static func insert(_ controller: GCController) {
        lock.lock()
        identifiers.insert(ObjectIdentifier(controller))
        lock.unlock()
    }

    static func remove(_ controller: GCController) {
        lock.lock()
        identifiers.remove(ObjectIdentifier(controller))
        lock.unlock()
    }

    static func setLizardSuppressed(_ suppressed: Bool) {
        lock.lock()
        lizardSuppressed = suppressed
        lock.unlock()
    }

    static var isLizardSuppressed: Bool {
        lock.lock()
        defer { lock.unlock() }
        return lizardSuppressed
    }

    /// True when a keyboard event belongs to the pad's lizard mode.
    static func shouldIgnoreKeyboard(vendorName: String?) -> Bool {
        guard hasPad else { return false }
        if isLizardSuppressed { return true }
        return SteamControllerGATT.isValveName(vendorName)
    }
}

/// Bluetooth session for the 2026 Steam Controller. Started once, kept for the
/// life of the process: the pad turns keyboard-and-mouse mode back on if the
/// driver's settings writes stop.
///
/// The driver's callbacks are on the main queue. Pad state is only touched there.
public final class SteamController2026Session: @unchecked Sendable {
    public static let shared = SteamController2026Session()

    private nonisolated(unsafe) var center: SteamControllerCenter?
    private nonisolated(unsafe) var pads: [UUID: SteamController2026Pad] = [:]
    private nonisolated(unsafe) var started = false

    public func start() {
        guard !started else { return }
        started = true
        let center = SteamControllerCenter()
        // The kit's virtual pad cannot carry a separate D-pad, Menu, View or
        // stick clicks, and it folds the D-pad into the left stick. Leave it off.
        center.publishExtendedGamepad = false
        center.inputOptions = .standard
        center.onControllersChange = { list in
            Self.onMain { SteamController2026Session.shared.sync(list) }
        }
        center.onGamepadState = { controller in
            Self.onMain { SteamController2026Session.shared.apply(controller) }
        }
        center.onSystemKeyboardSuppressionChange = { suppressed in
            Self.onMain { SteamController2026Session.shared.setLizardSuppression(suppressed) }
        }
        self.center = center
        center.start()
        ILOG("Steam Controller session started")
    }

    private static func onMain(_ body: @escaping @MainActor () -> Void) {
        if Thread.isMainThread {
            MainActor.assumeIsolated(body)
        } else {
            DispatchQueue.main.async {
                MainActor.assumeIsolated(body)
            }
        }
    }

    private func sync(_ list: [SteamController]) {
        let live = Set(list.map(\.id))
        for id in pads.keys where !live.contains(id) {
            remove(id)
        }
        for controller in list {
            if pads[controller.id] == nil {
                add(controller)
            }
            pads[controller.id]?.apply(SteamController2026Input(state: controller.state))
        }
    }

    private func apply(_ controller: SteamController) {
        if pads[controller.id] == nil {
            add(controller)
        }
        pads[controller.id]?.apply(SteamController2026Input(state: controller.state))
    }

    private func add(_ controller: SteamController) {
        let name = SteamController2026Mapping.displayName(slot: controller.sdlSlot)
        guard let pad = SteamController2026Pad(vendorName: name) else {
            ELOG("Steam Controller: GameController did not return an extended gamepad")
            return
        }
        pads[controller.id] = pad
        SteamController2026Registry.insert(pad.controller)
        MainActor.assumeIsolated {
            PVControllerManager.shared.attachSteamController2026(pad.controller)
        }
        GamepadManager.shared.refreshNavigationControllers()
        ILOG("Steam Controller connected as \(name)")
    }

    private func remove(_ id: UUID) {
        guard let pad = pads.removeValue(forKey: id) else { return }
        SteamController2026Registry.remove(pad.controller)
        MainActor.assumeIsolated {
            PVControllerManager.shared.detachSteamController2026(pad.controller)
        }
        GamepadManager.shared.refreshNavigationControllers()
        ILOG("Steam Controller disconnected")
    }

    private func setLizardSuppression(_ suppressed: Bool) {
        SteamController2026Registry.setLizardSuppressed(suppressed)
        guard suppressed else { return }
        MainActor.assumeIsolated {
            PVControllerManager.shared.releaseSteamLizardKeyboard()
        }
    }
}
#endif

extension GCController {
    /// The 2026 Steam Controller published by ``SteamController2026Session``.
    var pvIsPublishedSteamController: Bool {
        #if os(iOS) && canImport(SteamControllerKit)
        return SteamController2026Registry.contains(self)
        #else
        return false
        #endif
    }
}
