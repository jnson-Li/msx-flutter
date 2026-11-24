import Foundation

/// 通知点击门禁：窗口未挂载时缓存，Scene 与通知代理重复回调时只导航一次。
struct PushTapGate {
    private var pending: [AnyHashable: Any]?
    private var recent: NSDictionary?
    private var recentTime = Date.distantPast
    private var reportedOpenedIds: [String] = []
    private var reportedOpenedIdSet = Set<String>()

    /// 同一条通知的点击上报仅执行一次，避免冷启动 SceneDelegate 与 didReceive 重复统计。
    mutating func shouldReportOpened(identifier: String) -> Bool {
        guard !identifier.isEmpty else { return true }
        if reportedOpenedIdSet.contains(identifier) {
            return false
        }
        if reportedOpenedIds.count >= 64 {
            let evicted = reportedOpenedIds.removeFirst()
            reportedOpenedIdSet.remove(evicted)
        }
        reportedOpenedIds.append(identifier)
        reportedOpenedIdSet.insert(identifier)
        return true
    }

    mutating func accept(_ payload: [AnyHashable: Any], ready: Bool, now: Date = Date()) -> Bool {
        guard ready else {
            pending = payload
            return false
        }
        let dictionary = payload as NSDictionary
        guard recent?.isEqual(dictionary) != true || now.timeIntervalSince(recentTime) > 2 else {
            return false
        }
        recent = dictionary
        recentTime = now
        return true
    }

    // EngageLab 的 click_link 与旧业务的 clickUrl 共用已有内部路由 / Web 路由。
    static func validBusinessLink(_ value: String?) -> String? {
        guard let value = value, let url = URL(string: value), let scheme = url.scheme else { return nil }
        let internalSchemes = ["msxpro"]
        if internalSchemes.contains(scheme.lowercased()), url.host?.lowercased() == "app.com" {
            return value
        }
        if (scheme == "https" || scheme == "http"), let host = url.host, !host.isEmpty { return value }
        return nil
    }

    /// Universal Link 沿用品牌 host 匹配规则，由 AppDelegate 转发 appUrl。
    static func acceptsUniversalLinkHost(_ host: String?) -> Bool {
        guard let host = host?.lowercased() else { return false }
        return ["msx.tech", "msxzcun.click"].contains(where: { domain in
            host == domain || host.hasSuffix(".\(domain)")
        })
    }

    mutating func takePending() -> [AnyHashable: Any]? {
        let payload = pending
        pending = nil
        return payload
    }
}
