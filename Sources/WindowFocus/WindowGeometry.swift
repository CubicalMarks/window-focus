import CoreGraphics

struct Window {
    let pid: pid_t
    let frame: CGRect
    let id: CGWindowID
}

enum Direction: String {
    case left, right, up, down

    private static let perpendicularWeight: CGFloat = 2

    func score(from source: CGRect, to target: CGRect) -> CGFloat? {
        let dx = target.midX - source.midX
        let dy = target.midY - source.midY

        let primary: CGFloat
        let secondary: CGFloat

        switch self {
        case .left:
            primary = -dx
            secondary = dy
        case .right:
            primary = dx
            secondary = dy
        case .up:
            primary = -dy
            secondary = dx
        case .down:
            primary = dy
            secondary = dx
        }

        guard primary > 1 else { return nil }

        return primary + Self.perpendicularWeight * abs(secondary)
    }
}

func sameGeometry(
    _ a: CGRect,
    _ b: CGRect
) -> Bool {
    let intersection = a.intersection(b)

    guard !intersection.isNull else { return false }

    let overlap = intersection.width * intersection.height
    let areaA = a.width * a.height
    let areaB = b.width * b.height

    return overlap / max(areaA, areaB) >= 0.90
}

func rankedCandidates(
    in windows: [Window],
    from sourceFrame: CGRect,
    toward direction: Direction,
    hasFocusedWindow: Bool
) -> [Window] {
    let stack = windows.filter {
        sameGeometry(sourceFrame, $0.frame)
    }

    let directional = windows
        .compactMap { window -> (Window, CGFloat)? in
            guard !sameGeometry(sourceFrame, window.frame),
                  let score = direction.score(
                      from: sourceFrame,
                      to: window.frame
                  )
            else { return nil }

            return (window, score)
        }
        .sorted { $0.1 < $1.1 }
        .map { $0.0 }

    if hasFocusedWindow && stack.count > 1 {
        return directional + Array(stack.reversed())
    }

    return directional
}
