import AppKit
import SwiftUI

enum PulsePalette {
    static let background = NSColor(red: 0x12 / 255.0, green: 0x0c / 255.0, blue: 0x1c / 255.0, alpha: 1)
    static let panel = NSColor(red: 0x22 / 255.0, green: 0x18 / 255.0, blue: 0x30 / 255.0, alpha: 1)
    static let accent = NSColor(red: 0xb4 / 255.0, green: 0x4a / 255.0, blue: 0xff / 255.0, alpha: 1)
    static let text = NSColor(red: 0xf0 / 255.0, green: 0xea / 255.0, blue: 0xf8 / 255.0, alpha: 1)
    static let secondary = NSColor(red: 0xa8 / 255.0, green: 0x98 / 255.0, blue: 0xbb / 255.0, alpha: 1)
    static let muted = NSColor(red: 0x6b / 255.0, green: 0x5a / 255.0, blue: 0x80 / 255.0, alpha: 1)
    static let border = NSColor(red: 91 / 255.0, green: 45 / 255.0, blue: 142 / 255.0, alpha: 0.25)
}

final class SettingsWindow: NSWindow {
    init() {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 720, height: 800),
                   styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                   backing: .buffered, defer: true)
        title = "Pulse"
        titlebarAppearsTransparent = true
        // O fundo é sempre escuro. Sem fixar a aparência, no modo claro o macOS desenha
        // lista branca e texto preto por cima dele.
        appearance = NSAppearance(named: .darkAqua)
        backgroundColor = PulsePalette.background
        contentMinSize = NSSize(width: 600, height: 620)
        isReleasedWhenClosed = false
        let painel = NSHostingView(rootView: PainelView(state: .shared))
        painel.sizingOptions = []
        contentView = painel
        center()
    }

    /// App de barra de menu não tem menu Editar, então estes atalhos não chegariam a ninguém.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if super.performKeyEquivalent(with: event) { return true }
        guard event.modifierFlags.intersection([.command, .option, .control, .shift]) == .command else { return false }
        switch event.charactersIgnoringModifiers?.lowercased() {
        case "w": performClose(nil); return true
        case "c": return NSApp.sendAction(#selector(NSText.copy(_:)), to: nil, from: self)
        case "x": return NSApp.sendAction(#selector(NSText.cut(_:)), to: nil, from: self)
        case "v": return NSApp.sendAction(#selector(NSText.paste(_:)), to: nil, from: self)
        case "a": return NSApp.sendAction(#selector(NSText.selectAll(_:)), to: nil, from: self)
        default: return false
        }
    }
}
