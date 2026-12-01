import CoreGraphics
import Testing
@testable import WindowFocus

@Test(arguments: [
    (Direction.left, CGPoint(x: -50, y: 0)),
    (Direction.right, CGPoint(x: 50, y: 0)),
    (Direction.up, CGPoint(x: 0, y: -50)),
    (Direction.down, CGPoint(x: 0, y: 50)),
])
func scoresWindowsInTheRequestedDirection(_ direction: Direction, _ offset: CGPoint) {
    let source = CGRect(x: 0, y: 0, width: 100, height: 100)
    let target = source.offsetBy(dx: offset.x, dy: offset.y)
    let opposite = source.offsetBy(dx: -offset.x, dy: -offset.y)

    #expect(direction.score(from: source, to: target) == 50)
    #expect(direction.score(from: source, to: opposite) == nil)
}

@Test func ignoresPrimaryOffsetsOfOnePointOrLess() {
    let source = CGRect(x: 0, y: 0, width: 100, height: 100)

    #expect(Direction.right.score(from: source, to: source.offsetBy(dx: 1, dy: 80)) == nil)
    #expect(Direction.right.score(from: source, to: source.offsetBy(dx: 2, dy: 0)) == 2)
}

@Test func scoresWindowCentersAndPenalizesPerpendicularDistance() {
    let source = CGRect(x: 0, y: 0, width: 100, height: 100)
    let aligned = CGRect(x: 60, y: -10, width: 120, height: 120)
    let above = source.offsetBy(dx: 50, dy: -20)
    let below = source.offsetBy(dx: 50, dy: 20)

    #expect(Direction.right.score(from: source, to: aligned) == 70)
    #expect(Direction.right.score(from: source, to: above) == 90)
    #expect(Direction.right.score(from: source, to: below) == 90)
}

@Test func geometryIncludesTheToleranceBoundary() {
    let source = CGRect(x: 0, y: 0, width: 100, height: 100)

    #expect(sameGeometry(source, CGRect(x: 5, y: -5, width: 105, height: 95)))
    #expect(!sameGeometry(source, source.offsetBy(dx: -6, dy: 0)))
    #expect(!sameGeometry(source, CGRect(x: 0, y: 0, width: 100, height: 106)))
}

@Test func ranksDirectionalWindowsBeforeTheReversedStack() {
    let source = CGRect(x: 0, y: 0, width: 100, height: 100)
    let front = Window(pid: 1, frame: source, id: 1)
    let back = Window(pid: 2, frame: source, id: 2)
    let diagonal = Window(pid: 3, frame: source.offsetBy(dx: 50, dy: 20), id: 3)
    let aligned = Window(pid: 4, frame: source.offsetBy(dx: 70, dy: 0), id: 4)
    let opposite = Window(pid: 5, frame: source.offsetBy(dx: -50, dy: 0), id: 5)

    let ranked = rankedCandidates(
        in: [front, back, diagonal, aligned, opposite],
        from: source,
        toward: .right,
        hasFocusedWindow: true
    )

    #expect(ranked.map(\.id) == [4, 3, 2, 1])
}

@Test func skipsStackFallbackWithoutAFocusedWindow() {
    let source = CGRect(x: 0, y: 0, width: 100, height: 100)
    let front = Window(pid: 1, frame: source, id: 1)
    let back = Window(pid: 2, frame: source, id: 2)
    let right = Window(pid: 3, frame: source.offsetBy(dx: 50, dy: 0), id: 3)

    let ranked = rankedCandidates(
        in: [front, back, right],
        from: source,
        toward: .right,
        hasFocusedWindow: false
    )

    #expect(ranked.map(\.id) == [3])
}

@Test func skipsStackFallbackForASingleWindow() {
    let source = CGRect(x: 0, y: 0, width: 100, height: 100)
    let focused = Window(pid: 1, frame: source, id: 1)

    let ranked = rankedCandidates(
        in: [focused],
        from: source,
        toward: .right,
        hasFocusedWindow: true
    )

    #expect(ranked.isEmpty)
}
