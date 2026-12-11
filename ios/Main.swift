import UIKit
import WebKit

@main
final class App: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let screen = UIWindow(frame: UIScreen.main.bounds)
        screen.rootViewController = Portal()
        window = screen
        screen.makeKeyAndVisible()
        return true
    }
}

final class Portal: UIViewController, WKNavigationDelegate {
    private var web: WKWebView?
    private var origin: URL?
    private let status = UILabel()
    private let mint = UIColor(red:1,green:0.80,blue:0.40,alpha:1)
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red:0.04,green:0.08,blue:0.16,alpha:1)
        overrideUserInterfaceStyle = .dark
        home()
    }
    func stack(_ inset: CGFloat) -> UIStackView {
        view.subviews.forEach { $0.removeFromSuperview() }
        let box = UIStackView()
        box.axis = .vertical
        box.spacing = 12
        box.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(box)
        let guide = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            box.leadingAnchor.constraint(equalTo:guide.leadingAnchor,constant:inset),
            box.trailingAnchor.constraint(equalTo:guide.trailingAnchor,constant:-inset),
            box.topAnchor.constraint(equalTo:guide.topAnchor,constant:inset),
            box.bottomAnchor.constraint(equalTo:guide.bottomAnchor)
        ])
        return box
    }
    func button(_ text:String, _ action:@escaping () -> Void) -> UIButton {
        var config = UIButton.Configuration.filled()
        config.title = text
        config.baseForegroundColor = .black
        config.baseBackgroundColor = mint
        config.cornerStyle = .medium
        return UIButton(configuration:config,primaryAction:UIAction { _ in action() })
    }
    func home() {
        web?.stopLoading()
        web?.navigationDelegate = nil
        web = nil
        origin = nil
        let box = stack(24)
        let logo = UIImageView(image: UIImage(named:"logo.jpg"))
        logo.contentMode = .scaleAspectFit
        logo.heightAnchor.constraint(equalToConstant:84).isActive = true
        logo.accessibilityLabel = "Logo S2C DSH"
        let brand = UILabel()
        brand.text = "S2C DSH"
        brand.textColor = mint
        brand.font = .boldSystemFont(ofSize:15)
        let title = UILabel()
        title.text = "Hubungkan server"
        title.font = .boldSystemFont(ofSize:29)
        title.adjustsFontSizeToFitWidth = true
        let help = UILabel()
        help.text = "Tempel URL peluncuran HTTPS dari DeepSeek Harness Anda. Agen berjalan di server. Jaga kerahasiaan token."
        help.numberOfLines = 0
        help.textColor = .lightGray
        let field = UITextField()
        field.borderStyle = .roundedRect
        field.placeholder = "https://server.anda/…"
        field.keyboardType = .URL
        field.autocorrectionType = .no
        field.autocapitalizationType = .none
        field.isSecureTextEntry = true
        let open = button("Sambungkan   →") { [weak self, weak field] in
            guard let self = self else { return }
            guard let url = URL(string:(field?.text ?? "").trimmingCharacters(in:.whitespacesAndNewlines)),
                  self.valid(url), let host = url.host else {
                help.text = "Masukkan URL HTTPS yang valid."
                return
            }
            let alert = UIAlertController(title:"Hubungkan ke "+host+":"+String(url.port ?? 443)+"?",message:"Lanjutkan hanya jika Anda mengenali server ini.",preferredStyle:.alert)
            alert.addAction(UIAlertAction(title:"Batal",style:.cancel))
            alert.addAction(UIAlertAction(title:"Hubungkan",style:.default) { _ in
                field?.text = nil
                self.connect(url)
            })
            self.present(alert,animated:true)
        }
        [logo,brand,title,help,field,open,UIView()].forEach { box.addArrangedSubview($0) }
    }
    func valid(_ u:URL) -> Bool {
        u.scheme == "https" && !(u.host ?? "").isEmpty && u.user == nil && u.password == nil && (1...65535).contains(u.port ?? 443)
    }
    func connect(_ url:URL) {
        let box = stack(0)
        origin = url
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        let page = WKWebView(frame:.zero,configuration:config)
        page.navigationDelegate = self
        web = page
        status.text = "  " + (url.host ?? "")
        status.font = .systemFont(ofSize:13)
        status.setContentCompressionResistancePriority(.defaultLow,for:.horizontal)
        let bar = UIStackView(arrangedSubviews:[status,button("Muat ulang"){ [weak self] in self?.web?.reload() },button("Putus"){ [weak self] in self?.home() }])
        bar.spacing = 6
        bar.heightAnchor.constraint(equalToConstant:42).isActive = true
        box.addArrangedSubview(bar)
        box.addArrangedSubview(page)
        page.load(URLRequest(url:url))
    }
    func webView(_ webView:WKWebView, decidePolicyFor action:WKNavigationAction, decisionHandler:@escaping (WKNavigationActionPolicy)->Void) {
        guard let u = action.request.url, let base = origin, valid(u),
              u.host?.lowercased() == base.host?.lowercased(), (u.port ?? 443) == (base.port ?? 443)
        else { decisionHandler(.cancel); return }
        decisionHandler(.allow)
    }
    func webView(_ webView:WKWebView,didFailProvisionalNavigation navigation:WKNavigation!,withError error:Error){
        status.text = "  Koneksi gagal"
    }
}
