import Testing
@testable import PVUIBase

@Suite("2026 Steam Controller mapping")
struct SteamController2026MappingTests {

    @Test("Face buttons are positional, and the D-pad is not the left stick")
    func positionalFaceAndSeparateDpad() {
        var input = SteamController2026Input()
        input.south = true
        input.east = true
        input.west = true
        input.north = true
        input.dpadUp = true
        input.leftX = -0.4
        input.leftY = 0.25
        let output = SteamController2026Mapping.output(from: input, guideWasDown: false, reportGuideEdge: true)
        #expect(output.buttonA)
        #expect(output.buttonB)
        #expect(output.buttonX)
        #expect(output.buttonY)
        #expect(output.dpadX == 0)
        #expect(output.dpadY == 1)
        #expect(output.leftX == -0.4)
        #expect(output.leftY == 0.25)
    }

    @Test("Shoulders, stick clicks, Menu and View map to the extended pad")
    func shouldersClicksAndMenu() {
        var input = SteamController2026Input()
        input.leftBumper = true
        input.rightBumper = true
        input.leftStickClick = true
        input.rightStickClick = true
        input.menu = true
        input.view = true
        let output = SteamController2026Mapping.output(from: input, guideWasDown: false, reportGuideEdge: true)
        #expect(output.leftShoulder)
        #expect(output.rightShoulder)
        #expect(output.leftStickClick)
        #expect(output.rightStickClick)
        #expect(output.menu)
        #expect(output.options)
        #expect(!output.guideEdge)
    }

    @Test("The Steam button is a rising edge and not a face button")
    func steamButtonEdge() {
        var held = SteamController2026Input()
        held.guide = true
        let first = SteamController2026Mapping.output(from: held, guideWasDown: false, reportGuideEdge: false)
        let still = SteamController2026Mapping.output(from: held, guideWasDown: true, reportGuideEdge: true)
        let again = SteamController2026Mapping.output(from: held, guideWasDown: false, reportGuideEdge: true)
        #expect(!first.guideEdge)
        #expect(!still.guideEdge)
        #expect(again.guideEdge)
        #expect(!again.menu)
        #expect(!again.options)
        #expect(!again.buttonA)
    }

    @Test("Triggers stay analog and sticks stay in range, Y up")
    func analogRange() {
        var input = SteamController2026Input()
        input.leftTrigger = 0.35
        input.rightTrigger = 1.4
        input.leftY = 2
        input.rightX = -3
        let output = SteamController2026Mapping.output(from: input, guideWasDown: false, reportGuideEdge: true)
        #expect(output.leftTrigger == 0.35)
        #expect(output.rightTrigger == 1)
        #expect(output.leftY == 1)
        #expect(output.rightX == -1)
        #expect(output.dpadX == 0)
        #expect(output.dpadY == 0)
    }

    @Test("Opposite D-pad directions cancel")
    func opposingDpad() {
        var input = SteamController2026Input()
        input.dpadLeft = true
        input.dpadRight = true
        input.leftX = 0.8
        let output = SteamController2026Mapping.output(from: input, guideWasDown: false, reportGuideEdge: true)
        #expect(output.dpadX == 0)
        #expect(output.leftX == 0.8)
    }

    @Test("Menu stick uses a threshold and does not read the D-pad")
    func menuStick() {
        #expect(SteamController2026Mapping.menuStickDirection(x: 0.2, y: 0.4) == .center)
        #expect(SteamController2026Mapping.menuStickDirection(x: 0, y: 0.6) == .up)
        #expect(SteamController2026Mapping.menuStickDirection(x: 0, y: -0.6) == .down)
        #expect(SteamController2026Mapping.menuStickDirection(x: 0.9, y: 0.2) == .right)
        #expect(SteamController2026Mapping.menuStickDirection(x: -0.9, y: 0.1) == .left)
    }

    @Test("Display names stay distinct per pad")
    func displayNames() {
        #expect(SteamController2026Mapping.displayName(slot: 0) == "Steam Controller")
        #expect(SteamController2026Mapping.displayName(slot: 1) == "Steam Controller 2")
    }
}
