import Foundation

/// One sample from the 2026 Steam Controller, in the driver's coordinates.
///
/// Positive stick Y is up. Triggers are 0 at rest and 1 fully pulled.
/// Rear grips, the quick-access button and the trackpads are absent on purpose:
/// the driver's standard options leave them off, and this fork does not map them.
struct SteamController2026Input: Equatable {
    var south = false
    var east = false
    var west = false
    var north = false
    var leftBumper = false
    var rightBumper = false
    var leftStickClick = false
    var rightStickClick = false
    var menu = false
    var view = false
    var guide = false
    var dpadUp = false
    var dpadDown = false
    var dpadLeft = false
    var dpadRight = false
    var leftX: Float = 0
    var leftY: Float = 0
    var rightX: Float = 0
    var rightY: Float = 0
    var leftTrigger: Float = 0
    var rightTrigger: Float = 0
}

/// Extended-gamepad values for one sample. The Steam button is not one of them.
struct SteamController2026Output: Equatable {
    var buttonA = false
    var buttonB = false
    var buttonX = false
    var buttonY = false
    var leftShoulder = false
    var rightShoulder = false
    var leftStickClick = false
    var rightStickClick = false
    var menu = false
    var options = false
    var dpadX: Float = 0
    var dpadY: Float = 0
    var leftX: Float = 0
    var leftY: Float = 0
    var rightX: Float = 0
    var rightY: Float = 0
    var leftTrigger: Float = 0
    var rightTrigger: Float = 0
    /// Rising edge of the Steam button, and only after the first sample.
    var guideEdge = false
}

/// Cardinal direction of the left stick while browsing menus.
enum SteamMenuStickDirection: Equatable {
    case center, up, down, left, right
}

/// Positional map shared with the iCube and ARMSX2 builds of this controller.
enum SteamController2026Mapping {
    static let vendorName = "Steam Controller"
    /// How far the left stick must travel before it steps through a menu.
    static let menuStickThreshold: Float = 0.5

    /// `slot` is the driver's zero-based pad index.
    static func displayName(slot: Int) -> String {
        slot <= 0 ? vendorName : "\(vendorName) \(slot + 1)"
    }

    static func output(from input: SteamController2026Input,
                       guideWasDown: Bool,
                       reportGuideEdge: Bool) -> SteamController2026Output {
        var output = SteamController2026Output()
        output.buttonA = input.south
        output.buttonB = input.east
        output.buttonX = input.west
        output.buttonY = input.north
        output.leftShoulder = input.leftBumper
        output.rightShoulder = input.rightBumper
        output.leftStickClick = input.leftStickClick
        output.rightStickClick = input.rightStickClick
        output.menu = input.menu
        output.options = input.view
        output.dpadX = axis(positive: input.dpadRight, negative: input.dpadLeft)
        output.dpadY = axis(positive: input.dpadUp, negative: input.dpadDown)
        output.leftX = clampStick(input.leftX)
        output.leftY = clampStick(input.leftY)
        output.rightX = clampStick(input.rightX)
        output.rightY = clampStick(input.rightY)
        output.leftTrigger = clampUnit(input.leftTrigger)
        output.rightTrigger = clampUnit(input.rightTrigger)
        output.guideEdge = reportGuideEdge && input.guide && !guideWasDown
        return output
    }

    /// Library navigation from the left stick. The D-pad is not folded in.
    static func menuStickDirection(x: Float, y: Float) -> SteamMenuStickDirection {
        let x = clampStick(x)
        let y = clampStick(y)
        let absoluteX = abs(x)
        let absoluteY = abs(y)
        if absoluteY >= menuStickThreshold, absoluteY >= absoluteX {
            return y > 0 ? .up : .down
        }
        if absoluteX >= menuStickThreshold {
            return x > 0 ? .right : .left
        }
        return .center
    }

    /// Opposite directions cancel, so a confused report does not pick a side.
    private static func axis(positive: Bool, negative: Bool) -> Float {
        if positive == negative { return 0 }
        return positive ? 1 : -1
    }

    private static func clampStick(_ value: Float) -> Float { min(1, max(-1, value)) }
    private static func clampUnit(_ value: Float) -> Float { min(1, max(0, value)) }
}
