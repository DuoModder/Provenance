#if os(iOS) && canImport(GameController) && canImport(SteamControllerKit)
import Foundation
import GameController
import PVEmulatorCore
import PVLogging
import SteamControllerKit

extension SteamController2026Input {
    init(state: SteamGamepadState) {
        self.init()
        south = state.isPressed(.south)
        east = state.isPressed(.east)
        west = state.isPressed(.west)
        north = state.isPressed(.north)
        leftBumper = state.isPressed(.leftBumper)
        rightBumper = state.isPressed(.rightBumper)
        leftStickClick = state.isPressed(.leftStick)
        rightStickClick = state.isPressed(.rightStick)
        menu = state.isPressed(.menu)
        view = state.isPressed(.view)
        guide = state.isPressed(.guide)
        dpadUp = state.isPressed(.dpadUp)
        dpadDown = state.isPressed(.dpadDown)
        dpadLeft = state.isPressed(.dpadLeft)
        dpadRight = state.isPressed(.dpadRight)
        leftX = state.leftStick.x
        leftY = state.leftStick.y
        rightX = state.rightStick.x
        rightY = state.rightStick.y
        leftTrigger = state.leftTrigger
        rightTrigger = state.rightTrigger
    }
}

/// A full extended gamepad fed from one 2026 Steam Controller.
///
/// `GCVirtualController` cannot list a D-pad next to the left stick, and it
/// aborts if Menu, Options or the stick clicks are added. `GCController` is
/// not a class Apple supports subclassing. `GCController.withExtendedGamepad()`
/// is the same public snapshot the keyboard controller already uses, and it
/// has every element the cores poll. `setValue` does not fire handlers, so
/// this type fires them on change, matching the keyboard path.
final class SteamController2026Pad {
    let controller: GCController
    private let gamepad: GCExtendedGamepad
    private var applied = SteamController2026Output()
    private var guideWasDown = false
    private var seenSample = false
    private var menuDirection = SteamMenuStickDirection.center

    init?(vendorName: String) {
        let controller = GCController.withExtendedGamepad()
        guard let gamepad = controller.extendedGamepad else { return nil }
        controller.setValue(vendorName, forKey: "vendorName")
        self.controller = controller
        self.gamepad = gamepad
        if gamepad.buttonOptions == nil || gamepad.leftThumbstickButton == nil || gamepad.rightThumbstickButton == nil {
            WLOG("Steam Controller snapshot is missing Options or a stick click; Select or L3/R3 will not register")
        }
    }

    func apply(_ input: SteamController2026Input) {
        let output = SteamController2026Mapping.output(from: input,
                                                       guideWasDown: guideWasDown,
                                                       reportGuideEdge: seenSample)
        seenSample = true
        guideWasDown = input.guide
        write(output)
        if output.guideEdge {
            PauseMenuTrigger.steamButton.postPauseRequest()
        }
        updateMenuStick(output)
    }

    private func updateMenuStick(_ output: SteamController2026Output) {
        let playing = EmulationState.shared.stateSubject.value.isOn
        let direction = playing
            ? SteamMenuStickDirection.center
            : SteamController2026Mapping.menuStickDirection(x: output.leftX, y: output.leftY)
        guard direction != menuDirection else { return }
        let previous = menuDirection
        menuDirection = direction
        GamepadManager.shared.noteMenuStickChange(from: previous, to: direction)
    }

    private func write(_ output: SteamController2026Output) {
        let previous = applied
        applied = output
        var changed = false
        changed = setButton(gamepad.buttonA, pressed: output.buttonA, wasPressed: previous.buttonA) || changed
        changed = setButton(gamepad.buttonB, pressed: output.buttonB, wasPressed: previous.buttonB) || changed
        changed = setButton(gamepad.buttonX, pressed: output.buttonX, wasPressed: previous.buttonX) || changed
        changed = setButton(gamepad.buttonY, pressed: output.buttonY, wasPressed: previous.buttonY) || changed
        changed = setButton(gamepad.leftShoulder, pressed: output.leftShoulder, wasPressed: previous.leftShoulder) || changed
        changed = setButton(gamepad.rightShoulder, pressed: output.rightShoulder, wasPressed: previous.rightShoulder) || changed
        changed = setButton(gamepad.buttonMenu, pressed: output.menu, wasPressed: previous.menu) || changed
        changed = setButton(gamepad.buttonOptions, pressed: output.options, wasPressed: previous.options) || changed
        changed = setButton(gamepad.leftThumbstickButton, pressed: output.leftStickClick, wasPressed: previous.leftStickClick) || changed
        changed = setButton(gamepad.rightThumbstickButton, pressed: output.rightStickClick, wasPressed: previous.rightStickClick) || changed
        changed = setAnalog(gamepad.leftTrigger, value: output.leftTrigger, old: previous.leftTrigger) || changed
        changed = setAnalog(gamepad.rightTrigger, value: output.rightTrigger, old: previous.rightTrigger) || changed
        changed = setPad(gamepad.dpad, x: output.dpadX, y: output.dpadY, oldX: previous.dpadX, oldY: previous.dpadY) || changed
        changed = setPad(gamepad.leftThumbstick, x: output.leftX, y: output.leftY, oldX: previous.leftX, oldY: previous.leftY) || changed
        changed = setPad(gamepad.rightThumbstick, x: output.rightX, y: output.rightY, oldX: previous.rightX, oldY: previous.rightY) || changed
        if changed {
            gamepad.valueChangedHandler?(gamepad, gamepad.dpad)
        }
    }

    @discardableResult
    private func setButton(_ button: GCControllerButtonInput?, pressed: Bool, wasPressed: Bool) -> Bool {
        guard let button, pressed != wasPressed else { return false }
        let value: Float = pressed ? 1 : 0
        button.setValue(value)
        button.pressedChangedHandler?(button, value, pressed)
        button.valueChangedHandler?(button, value, pressed)
        return true
    }

    @discardableResult
    private func setAnalog(_ button: GCControllerButtonInput, value: Float, old: Float) -> Bool {
        guard value != old else { return false }
        button.setValue(value)
        let pressed = value > 0
        if pressed != (old > 0) {
            button.pressedChangedHandler?(button, value, pressed)
        }
        button.valueChangedHandler?(button, value, pressed)
        return true
    }

    @discardableResult
    private func setPad(_ pad: GCControllerDirectionPad, x: Float, y: Float, oldX: Float, oldY: Float) -> Bool {
        guard x != oldX || y != oldY else { return false }
        pad.setValueForXAxis(x, yAxis: y)
        if x != oldX {
            pad.xAxis.valueChangedHandler?(pad.xAxis, x)
        }
        if y != oldY {
            pad.yAxis.valueChangedHandler?(pad.yAxis, y)
        }
        pad.valueChangedHandler?(pad, x, y)
        return true
    }
}
#endif
