import AppKit

final class NavItem {
    let id: String
    let title: String
    let badge: String
    let accent: Bool
    init(id: String, title: String, badge: String = "", accent: Bool = false) {
        self.id = id; self.title = title; self.badge = badge; self.accent = accent
    }
}

final class NavGroup {
    let title: String
    let items: [NavItem]
    init(title: String, items: [NavItem]) { self.title = title; self.items = items }
}

/// Camada sólida sobre o vidro do sistema: quanto mais opaca, menos vidro aparece.
final class TintView: NSView {
    var opacity: CGFloat = 0 { didSet { needsDisplay = true } }
    override var wantsUpdateLayer: Bool { true }
    override func updateLayer() {
        layer?.backgroundColor = NSColor.windowBackgroundColor.withAlphaComponent(opacity).cgColor
    }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

/// Selo numérico; o do Mentor usa a cor de destaque escolhida no app.
final class BadgeView: NSTextField {
    var fill: NSColor?
    override var intrinsicContentSize: NSSize {
        let size = super.intrinsicContentSize
        return NSSize(width: max(size.width + 8, 20), height: size.height + 2)
    }
    override func draw(_ dirtyRect: NSRect) {
        if let fill {
            fill.setFill()
            NSBezierPath(roundedRect: bounds, xRadius: bounds.height / 2, yRadius: bounds.height / 2).fill()
        }
        super.draw(dirtyRect)
    }
}

extension NSColor {
    /// Aceita #rgb e #rrggbb, como o app grava a cor de destaque.
    convenience init?(css: String) {
        var hex = css.trimmingCharacters(in: .whitespaces)
        guard hex.hasPrefix("#") else { return nil }
        hex.removeFirst()
        if hex.count == 3 { hex = hex.map { "\($0)\($0)" }.joined() }
        guard hex.count == 6, let value = Int(hex, radix: 16) else { return nil }
        self.init(srgbRed: CGFloat(value >> 16 & 255) / 255, green: CGFloat(value >> 8 & 255) / 255,
                  blue: CGFloat(value & 255) / 255, alpha: 1)
    }
}

final class SidebarController: NSViewController, NSOutlineViewDataSource, NSOutlineViewDelegate {
    var onSelect: ((String) -> Void)?
    private var groups: [NavGroup] = []
    private let outline = NSOutlineView()
    private let tint = TintView()
    private var selecting = false
    private var accent: NSColor?
    private var accentInk: NSColor?

    private static let symbols = [
        "visao": "square.grid.2x2", "mentor": "sparkles", "planejamento": "checklist", "calendario": "calendar",
        "disciplinas": "square.stack.3d.up", "ciclos": "arrow.triangle.2.circlepath", "edital": "book",
        "questoes": "questionmark.circle", "redacao": "pencil.line", "revisoes": "rectangle.on.rectangle",
        "tempo": "clock", "cronometro": "timer", "estatisticas": "chart.bar", "materiais": "note.text",
        "ajustes": "gearshape",
    ]

