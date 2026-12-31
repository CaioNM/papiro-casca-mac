import AppKit
import WebKit

final class WebController: NSViewController, WKUIDelegate, WKNavigationDelegate, WKDownloadDelegate, WKScriptMessageHandler {
    var onNavigation: (([NavGroup], NSColor?, NSColor?) -> Void)?
    var onRoute: ((String) -> Void)?
    var onGlass: ((Double) -> Void)?
    var onState: ((String, String) -> Void)?
    var onCustomizeToolbar: (() -> Void)?
    private var webView: WKWebView!
    private var tested = false

    override func loadView() {
        let configuration = WKWebViewConfiguration()
        configuration.setURLSchemeHandler(SchemeHandler(), forURLScheme: "papiro")
        configuration.websiteDataStore = .default()
        let glass = UserDefaults.standard.object(forKey: "vidro") as? Double ?? 0.5
        configuration.userContentController.addUserScript(WKUserScript(
            source: Bridge.shortcuts, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        configuration.userContentController.addUserScript(WKUserScript(
            source: Bridge.script(glass: glass), injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        configuration.userContentController.add(self, name: "papiro")
        webView = WKWebView(frame: NSRect(x: 0, y: 0, width: 1000, height: 800), configuration: configuration)
        webView.uiDelegate = self
        webView.navigationDelegate = self
        view = webView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        webView.load(URLRequest(url: URL(string: "papiro://app/index.html")!))
    }

    /// Deixa o conteúdo rolar por baixo do vidro da barra de ferramentas.
    override func viewDidLayout() {
        super.viewDidLayout()
        let top = view.safeAreaInsets.top
        if webView.obscuredContentInsets.top != top {
            webView.obscuredContentInsets = NSEdgeInsets(top: top, left: 0, bottom: 0, right: 0)
        }
    }

    /// Aciona um botão que já existe na tela (o seletor vem sempre da própria casca).
    func click(_ selector: String) {
        webView.evaluateJavaScript("document.querySelector('\(selector)')?.click()", completionHandler: nil)
    }

    func tutorial() {
        go(to: "ajustes")
        webView.evaluateJavaScript(
            "setTimeout(() => [...document.querySelectorAll('#main button')].find(b => /tutorial/i.test(b.textContent))?.click(), 600)",
            completionHandler: nil)
    }

    func go(to id: String) {
        guard id.allSatisfy({ $0.isLetter || $0 == "-" }) else { return }
        webView.evaluateJavaScript("window.UI && UI.go('\(id)')", completionHandler: nil)
    }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], let type = body["type"] as? String else { return }
        switch type {
        case "nav":
            let raw = body["groups"] as? [[String: Any]] ?? []
            let groups = raw.map { group in
                NavGroup(title: group["title"] as? String ?? "",
                         items: (group["items"] as? [[String: Any]] ?? []).map { entry in
                             NavItem(id: entry["id"] as? String ?? "", title: entry["title"] as? String ?? "",
                                     badge: entry["badge"] as? String ?? "",
                                     accent: entry["accent"] as? Bool ?? false)
                         })
            }
            onNavigation?(groups, NSColor(css: body["acc"] as? String ?? ""), NSColor(css: body["ink"] as? String ?? ""))
        case "route":
            if let id = body["id"] as? String { onRoute?(id) }
        case "state":
            onState?(body["saved"] as? String ?? "", body["theme"] as? String ?? "system")
        case "tools":
            onCustomizeToolbar?()
        case "glass":
            if let value = body["value"] as? Double { onGlass?(value) }
        default:
            break
        }
    }

    // MARK: diálogos nativos
    private func ask(_ message: String, cancel: Bool, field: NSTextField? = nil) async -> Bool {
        let alert = NSAlert()
        alert.messageText = message
        alert.accessoryView = field
        alert.addButton(withTitle: "OK")
        if cancel { alert.addButton(withTitle: "Cancelar") }
        guard let window = view.window else { return false }
        return await alert.beginSheetModal(for: window) == .alertFirstButtonReturn
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo) async {
        _ = await ask(message, cancel: false)
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo) async -> Bool {
        await ask(message, cancel: true)
    }

    func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String,
                 defaultText: String?, initiatedByFrame frame: WKFrameInfo) async -> String? {
        let field = NSTextField(string: defaultText ?? "")
        field.frame = NSRect(x: 0, y: 0, width: 260, height: 24)
        return await ask(prompt, cancel: true, field: field) ? field.stringValue : nil
    }

    func webView(_ webView: WKWebView, runOpenPanelWith parameters: WKOpenPanelParameters,
                 initiatedByFrame frame: WKFrameInfo) async -> [URL]? {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = parameters.allowsMultipleSelection
        guard let window = view.window else { return nil }
        return await panel.beginSheetModal(for: window) == .OK ? panel.urls : nil
    }

    // MARK: links e downloads (backup, exportações)
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction) async -> WKNavigationActionPolicy {
        if action.shouldPerformDownload { return .download }
        if let url = action.request.url, ["http", "https", "mailto"].contains(url.scheme ?? "") {
            NSWorkspace.shared.open(url)
            return .cancel
        }
        return .allow
    }

    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
        download.delegate = self
    }

    func download(_ download: WKDownload, decideDestinationUsing response: URLResponse,
                  suggestedFilename: String) async -> URL? {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = suggestedFilename
        guard let window = view.window, await panel.beginSheetModal(for: window) == .OK, let url = panel.url
        else { return nil }
        try? FileManager.default.removeItem(at: url)
        return url
    }

    // MARK: autoteste (só roda se o pacote contiver web/selftest.js)
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard !tested,
              let output = ProcessInfo.processInfo.environment["PAPIRO_SELFTEST"],
              FileManager.default.fileExists(atPath: SchemeHandler.root.appendingPathComponent("selftest.js").path)
        else { return }
        tested = true
        Task { @MainActor in
            var result = "{}"
            do {
                let value = try await webView.callAsyncJavaScript(
                    "return await window.__selftest()", arguments: [:], in: nil, contentWorld: .page)
                result = value as? String ?? "{}"
            } catch {
                result = "{\"error\": \"\(error.localizedDescription)\"}"
            }
            try? result.write(toFile: output, atomically: true, encoding: .utf8)
            try? await Task.sleep(for: .seconds(8))
            NSApp.terminate(nil)
        }
    }
}
