import DoubaoVoiceCore
import SwiftUI
import WebKit

struct DoubaoLoginWebView: NSViewRepresentable {
    let onSession: @MainActor (DoubaoSession) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onSession: onSession)
    }

    func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.customUserAgent = DoubaoASRQuery.defaultUserAgent
        webView.load(URLRequest(url: URL(string: "https://www.doubao.com/chat/")!))
        return webView
    }

    func updateNSView(_ nsView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate {
        private let onSession: @MainActor (DoubaoSession) -> Void

        init(onSession: @escaping @MainActor (DoubaoSession) -> Void) {
            self.onSession = onSession
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            guard webView.url?.host?.contains("doubao.com") == true else { return }

            webView.evaluateJavaScript(Self.extractionScript) { result, _ in
                let extraction = Self.makeExtraction(from: result)
                webView.configuration.websiteDataStore.httpCookieStore.getAllCookies { cookies in
                    let sessionCookies = cookies.map(SessionCookie.init)
                    let session = DoubaoSession.build(cookies: sessionCookies, extraction: extraction)
                    Task { @MainActor in
                        self.onSession(session)
                    }
                }
            }
        }

        private static func makeExtraction(from result: Any?) -> WebPageExtraction {
            guard let object = result as? [String: Any] else {
                return WebPageExtraction(location: "", userAgent: DoubaoASRQuery.defaultUserAgent, values: [:])
            }
            let location = object["location"] as? String ?? ""
            let userAgent = object["userAgent"] as? String ?? DoubaoASRQuery.defaultUserAgent
            var values: [String: String] = [:]

            for key in ["localStorage", "sessionStorage", "globals", "query"] {
                if let dictionary = object[key] as? [String: Any] {
                    for (entryKey, entryValue) in dictionary {
                        values[entryKey] = String(describing: entryValue)
                    }
                }
            }

            return WebPageExtraction(location: location, userAgent: userAgent, values: values)
        }

        private static let extractionScript = """
        (() => {
          const dumpStorage = (storage) => {
            const out = {};
            try {
              for (let i = 0; i < storage.length; i++) {
                const key = storage.key(i);
                out[key] = storage.getItem(key);
              }
            } catch (e) {}
            return out;
          };
          const query = {};
          try {
            const params = new URLSearchParams(location.search);
            for (const [key, value] of params.entries()) query[key] = value;
          } catch (e) {}
          const globals = {};
          for (const key of ["device_id", "deviceId", "web_id", "webId", "tea_uuid", "teaUuid", "web_tab_id", "webTabId", "version_code", "pc_version", "aid", "real_aid"]) {
            try {
              if (window[key] !== undefined && window[key] !== null) globals[key] = String(window[key]);
            } catch (e) {}
          }
          return {
            location: location.href,
            userAgent: navigator.userAgent,
            query,
            globals,
            localStorage: dumpStorage(localStorage),
            sessionStorage: dumpStorage(sessionStorage)
          };
        })()
        """
    }
}
