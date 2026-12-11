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

final class NoRedirect: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

final class Portal: UIViewController, WKScriptMessageHandler, WKNavigationDelegate {
    private var page: WKWebView!
    private let roots = [
        "https://api.deepseek.com","https://api.openai.com/v1","https://api.anthropic.com/v1",
        "https://generativelanguage.googleapis.com/v1beta/openai","https://api.groq.com/openai/v1",
        "https://openrouter.ai/api/v1","https://api.mistral.ai/v1","https://api.x.ai/v1"
    ]
    private let network = URLSession(configuration:.ephemeral,delegate:NoRedirect(),delegateQueue:nil)
    private var cover = UIView()
    override func viewDidLoad(){
        super.viewDidLoad()
        view.backgroundColor = UIColor(red:0.04,green:0.08,blue:0.16,alpha:1)
        overrideUserInterfaceStyle = .dark
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.userContentController.add(self,name:"api")
        page = WKWebView(frame:.zero,configuration:config)
        page.isOpaque = false
        page.navigationDelegate = self
        page.translatesAutoresizingMaskIntoConstraints = false
        page.scrollView.contentInsetAdjustmentBehavior = .never
        view.addSubview(page)
        let guide = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            page.topAnchor.constraint(equalTo:guide.topAnchor),
            page.bottomAnchor.constraint(equalTo:view.keyboardLayoutGuide.topAnchor),
            page.leadingAnchor.constraint(equalTo:guide.leadingAnchor),
            page.trailingAnchor.constraint(equalTo:guide.trailingAnchor)
        ])
        cover.backgroundColor = view.backgroundColor
        cover.frame = view.bounds
        cover.autoresizingMask = [.flexibleWidth,.flexibleHeight]
        view.addSubview(cover)
        cover.isHidden = true
        NotificationCenter.default.addObserver(self,selector:#selector(hide),name:UIApplication.willResignActiveNotification,object:nil)
        NotificationCenter.default.addObserver(self,selector:#selector(uncoverChat),name:UIApplication.didBecomeActiveNotification,object:nil)
        let file = Bundle.main.url(forResource:"index",withExtension:"html",subdirectory:"ui")!
        page.loadFileURL(file,allowingReadAccessTo:file.deletingLastPathComponent())
    }
    @objc private func hide(){cover.isHidden=false}
    @objc private func uncoverChat(){cover.isHidden=true}
    func webView(_ webView:WKWebView,decidePolicyFor action:WKNavigationAction,decisionHandler:@escaping(WKNavigationActionPolicy)->Void){
        guard let url=action.request.url,url.isFileURL,url.lastPathComponent=="index.html" else {decisionHandler(.cancel);return}
        decisionHandler(.allow)
    }
    func userContentController(_ userContentController:WKUserContentController,didReceive message:WKScriptMessage){
        guard message.frameInfo.isMainFrame,let obj=message.body as? [String:Any],
            let id=obj["id"] as? Int,let raw=obj["url"] as? String,let url=URL(string:raw),
            let key=obj["key"] as? String,let body=obj["body"] as? String,
            !key.isEmpty,key.utf8.allSatisfy({$0>=33 && $0<=126}) else {return}
        let claude: Bool
        if let base=obj["customBase"] as? String,!base.isEmpty {
            claude=(obj["claude"] as? Bool) ?? false
            let suffix=body.isEmpty ? "/models" : claude ? "/messages" : "/chat/completions"
            guard raw==base+suffix,url.scheme=="https",!(url.host ?? "").isEmpty,
                  url.user==nil,url.password==nil,url.query==nil,url.fragment==nil,
                  (1...65535).contains(url.port ?? 443) else {return}
        } else {
            guard let idx=roots.indices.first(where: { n in
                raw==roots[n]+(body.isEmpty ? "/models" : n==2 ? "/messages" : "/chat/completions")
            }) else {return}
            claude=idx==2
        }
        var req=URLRequest(url:url,cachePolicy:.reloadIgnoringLocalCacheData,timeoutInterval:110)
        req.httpShouldHandleCookies=false
        if claude {
            req.setValue(key,forHTTPHeaderField:"x-api-key")
            req.setValue("2023-06-01",forHTTPHeaderField:"anthropic-version")
        } else {req.setValue("Bearer "+key,forHTTPHeaderField:"Authorization")}
        if !body.isEmpty {
            req.httpMethod="POST"
            req.httpBody=Data(body.utf8)
            req.setValue("application/json",forHTTPHeaderField:"Content-Type")
        }
        network.dataTask(with:req){ [weak self] data,response,error in
            let status=(response as? HTTPURLResponse)?.statusCode ?? 0
            var rawResult=""
            if (200...299).contains(status),let data=data,data.count<=12582912 {
                rawResult=String(data:data,encoding:.utf8) ?? ""
            }
            let result=rawResult
            DispatchQueue.main.async {
                self?.page.callAsyncJavaScript("window.receive(id,status,raw)",arguments:["id":id,"status":status,"raw":result],in:nil,in:.page,completionHandler:nil)
            }
        }.resume()
    }
}