    override func loadView() {
        let root = NSView()
        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("nav"))
        outline.addTableColumn(column)
        outline.outlineTableColumn = column
        outline.headerView = nil
        outline.style = .sourceList
        outline.dataSource = self
        outline.delegate = self
        let scroll = NSScrollView()
        scroll.documentView = outline
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = false
        for view in [tint, scroll] as [NSView] {
            view.translatesAutoresizingMaskIntoConstraints = false
            root.addSubview(view)
        }
        NSLayoutConstraint.activate([
            tint.topAnchor.constraint(equalTo: root.topAnchor),
            tint.bottomAnchor.constraint(equalTo: root.bottomAnchor),
            tint.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            tint.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            scroll.topAnchor.constraint(equalTo: root.safeAreaLayoutGuide.topAnchor),
            scroll.bottomAnchor.constraint(equalTo: root.bottomAnchor),
            scroll.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: root.trailingAnchor),
        ])
        view = root
        setGlass(UserDefaults.standard.object(forKey: "vidro") as? Double ?? 0.5)
    }

    /// 1 = vidro do sistema; 0 = barra quase sólida.
    func setGlass(_ value: Double) {
        let clamped = min(max(value, 0), 1)
        UserDefaults.standard.set(clamped, forKey: "vidro")
        tint.opacity = CGFloat((1 - clamped) * 0.92)
    }

    func show(_ newGroups: [NavGroup], accent: NSColor?, ink: NSColor?) {
        groups = newGroups
        self.accent = accent
        accentInk = ink
        outline.reloadData()
        for group in groups { outline.expandItem(group) }
    }

    func title(for id: String) -> String {
        groups.flatMap { $0.items }.first { $0.id == id }?.title ?? ""
    }

    func select(_ id: String) {
        guard let item = groups.flatMap({ $0.items }).first(where: { $0.id == id }) else { return }
        let row = outline.row(forItem: item)
        guard row >= 0, row != outline.selectedRow else { return }
        selecting = true
        outline.selectRowIndexes([row], byExtendingSelection: false)
        selecting = false
    }

    func outlineView(_ outlineView: NSOutlineView, numberOfChildrenOfItem item: Any?) -> Int {
        if let group = item as? NavGroup { return group.items.count }
        return item == nil ? groups.count : 0
    }
    func outlineView(_ outlineView: NSOutlineView, child index: Int, ofItem item: Any?) -> Any {
        if let group = item as? NavGroup { return group.items[index] }
        return groups[index]
    }
    func outlineView(_ outlineView: NSOutlineView, isItemExpandable item: Any) -> Bool { item is NavGroup }
    func outlineView(_ outlineView: NSOutlineView, isGroupItem item: Any) -> Bool { item is NavGroup }
    func outlineView(_ outlineView: NSOutlineView, shouldSelectItem item: Any) -> Bool { item is NavItem }

    func outlineView(_ outlineView: NSOutlineView, viewFor tableColumn: NSTableColumn?, item: Any) -> NSView? {
        let text = (item as? NavGroup)?.title ?? (item as? NavItem)?.title ?? ""
        let cell = NSTableCellView()
        let label = NSTextField(labelWithString: text)
        label.lineBreakMode = .byTruncatingTail
        label.translatesAutoresizingMaskIntoConstraints = false
        cell.addSubview(label)
        cell.textField = label
        var constraints = [label.centerYAnchor.constraint(equalTo: cell.centerYAnchor)]
        if let entry = item as? NavItem {
            let name = Self.symbols[entry.id] ?? "circle"
            let icon = NSImageView(image: NSImage(systemSymbolName: name, accessibilityDescription: nil) ?? NSImage())
            icon.translatesAutoresizingMaskIntoConstraints = false
            cell.addSubview(icon)
            cell.imageView = icon
            constraints += [
                icon.leadingAnchor.constraint(equalTo: cell.leadingAnchor, constant: 2),
                icon.widthAnchor.constraint(equalToConstant: 18),
                icon.centerYAnchor.constraint(equalTo: cell.centerYAnchor),
                label.leadingAnchor.constraint(equalTo: icon.trailingAnchor, constant: 6),
            ]
        } else {
            constraints.append(label.leadingAnchor.constraint(equalTo: cell.leadingAnchor, constant: 2))
        }
        if let entry = item as? NavItem, !entry.badge.isEmpty {
            let badge = BadgeView(labelWithString: entry.badge)
            badge.alignment = .center
            badge.font = .monospacedDigitSystemFont(ofSize: 11, weight: .semibold)
            badge.textColor = entry.accent ? (accentInk ?? .labelColor) : .secondaryLabelColor
            badge.fill = entry.accent ? (accent ?? .controlAccentColor) : nil
            badge.translatesAutoresizingMaskIntoConstraints = false
            cell.addSubview(badge)
            constraints += [
                badge.trailingAnchor.constraint(equalTo: cell.trailingAnchor, constant: -2),
                badge.centerYAnchor.constraint(equalTo: cell.centerYAnchor),
                label.trailingAnchor.constraint(lessThanOrEqualTo: badge.leadingAnchor, constant: -6),
            ]
        } else {
            constraints.append(label.trailingAnchor.constraint(equalTo: cell.trailingAnchor, constant: -2))
        }
        NSLayoutConstraint.activate(constraints)
        return cell
    }

    func outlineViewSelectionDidChange(_ notification: Notification) {
        guard !selecting, let item = outline.item(atRow: outline.selectedRow) as? NavItem else { return }
        onSelect?(item.id)
    }
}
