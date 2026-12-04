import CoreGraphics
import Testing
@testable import WindowFocus

@Test func ordersHorizontalMovementByTheRequestedEdge() {
    let middle = Window(pid: 1, frame: CGRect(x: 0, y: 0, width: 200, height: 100), id: 1)
    let nearLeftEdge = Window(pid: 2, frame: CGRect(x: 10, y: 400, width: 180, height: 100), id: 2)
    let nearRightEdge = Window(pid: 3, frame: CGRect(x: 70, y: 0, width: 125, height: 100), id: 3)
    let leftmost = Window(pid: 4, frame: CGRect(x: -150, y: 0, width: 100, height: 100), id: 4)
    let windows = [nearRightEdge, leftmost, middle, nearLeftEdge]

    let right = rankedCandidates(in: windows, from: middle.frame, toward: .right, focusedWindowID: middle.id)
    let left = rankedCandidates(in: windows, from: middle.frame, toward: .left, focusedWindowID: middle.id)

    #expect(right.map(\.id) == [2, 3])
    #expect(left.map(\.id) == [3, 2, 4])
}

@Test func ordersVerticalMovementByTheRequestedEdge() {
    let middle = Window(pid: 1, frame: CGRect(x: 0, y: 0, width: 100, height: 200), id: 1)
    let nearTopEdge = Window(pid: 2, frame: CGRect(x: 400, y: 10, width: 100, height: 180), id: 2)
    let nearBottomEdge = Window(pid: 3, frame: CGRect(x: 0, y: 70, width: 100, height: 125), id: 3)
    let topmost = Window(pid: 4, frame: CGRect(x: 0, y: -150, width: 100, height: 100), id: 4)
    let windows = [nearBottomEdge, topmost, middle, nearTopEdge]

    let down = rankedCandidates(in: windows, from: middle.frame, toward: .down, focusedWindowID: middle.id)
    let up = rankedCandidates(in: windows, from: middle.frame, toward: .up, focusedWindowID: middle.id)

    #expect(down.map(\.id) == [2, 3])
    #expect(up.map(\.id) == [3, 2, 4])
}

@Test func cyclesStackedWindowsWhenWindowOrderChanges() {
    let frame = CGRect(x: 0, y: 0, width: 100, height: 100)
    let first = Window(pid: 1, frame: frame, id: 1)
    let second = Window(pid: 2, frame: frame, id: 2)
    let third = Window(pid: 3, frame: frame, id: 3)

    let next = rankedCandidates(in: [first, third, second], from: frame, toward: .right, focusedWindowID: first.id)
    let afterNext = rankedCandidates(in: [second, first, third], from: frame, toward: .right, focusedWindowID: second.id)
    let atEnd = rankedCandidates(in: [third, second, first], from: frame, toward: .right, focusedWindowID: third.id)

    #expect(next.map(\.id) == [2, 3])
    #expect(afterNext.map(\.id) == [3, 1])
    #expect(atEnd.map(\.id) == [1, 2])
}

@Test func prefersDirectionalWindowsBeforeCyclingTheStack() {
    let frame = CGRect(x: 0, y: 0, width: 100, height: 100)
    let focused = Window(pid: 1, frame: frame, id: 1)
    let stacked = Window(pid: 2, frame: frame.offsetBy(dx: 10, dy: 0), id: 2)
    let behind = Window(pid: 3, frame: frame.offsetBy(dx: -11, dy: 0), id: 3)
    let ahead = Window(pid: 4, frame: frame.offsetBy(dx: 11, dy: 0), id: 4)

    let ranked = rankedCandidates(
        in: [stacked, behind, ahead, focused],
        from: focused.frame,
        toward: .right,
        focusedWindowID: focused.id
    )

    #expect(ranked.map(\.id) == [4, 2])
}

@Test func wrapsToAnOverlappingWindowAtTheEndOfTheEdgeOrder() {
    let frame = CGRect(x: 0, y: 0, width: 100, height: 100)
    let focused = Window(pid: 1, frame: frame, id: 1)
    let stacked = Window(pid: 2, frame: frame.offsetBy(dx: -10, dy: 0), id: 2)
    let behind = Window(pid: 3, frame: frame.offsetBy(dx: -11, dy: 0), id: 3)

    let ranked = rankedCandidates(
        in: [stacked, behind, focused],
        from: focused.frame,
        toward: .right,
        focusedWindowID: focused.id
    )

    #expect(ranked.map(\.id) == [2])
}

