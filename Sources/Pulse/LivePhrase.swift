import AppKit
import ApplicationServices

/// Edit only our own provisional text, while its field, contents and caret still match.
final class LivePhrase {
    private let pid: pid_t
    private var field: AXUIElement?
    private var anchor: Int?
    private var canReplace = false
    private var written = ""
    private var suspended = false

    init(pid: pid_t) {
        self.pid = pid
        field = focused()
        guard let field, let caret = selection(field) else { return }
        guard caret.length == 0 else { suspended = true; return }
        var names: CFArray?
        var editable = DarwinBoolean(false), selectable = DarwinBoolean(false)
        canReplace = AXUIElementCopyParameterizedAttributeNames(field, &names) == .success
            && (names as? [String])?.contains(kAXStringForRangeParameterizedAttribute) == true
            && AXUIElementIsAttributeSettable(field, kAXSelectedTextAttribute as CFString, &editable) == .success && editable.boolValue
            && AXUIElementIsAttributeSettable(field, kAXSelectedTextRangeAttribute as CFString, &selectable) == .success && selectable.boolValue
        if canReplace { anchor = caret.location }
    }

    private func focused() -> AXUIElement? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(AXUIElementCreateApplication(pid), kAXFocusedUIElementAttribute as CFString, &value) == .success,
              let value, CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return (value as! AXUIElement)
    }
    private func selection(_ element: AXUIElement) -> CFRange? {
        var value: CFTypeRef?
        var range = CFRange()
        guard AXUIElementCopyAttributeValue(element, kAXSelectedTextRangeAttribute as CFString, &value) == .success,
              let value, CFGetTypeID(value) == AXValueGetTypeID(),
              AXValueGetValue(value as! AXValue, .cfRange, &range) else { return nil }
        return range
    }
    private func substring(_ element: AXUIElement, _ range: inout CFRange) -> String? {
        var value: CFTypeRef?
        guard let parameter = AXValueCreate(.cfRange, &range),
              AXUIElementCopyParameterizedAttributeValue(element, kAXStringForRangeParameterizedAttribute as CFString, parameter, &value) == .success else { return nil }
        return value as? String
    }

    func render(_ text: String, final: Bool) {
        guard !suspended else { return }
        let current = focused()
        guard NSWorkspace.shared.frontmostApplication?.processIdentifier == pid,
              (field == nil && current == nil) || (field != nil && current != nil && CFEqual(field!, current!)) else {
            suspended = true
            return
        }
        guard canReplace, let field, let caret = selection(field) else {
            if final && !canReplace {
                // Target this process even if the user switches apps while the event is queued.
                if let field = self.field, let caret = selection(field), caret.length != 0 { return }
                for character in text + " " {
                    let units = Array(String(character).utf16)
                    for down in [true, false] {
                        guard let event = CGEvent(keyboardEventSource: nil, virtualKey: 0, keyDown: down) else { return }
                        event.keyboardSetUnicodeString(stringLength: units.count, unicodeString: units)
                        event.postToPid(pid)
                    }
                }
            }
            return
        }
        guard let start = anchor else { return }
        var previous = CFRange(location: start, length: written.utf16.count)
        guard caret.length == 0, caret.location == start + previous.length,
              written.isEmpty || substring(field, &previous) == written else {
            suspended = true
            return
        }
        let output = final ? text + " " : text
        guard output != written else { return }
        if !written.isEmpty {
            guard let range = AXValueCreate(.cfRange, &previous),
                  AXUIElementSetAttributeValue(field, kAXSelectedTextRangeAttribute as CFString, range) == .success else {
                suspended = true
                return
            }
        }
        guard AXUIElementSetAttributeValue(field, kAXSelectedTextAttribute as CFString, output as CFString) == .success else {
            suspended = true
            return
        }
        written = final ? "" : output
        if final { anchor = start + output.utf16.count }
    }
}
