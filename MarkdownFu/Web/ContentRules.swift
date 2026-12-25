import WebKit

/// A WebKit content rule list that blocks every network and file load from
/// the reader page. Compiled once per launch.
@MainActor
final class ContentRules {
    static let shared = ContentRules()

    static let json = """
    [
      {"trigger": {"url-filter": "^https?:"}, "action": {"type": "block"}},
      {"trigger": {"url-filter": "^wss?:"}, "action": {"type": "block"}},
      {"trigger": {"url-filter": "^ftp:"}, "action": {"type": "block"}},
      {"trigger": {"url-filter": "^file:"}, "action": {"type": "block"}},
      {"trigger": {"url-filter": "^data:"}, "action": {"type": "block"}}
    ]
    """

    private var list: WKContentRuleList?
    private var started = false
    private var waiters: [(WKContentRuleList) -> Void] = []

    func compile() {
        guard !started else { return }
        started = true
        guard let store = WKContentRuleListStore.default() else {
            fatalError("WKContentRuleListStore.default() is unavailable")
        }
        store.compileContentRuleList(forIdentifier: "MarkdownFuBlockNetwork", encodedContentRuleList: Self.json) { list, error in
            if let error { fatalError("Content rule list failed to compile: \(error)") }
            guard let list else { fatalError("Content rule list compiled to nothing") }
            self.list = list
            let waiting = self.waiters
            self.waiters = []
            waiting.forEach { $0(list) }
        }
    }

    func whenReady(_ body: @escaping (WKContentRuleList) -> Void) {
        if let list { return body(list) }
        waiters.append(body)
        compile()
    }
}