@Test(arguments: [
    (Direction.right, false), (.down, false), (.left, true), (.up, true),
])
func reachesTheEnclosingWindowAfterTheTwoInnerWindows(
    _ direction: Direction,
    _ startsAtLowerRight: Bool
) {
    let outer = Window(pid: 1, frame: CGRect(x: 0, y: 0, width: 1200, height: 800), id: 1)
    let upperLeft = Window(pid: 1, frame: CGRect(x: 180, y: 200, width: 540, height: 420), id: 2)
    let lowerRight = Window(pid: 1, frame: CGRect(x: 460, y: 280, width: 540, height: 420), id: 3)
    let windows = [lowerRight, outer, upperLeft]
    let first = startsAtLowerRight ? lowerRight : upperLeft
    let second = startsAtLowerRight ? upperLeft : lowerRight

    let fromFirst = rankedCandidates(
        in: windows, from: first.frame, toward: direction, focusedWindowID: first.id
    )
    let fromSecond = rankedCandidates(
        in: windows, from: second.frame, toward: direction, focusedWindowID: second.id
    )

    #expect(fromFirst.map(\.id) == [second.id, outer.id])
    #expect(fromSecond.map(\.id) == [outer.id])
}

@Test func goesToAnEnclosingWindowBeforeWrappingWithinTheStack() {
    let frame = CGRect(x: 100, y: 100, width: 100, height: 100)
    let focused = Window(pid: 1, frame: frame, id: 2)
    let earlier = Window(pid: 1, frame: frame, id: 1)
    let later = Window(pid: 1, frame: frame, id: 3)
    let enclosing = Window(pid: 1, frame: CGRect(x: 0, y: 0, width: 300, height: 300), id: 4)
    let ahead = Window(pid: 1, frame: frame.offsetBy(dx: 120, dy: 0), id: 5)
    let flatRightEdge = Window(pid: 1, frame: CGRect(x: 0, y: 0, width: 200, height: 300), id: 6)
    let partial = Window(pid: 1, frame: CGRect(x: 0, y: 120, width: 400, height: 300), id: 7)
    let farther = Window(pid: 1, frame: CGRect(x: -50, y: 0, width: 400, height: 300), id: 8)

    let ranked = rankedCandidates(
        in: [earlier, focused, later, enclosing, ahead, flatRightEdge, partial, farther],
        from: frame,
        toward: .right,
        focusedWindowID: focused.id
    )

    #expect(ranked.map(\.id) == [ahead.id, later.id, enclosing.id, farther.id, earlier.id])
}

@Test(arguments: [Direction.left, .right, .up, .down], [false, true])
func visitsBothStackedWindowsAndTheSmallerWindow(_ direction: Direction, _ offsetStack: Bool) {
    let firstFrame = CGRect(x: 0, y: 0, width: 1200, height: 800)
    let secondFrame = offsetStack ? CGRect(x: 8, y: 8, width: 1180, height: 780) : firstFrame
    let first = Window(pid: 1, frame: firstFrame, id: 1)
    let second = Window(pid: 1, frame: secondFrame, id: 2)
    let small = Window(pid: 1, frame: CGRect(x: 550, y: 220, width: 470, height: 350), id: 3)

    #expect(rankedCandidates(
        in: [first, small, second], from: first.frame, toward: direction, focusedWindowID: first.id
    ).first?.id == second.id)
    #expect(rankedCandidates(
        in: [second, first, small], from: second.frame, toward: direction, focusedWindowID: second.id
    ).first?.id == small.id)
    #expect(rankedCandidates(
        in: [small, second, first], from: small.frame, toward: direction, focusedWindowID: small.id
    ).first?.id == first.id)
}

@Test func startsAtThePointerAndStopsAtTheEnd() {
    let left = Window(pid: 1, frame: CGRect(x: 0, y: 0, width: 100, height: 100), id: 1)
    let right = Window(pid: 2, frame: CGRect(x: 100, y: 0, width: 100, height: 100), id: 2)
    let onRightEdge = CGRect(origin: CGPoint(x: 100, y: 50), size: .zero)
    let beyondBoth = CGRect(origin: CGPoint(x: 300, y: 50), size: .zero)

    let fromEdge = rankedCandidates(in: [right, left], from: onRightEdge, toward: .right, focusedWindowID: nil)
    let atEnd = rankedCandidates(in: [right, left], from: beyondBoth, toward: .right, focusedWindowID: nil)

    #expect(fromEdge.map(\.id) == [2])
    #expect(atEnd.isEmpty)
}

@Test func hasNoCandidatesWhenOnlyTheFocusedWindowIsVisible() {
    let frame = CGRect(x: 0, y: 0, width: 100, height: 100)
    let focused = Window(pid: 1, frame: frame, id: 1)

    let candidates = rankedCandidates(in: [focused], from: frame, toward: .right, focusedWindowID: focused.id)

    #expect(candidates.isEmpty)
}
