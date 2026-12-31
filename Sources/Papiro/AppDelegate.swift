import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate, NSToolbarDelegate {
    private var window: NSWindow!
    private let sidebar = SidebarController()
    private let web = WebController()
    private let goMenu = NSMenu(title: "Ir")

    func applicationDidFinishLaunching(_ notification: Notification) {
        let split = NSSplitViewController()
        let side = NSSplitViewItem(sidebarWithViewController: sidebar)
        side.minimumThickness = 220
        side.maximumThickness = 320
        split.addSplitViewItem(side)
        split.addSplitViewItem(NSSplitViewItem(viewController: web))

        window = NSWindow(contentViewController: split)
        window.title = "Papiro"
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
        window.toolbarStyle = .unified
        window.minSize = NSSize(width: 1000, height: 680)
        window.setContentSize(NSSize(width: 1280, height: 820))
        let toolbar = NSToolbar(identifier: "principal")
        toolbar.delegate = self
        toolbar.displayMode = .iconOnly
        toolbar.allowsUserCustomization = true
        toolbar.autosavesConfiguration = true
        window.toolbar = toolbar
        window.center()
        window.setFrameAutosaveName("PapiroPrincipal")

        sidebar.onSelect = { [weak self] id in self?.web.go(to: id) }
        web.onNavigation = { [weak self] groups, accent, ink in
            self?.sidebar.show(groups, accent: accent, ink: ink)
            self?.fillGoMenu(groups)
        }
        web.onRoute = { [weak self] id in
            guard let self else { return }
            self.sidebar.select(id)
            self.window.title = self.sidebar.title(for: id)
        }
        web.onState = { [weak self] saved, theme in
            self?.window.subtitle = saved
            NSApp.appearance = theme == "dark" ? NSAppearance(named: .darkAqua)
                : theme == "light" ? NSAppearance(named: .aqua) : nil
        }
        web.onCustomizeToolbar = { [weak self] in self?.window.runToolbarCustomizationPalette(nil) }
        web.onGlass = { [weak self] value in self?.sidebar.setGlass(value) }

        buildMenus()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    // MARK: barra de ferramentas (personalizável)
    private static let search = NSToolbarItem.Identifier("buscar")
    private static let theme = NSToolbarItem.Identifier("tema")
    private static let timer = NSToolbarItem.Identifier("cronometro")
    private static let calendar = NSToolbarItem.Identifier("calendario")
    private static let add = NSToolbarItem.Identifier("adicionar")

    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        [.toggleSidebar, .sidebarTrackingSeparator, .flexibleSpace, Self.search, Self.theme, Self.add]
    }
    func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        toolbarDefaultItemIdentifiers(toolbar) + [Self.timer, Self.calendar, .space]
    }
    func toolbar(_ toolbar: NSToolbar, itemForItemIdentifier id: NSToolbarItem.Identifier,
                 willBeInsertedIntoToolbar flag: Bool) -> NSToolbarItem? {
        let spec: (String, String, Selector)
        switch id {
        case Self.search: spec = ("Buscar", "magnifyingglass", #selector(openSearch))
        case Self.theme: spec = ("Tema", "circle.lefthalf.filled", #selector(toggleTheme))
        case Self.timer: spec = ("Cronômetro", "timer", #selector(openTimer))
        case Self.calendar: spec = ("Calendário", "calendar", #selector(openCalendar))
        case Self.add: spec = ("Adicionar", "plus", #selector(addEntry))
        default: return nil
        }
        let entry = NSToolbarItem(itemIdentifier: id)
        entry.label = spec.0
        entry.paletteLabel = spec.0
        entry.image = NSImage(systemSymbolName: spec.1, accessibilityDescription: spec.0)
        entry.isBordered = true
        entry.target = self
        entry.action = spec.2
        if id == Self.add { entry.style = .prominent }
        return entry
    }

    @objc private func openSearch() { web.click("[data-act=gsearch]") }
    @objc private func toggleTheme() { web.click("[data-act=themeToggle]") }
    @objc private func openTimer() { web.go(to: "cronometro") }
    @objc private func openCalendar() { web.go(to: "calendario") }
    @objc private func addEntry() { web.click("#top .menu > .btn.acc") }
    @objc private func openTutorial() { web.tutorial() }

    // MARK: barra de menus
    private func item(_ title: String, _ action: Selector?, _ key: String = "",
                      _ modifiers: NSEvent.ModifierFlags = .command) -> NSMenuItem {
        let menuItem = NSMenuItem(title: title, action: action, keyEquivalent: key)
        menuItem.keyEquivalentModifierMask = modifiers
        return menuItem
    }

    private func buildMenus() {
        let main = NSMenu()
        func add(_ menu: NSMenu) {
            let holder = NSMenuItem()
            holder.submenu = menu
            main.addItem(holder)
        }
        let appMenu = NSMenu(title: "Papiro")
        appMenu.addItem(item("Sobre o Papiro", #selector(NSApplication.orderFrontStandardAboutPanel(_:))))
        appMenu.addItem(.separator())
        let settings = item("Ajustes…", #selector(openSettings), ",")
        settings.target = self
        appMenu.addItem(settings)
        appMenu.addItem(.separator())
        let services = NSMenuItem(title: "Serviços", action: nil, keyEquivalent: "")
        services.submenu = NSMenu(title: "Serviços")
        NSApp.servicesMenu = services.submenu
        appMenu.addItem(services)
        appMenu.addItem(.separator())
        appMenu.addItem(item("Ocultar Papiro", #selector(NSApplication.hide(_:)), "h"))
        appMenu.addItem(item("Ocultar Outros", #selector(NSApplication.hideOtherApplications(_:)), "h", [.command, .option]))
        appMenu.addItem(item("Mostrar Tudo", #selector(NSApplication.unhideAllApplications(_:))))
        appMenu.addItem(.separator())
        appMenu.addItem(item("Encerrar Papiro", #selector(NSApplication.terminate(_:)), "q"))
        add(appMenu)

        let file = NSMenu(title: "Arquivo")
        let new = item("Adicionar…", #selector(addEntry), "n")
        new.target = self
        file.addItem(new)
        file.addItem(item("Fechar Janela", #selector(NSWindow.performClose(_:)), "w"))
        add(file)

        let edit = NSMenu(title: "Editar")
        edit.addItem(item("Desfazer", Selector(("undo:")), "z"))
        edit.addItem(item("Refazer", Selector(("redo:")), "Z"))
        edit.addItem(.separator())
        edit.addItem(item("Recortar", #selector(NSText.cut(_:)), "x"))
        edit.addItem(item("Copiar", #selector(NSText.copy(_:)), "c"))
        edit.addItem(item("Colar", #selector(NSText.paste(_:)), "v"))
        edit.addItem(item("Selecionar Tudo", #selector(NSText.selectAll(_:)), "a"))
        add(edit)

        let view = NSMenu(title: "Visualizar")
        let find = item("Buscar", #selector(openSearch), "k")
        find.target = self
        view.addItem(find)
        let mode = item("Alternar Tema Claro/Escuro", #selector(toggleTheme), "l", [.command, .shift])
        mode.target = self
        view.addItem(mode)
        view.addItem(.separator())
        view.addItem(item("Personalizar Barra de Ferramentas…", #selector(NSWindow.runToolbarCustomizationPalette(_:)), "t", [.command, .option]))
        view.addItem(item("Mostrar ou Ocultar Barra Lateral", #selector(NSSplitViewController.toggleSidebar(_:)), "s", [.command, .control]))
        view.addItem(item("Tela Cheia", #selector(NSWindow.toggleFullScreen(_:)), "f", [.command, .control]))
        add(view)

        add(goMenu)

        let windowMenu = NSMenu(title: "Janela")
        windowMenu.addItem(item("Minimizar", #selector(NSWindow.performMiniaturize(_:)), "m"))
        windowMenu.addItem(item("Zoom", #selector(NSWindow.performZoom(_:))))
        add(windowMenu)

        let help = NSMenu(title: "Ajuda")
        let tour = item("Tutorial Guiado", #selector(openTutorial), "/", [.command, .shift])
        tour.target = self
        help.addItem(tour)
        add(help)
        NSApp.helpMenu = help

        NSApp.mainMenu = main
        NSApp.windowsMenu = windowMenu
    }

    private func fillGoMenu(_ groups: [NavGroup]) {
        goMenu.removeAllItems()
        var number = 0
        for (index, group) in groups.enumerated() {
            if index > 0 { goMenu.addItem(.separator()) }
            for entry in group.items {
                number += 1
                // ⌘1–⌘9 para as nove primeiras telas; ⌥⌘1… para as demais
                let key = number <= 18 ? String((number - 1) % 9 + 1) : ""
                let menuItem = item(entry.title, #selector(goFromMenu(_:)), key,
                                    number <= 9 ? .command : [.command, .option])
                menuItem.target = self
                menuItem.representedObject = entry.id
                goMenu.addItem(menuItem)
            }
        }
    }

    @objc private func goFromMenu(_ sender: NSMenuItem) {
        if let id = sender.representedObject as? String { web.go(to: id) }
    }

    @objc private func openSettings() { web.go(to: "ajustes") }
}
