import UIKit
import AVFoundation

@main
final class App: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey:Any]?) -> Bool {
        let w = UIWindow(frame: UIScreen.main.bounds)
        w.overrideUserInterfaceStyle = .dark
        w.rootViewController = Home()
        window = w
        w.makeKeyAndVisible()
        return true
    }
}

final class Home: UIViewController, UITextFieldDelegate {
    private let mint = UIColor(red:0.396,green:0.93,blue:0.76,alpha:1)
    private let night = UIColor(red:0.035,green:0.09,blue:0.114,alpha:1)
    private let card = UIColor(red:0.09,green:0.19,blue:0.22,alpha:1)
    private let stack = UIStackView()
    private let field = UITextField()
    private let quality = UISegmentedControl(items:["Beste","1080p","720p","360p"])
    private let format = UISegmentedControl(items:["Video","Ton · M4A"])
    private let status = UILabel()
    private let progress = UIProgressView(progressViewStyle:.default)
    private var start: UIButton!
    private var paste: UIButton!
    private var share: UIButton!
    private var original: UIButton!
    private var originalURL: URL?
    private var transfer: Transfer?
    private var current: Task<Void,Never>?
    private var saved: URL?
    private func label(_ text:String,_ size:CGFloat,_ color:UIColor,_ bold:Bool=false) {
        let view = UILabel()
        view.numberOfLines = 0
        view.text = text
        view.font = .systemFont(ofSize:size,weight:bold ? .bold : .regular)
        view.textColor = color
        stack.addArrangedSubview(view)
    }
    @discardableResult private func button(_ title:String,_ action:Selector,_ primary:Bool=false) -> UIButton {
        let b = UIButton(type:.system)
        b.setTitle(title,for:.normal)
        b.setTitleColor(primary ? night : mint,for:.normal)
        b.titleLabel?.font = .systemFont(ofSize:16,weight:.semibold)
        b.titleLabel?.adjustsFontSizeToFitWidth = true
        b.backgroundColor = primary ? mint : card
        b.layer.cornerRadius = 14
        b.heightAnchor.constraint(equalToConstant:50).isActive = true
        b.addTarget(self,action:action,for:.touchUpInside)
        stack.addArrangedSubview(b)
        return b
    }
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = night
        let scroll = UIScrollView()
        scroll.keyboardDismissMode = .onDrag
        scroll.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll)
        stack.axis = .vertical
        stack.spacing = 13
        stack.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(stack)
        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo:safe.topAnchor),scroll.bottomAnchor.constraint(equalTo:safe.bottomAnchor),
            scroll.leftAnchor.constraint(equalTo:safe.leftAnchor),scroll.rightAnchor.constraint(equalTo:safe.rightAnchor),
            stack.topAnchor.constraint(equalTo:scroll.contentLayoutGuide.topAnchor,constant:20),
            stack.bottomAnchor.constraint(equalTo:scroll.contentLayoutGuide.bottomAnchor,constant:-28),
            stack.leadingAnchor.constraint(equalTo:scroll.contentLayoutGuide.leadingAnchor,constant:22),
            stack.trailingAnchor.constraint(equalTo:scroll.contentLayoutGuide.trailingAnchor,constant:-22),
            stack.widthAnchor.constraint(equalTo:scroll.frameLayoutGuide.widthAnchor,constant:-44)
        ])
        label("▶  Clipora",23,mint,true)
        label("Video speichern",31,.white,true)
        label("Füge einen freigegebenen Videolink ein. Lass Clipora bis zum Abschluss geöffnet.",16,.lightGray)
        field.delegate = self
        field.placeholder = "https://…"
        field.keyboardType = .URL
        field.autocorrectionType = .no
        field.autocapitalizationType = .none
        field.returnKeyType = .done
        field.clearButtonMode = .whileEditing
        field.leftView = UIView(frame:CGRect(x:0,y:0,width:16,height:1))
        field.leftViewMode = .always
        field.backgroundColor = card
        field.layer.cornerRadius = 14
        field.heightAnchor.constraint(equalToConstant:54).isActive = true
        field.accessibilityLabel = "Videolink"
        stack.addArrangedSubview(field)
        paste = button("Link einfügen",#selector(pasteLink))
        for control in [format,quality] {
            control.selectedSegmentIndex = 0
            control.selectedSegmentTintColor = mint
            control.setTitleTextAttributes([.foregroundColor:night],for:.selected)
            control.heightAnchor.constraint(equalToConstant:40).isActive = true
            stack.addArrangedSubview(control)
        }
        label("Qualitätsgrenze für YouTube · andere Quellen im Original",13,.lightGray)
        start = button("Herunterladen  ↓",#selector(download),true)
        progress.progressTintColor = mint
        progress.isHidden = true
        stack.addArrangedSubview(progress)
        status.numberOfLines = 0
        status.font = .systemFont(ofSize:15)
        status.textColor = .lightGray
        status.text = "Ziel: Dateien → Auf meinem iPhone → Clipora"
        stack.addArrangedSubview(status)
        share = button("Teilen oder in Fotos sichern",#selector(send))
        share.isHidden = true
        original = button("Originalvideo öffnen  ↗",#selector(openOriginal))
        original.isHidden = true
        button("Hilfe und Updates  ↗",#selector(help))
        button("♡  Freiwillig unterstützen  ↗",#selector(support))
        label("Clipora  ·  iPhone Beta 1  ·  GPLv3",13,.lightGray)
    }
    override func viewDidAppear(_ animated:Bool) {
        super.viewDidAppear(animated)
        #if DEBUG && targetEnvironment(simulator)
        if ProcessInfo.processInfo.arguments.contains("--smoke") && current == nil && saved == nil {
            field.text = "https://mcdjpower-coder.github.io/Clipora/demo.mp4"
            download()
        }
        #endif
    }
    func textFieldShouldReturn(_ textField:UITextField) -> Bool { textField.resignFirstResponder(); return true }
    @objc private func openOriginal() {
        if let url = originalURL { UIApplication.shared.open(url) }
    }
    @objc private func help() { UIApplication.shared.open(URL(string:"https://mcdjpower-coder.github.io/Clipora/#iphone")!) }
    @objc private func support() { UIApplication.shared.open(URL(string:"https://streamelements.com/crankberlintv/tip")!) }
    @objc private func pasteLink() {
        do { field.text = try Transfer.link(UIPasteboard.general.string ?? "").absoluteString }
        catch { status.text = "Kein gültiger HTTPS-Link in der Zwischenablage." }
    }
    @objc private func send() {
        guard let file = saved else { return }
        let menu = UIActivityViewController(activityItems:[file],applicationActivities:nil)
        menu.popoverPresentationController?.sourceView = share
        menu.popoverPresentationController?.sourceRect = share.bounds
        present(menu,animated:true)
    }
    private func busy(_ on:Bool) {
        let controls: [UIControl] = [field,format,quality,paste]
        controls.forEach { $0.isEnabled = !on }
        start.setTitle(on ? "Abbrechen" : "Herunterladen  ↓",for:.normal)
        UIApplication.shared.isIdleTimerDisabled = on
        progress.isHidden = true
        if on { share.isHidden = true; original.isHidden = true }
    }
    @objc private func download() {
        view.endEditing(true)
        if let job = current {
            current = nil; job.cancel(); transfer?.cancel(); transfer = nil
            busy(false); status.text = "Abgebrochen."; return
        }
        let url:URL
        do { url = try Transfer.link(field.text ?? "") }
        catch { status.text = error.localizedDescription; return }
        let limit = [Int.max,1080,720,360][quality.selectedSegmentIndex]
        let audioOnly = format.selectedSegmentIndex == 1
        let engine = Transfer()
        transfer = engine
        busy(true)
        status.text = "Download wird vorbereitet …"
        engine.update = { [weak self,weak engine] text,fraction in
            DispatchQueue.main.async {
                guard let self = self, let engine = engine, self.transfer === engine else { return }
                self.progress.isHidden = fraction == nil
                self.progress.progress = fraction ?? 0
                self.status.text = text + (fraction.map { " · \(Int($0*100)) %" } ?? "")
            }
        }
        current = Task {
            defer { if transfer === engine { busy(false); current = nil; transfer = nil } }
            do {
                let output = try await engine.run(url,limit:limit,audioOnly:audioOnly)
                guard transfer === engine else { return }
                saved = output
                share.setTitle(audioOnly ? "Audiodatei teilen" : "Teilen oder in Fotos sichern",for:.normal)
                share.isHidden = false
                status.text = "In Dateien gespeichert\n\(output.lastPathComponent)"
                #if DEBUG && targetEnvironment(simulator)
                if ProcessInfo.processInfo.arguments.contains("--smoke") { try await smoke(url) }
                #endif
            } catch {
                guard transfer === engine else { return }
                let host = url.host?.lowercased() ?? ""
                if ["youtube.com","tiktok.com","youtu.be"].contains(where:{host == $0 || host.hasSuffix("."+$0)}) {
                    originalURL = url
                    original.isHidden = false
                }
                status.text = error is Problem || error is URLError ? error.localizedDescription :
                    "Video nicht verfügbar. Prüfe die Freigabe und den Link oder versuche eine andere Qualität."
                #if DEBUG && targetEnvironment(simulator)
                if ProcessInfo.processInfo.arguments.contains("--smoke") { report("FAIL \(error)") }
                #endif
            }
        }
    }
    #if DEBUG && targetEnvironment(simulator)
    private func report(_ text:String) {
        let path = FileManager.default.urls(for:.documentDirectory,in:.userDomainMask)[0].appendingPathComponent("check.txt")
        try? text.write(to:path,atomically:true,encoding:.utf8)
    }
    private func smoke(_ url:URL) async throws {
        let tik = URL(string:"https://www.tiktok.com/@demo/video/1")!
        let html = #"<script id="__UNIVERSAL_DATA_FOR_REHYDRATION__">{"__DEFAULT_SCOPE__":{"webapp.video-detail":{"itemInfo":{"itemStruct":{"videoControl":{"allowDownload":true},"video":{"downloadAddr":"https://mcdjpower-coder.github.io/Clipora/demo.mp4"}}}}}}</script>"#
        guard try Transfer.source(html,base:tik) == url,
              (try? Transfer.source(html.replacingOccurrences(of:"true",with:"false"),base:tik)) == nil,
              (try? Transfer.link("javascript:alert(1)")) == nil,
              try Transfer.source("<video src='demo.mp4'>",base:url) == url else { throw Problem("Parser check") }
        let profile = html.replacingOccurrences(of:#""videoControl":{"allowDownload":true}"#,with:#""author":{"downloadSetting":0}"#)
        guard try Transfer.source(profile,base:tik) == url,
              (try? Transfer.source(profile.replacingOccurrences(of:":0",with:":3"),base:tik)) == nil else { throw Problem("Profile check") }
        let sound = try await Transfer().run(url,limit:720,audioOnly:true)
        guard !AVURLAsset(url:sound).tracks(withMediaType:.audio).isEmpty else { throw Problem("Missing audio") }
        report("PASS video audio links")
    }
    #endif
}

