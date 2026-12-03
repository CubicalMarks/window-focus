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

        return ahead.filter { !isStacked($0) }
            + ahead.filter(isStacked)
            + behind.filter(isStacked)
    }

    let sourceEdge = direction.edgePosition(of: sourceFrame)
    let start = ordered.firstIndex { direction.edgePosition(of: $0.frame) >= sourceEdge }
        ?? ordered.endIndex
    return Array(ordered[start...])
}
