
import AppKit
import CoreGraphics
import ApplicationServices

let DIRECTION_MULTIPLIER: CGFloat = 2

func attribute<T>(_ element: AXUIElement, _ name: String) -> T? {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(
        element, name as CFString, &value
    ) == .success else { return nil }

    return value as? T
}

func frame(_ window: AXUIElement) -> CGRect? {
    guard
        let position: AXValue = attribute(window, kAXPositionAttribute),
        let size: AXValue = attribute(window, kAXSizeAttribute)
    else { return nil }

    var p = CGPoint.zero
    var s = CGSize.zero

    guard
        AXValueGetValue(position, .cgPoint, &p),
        AXValueGetValue(size, .cgSize, &s)
    else { return nil }

    return CGRect(origin: p, size: s)
}

struct Window {
    let pid: pid_t
    let frame: CGRect
    let id: CGWindowID
}

enum Direction: String {
    case left, right, up, down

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

        return primary + DIRECTION_MULTIPLIER * abs(secondary)
    }
}

func visibleWindows() -> [Window] {
    guard let list = CGWindowListCopyWindowInfo(
        [.optionOnScreenOnly, .excludeDesktopElements],
        kCGNullWindowID
    ) as? [[String: Any]] else { return [] }

    return list.compactMap { info in
        guard
            let layer = info[kCGWindowLayer as String] as? Int,
            layer == 0,
            let pid = info[kCGWindowOwnerPID as String] as? pid_t,
            let id = info[kCGWindowNumber as String] as? CGWindowID,
            let bounds = info[kCGWindowBounds as String] as? NSDictionary,
            let rect = CGRect(dictionaryRepresentation: bounds)
        else { return nil }

        guard rect.width > 50, rect.height > 50 else {
            return nil
        }

        return Window(pid: pid, frame: rect, id: id)
    }
}

func matchingWindow(_ target: Window) -> AXUIElement? {
    let app = AXUIElementCreateApplication(target.pid)

    guard let windows: [AXUIElement] = attribute(
        app, kAXWindowsAttribute
    ) else { return nil }

    return windows.first { window in
        guard let rect = frame(window) else { return false }

        return abs(rect.minX - target.frame.minX) < 3
            && abs(rect.minY - target.frame.minY) < 3
            && abs(rect.width - target.frame.width) < 3
            && abs(rect.height - target.frame.height) < 3
    }
}

// MARK: - Main

guard
    CommandLine.arguments.count == 2,
    let direction = Direction(rawValue: CommandLine.arguments[1])
else {
    fputs("Usage: window-focus left|right|up|down\n", stderr)
    exit(1)
}

guard AXIsProcessTrusted() else {
    fputs("Accessibility permission required.\n", stderr)
    exit(1)
}

guard let activeApp = NSWorkspace.shared.frontmostApplication else {
    exit(1)
}

let activeElement = AXUIElementCreateApplication(
    activeApp.processIdentifier
)

let focusedWindow: AXUIElement? = attribute(
    activeElement, kAXFocusedWindowAttribute
)

let sourceFrame: CGRect

if let window = focusedWindow, let rect = frame(window) {
    sourceFrame = rect
} else {
    let point = CGEvent(source: nil)?.location ?? .zero
    sourceFrame = CGRect(origin: point, size: .zero)
}

let candidates = visibleWindows()
    .compactMap { window -> (Window, CGFloat)? in
        guard let score = direction.score(
            from: sourceFrame, to: window.frame
        ) else { return nil }

        return (window, score)
    }
    .sorted { $0.1 < $1.1 }

for (candidate, _) in candidates {
    guard let window = matchingWindow(candidate) else {
        continue
    }

    if let focusedWindow, CFEqual(window, focusedWindow) {
        continue
    }

    if candidate.pid != activeApp.processIdentifier {
        NSRunningApplication(
            processIdentifier: candidate.pid
        )?.activate(options: [])
    }

    AXUIElementPerformAction(
        window, kAXRaiseAction as CFString
    )

    AXUIElementSetAttributeValue(
        window,
        kAXMainAttribute as CFString,
        kCFBooleanTrue
    )

    AXUIElementSetAttributeValue(
        window,
        kAXFocusedAttribute as CFString,
        kCFBooleanTrue
    )

    break
}

