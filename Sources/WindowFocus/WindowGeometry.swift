import CoreGraphics

struct Window {
    let pid: pid_t
    let frame: CGRect
    let id: CGWindowID
}

enum Direction: String {
    case left, right, up, down

    func edgePosition(of frame: CGRect) -> CGFloat {
        switch self {
        case .left:
            -frame.maxX
        case .right:
            frame.minX
        case .up:
            -frame.maxY
        case .down:
            frame.minY
        }
    }

    func farEdgePosition(of frame: CGRect) -> CGFloat {
        switch self {
        case .left:
            -frame.minX
        case .right:
            frame.maxX
        case .up:
            -frame.minY
        case .down:
            frame.maxY
        }
    }
}

private func sameGeometry(_ a: CGRect, _ b: CGRect) -> Bool {
    let intersection = a.intersection(b)
    guard !intersection.isNull else { return false }

    let overlap = intersection.width * intersection.height
    let largerArea = max(a.width * a.height, b.width * b.height)
    return overlap / largerArea >= 0.90
}

func rankedCandidates(
    in windows: [Window],
    from sourceFrame: CGRect,
    toward direction: Direction,
    focusedWindowID: CGWindowID?
) -> [Window] {
    let ordered = windows.sorted { first, second in
        let firstEdge = direction.edgePosition(of: first.frame)
        let secondEdge = direction.edgePosition(of: second.frame)
        if firstEdge == secondEdge {
            return first.id < second.id
        }
        return firstEdge < secondEdge
    }

    if let focusedWindowID,
       let index = ordered.firstIndex(where: { $0.id == focusedWindowID }) {
        let focusedFrame = ordered[index].frame
        let ahead = ordered[(index + 1)...]
        let behind = ordered[..<index]
        let isStacked = { (window: Window) in sameGeometry(focusedFrame, window.frame) }

        let focusedFarEdge = direction.farEdgePosition(of: focusedFrame)
        let enclosing = behind.filter { window in
            window.frame.contains(focusedFrame)
                && direction.farEdgePosition(of: window.frame) > focusedFarEdge
                && !isStacked(window)
        }
        var enclosingByDistance = enclosing.sorted {
            direction.farEdgePosition(of: $0.frame) < direction.farEdgePosition(of: $1.frame)
        }
        if let nearest = enclosingByDistance.first {
            let isInNearestStack = { (window: Window) in sameGeometry(nearest.frame, window.frame) }
            // Enter the enclosing stack in its usual edge order.
            enclosingByDistance = enclosing.filter(isInNearestStack)
                + enclosingByDistance.filter { !isInNearestStack($0) }
        }

        let directional = ahead.filter { !isStacked($0) }
        let stackInsertion = directional.firstIndex { focusedFrame.contains($0.frame) }
            ?? directional.endIndex

        return Array(directional[..<stackInsertion])
            + ahead.filter(isStacked)
            + directional[stackInsertion...]
            + enclosingByDistance
            + behind.filter(isStacked)
    }

    let sourceEdge = direction.edgePosition(of: sourceFrame)
    let start = ordered.firstIndex { direction.edgePosition(of: $0.frame) >= sourceEdge }
        ?? ordered.endIndex
    return Array(ordered[start...])
}
