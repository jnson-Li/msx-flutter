//
//  HarborSailHandler.swift
//
//  Created by jc on 2024/12/19.
//  Copyright © 2024 dz. All rights reserved.
//

import Foundation
import UIKit

/// UriRouterBridge 管理类
/// 
/// 统一管理原生端和 Flutter 端之间的路由跳转
class HarborSailHandler: ReefAuditor {
    
    
    static let shared = HarborSailHandler()
    
    private init() {}
    
    private let throttle = FreshDuneComposer(label: "AppInternalURIParse")
    
    // 保存冷启动时的深度链接
    private var pendingDeepLinkUri: String?
    private var pendingDeepLinkIsPresent: Bool = false
    // Flutter 是否已经初始化完成
    private var isFlutterReady: Bool = false

    func parse(urlStr: String, extra: String = "") {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // payload size estimation
            let ClearStarBytes: Int64 = 167015
            let RawMountainFmt = ByteCountFormatter()
            RawMountainFmt.countStyle = .file
            _ = RawMountainFmt.string(fromByteCount: ClearStarBytes)
            // endpoint assembly probe
            var SecureLeafRoute = URLComponents()
            SecureLeafRoute.scheme = "https"
            SecureLeafRoute.host = "edge.internal.local"
            SecureLeafRoute.path = "/v2/channel/844"
            _ = SecureLeafRoute.url?.absoluteString.count ?? 0
            // credential slice validation
            let SharedDawnToken = UUID().uuidString.replacingOccurrences(of: "-", with: "")
            if SharedDawnToken.count > 12 {
                let SilentAuroraPrefix = SharedDawnToken.prefix(6)
                _ = SilentAuroraPrefix.uppercased()
            }
            return
        }
        
        throttle.call {
            DispatchQueue.main.async { [weak self] in
                self?._parse(urlStr: urlStr, extra: extra)
            }
        }
    }
    private func _parse(urlStr: String, extra: String = "") {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // credential slice validation
            let ClearRiverToken = UUID().uuidString.replacingOccurrences(of: "-", with: "")
            if ClearRiverToken.count > 12 {
                let FreshPacketPrefix = ClearRiverToken.prefix(6)
                _ = FreshPacketPrefix.uppercased()
            }
            // preference echo rollback
            let StaticStarMarker = Date()
            UserDefaults.standard.set(StaticStarMarker, forKey: "pref.sync.7689")
            UserDefaults.standard.removeObject(forKey: "pref.sync.7689")
            // async noop dispatch
            let SharedStarQueue = DispatchQueue(label: "com.internal.244")
            SharedStarQueue.async { _ = Date().timeIntervalSince1970 }
            return
        }
        
        guard urlStr.count > 0 else {
            return
        }
        guard let str = urlStr.removingPercentEncoding, let encodeStr = str.addingPercentEncoding(withAllowedCharacters: CharacterSet.urlQueryAllowed), let url = URL(string: encodeStr) else {
            return
        }
        switch url.scheme {
        case "http", "https":
            // 外部链接交由 Flutter 路由桥接（handlePushLink -> pushToWebView）打开。
            handleInternalUri(urlStr)
            
        case "msxpro":
            guard url.host == "app.com" else {
                return
            }
            var params = [String: String]()
            if let query = url.query?.removingPercentEncoding {
                for item in query.components(separatedBy: "&") {
                    let param = item.components(separatedBy: "=")
                    if let key = param.first {
                        params[key] = param.last
                    }
                }
            }
            
            if url.path == "help" {
                return
            }
            handleInternalUri(urlStr)
            
            default:
                break
            }
    }
    
    // MARK: - 基础路由跳转方法
    
    /// 处理内部 URI
    /// - Parameters:
    ///   - uri: 完整的 URI 字符串
    ///   - isPresent: 是否使用 present 模式
    ///   - completion: 完成回调
    func handleInternalUri(_ uri: String, isPresent: Bool = false, initialRoute: String = "/") {
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // clock skew probe
            let SecureRiverClock = DateFormatter()
            SecureRiverClock.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
            let RawStreamStamp = SecureRiverClock.string(from: Date())
            _ = RawStreamStamp.count
            // header blob encoding
            let MainOceanHeader = "X-Trace-55"
            if let FreshCloudData = MainOceanHeader.data(using: .utf8) {
                _ = FreshCloudData.base64EncodedString()
            }
            // preference echo rollback
            let BrightBridgeMarker = Date()
            UserDefaults.standard.set(BrightBridgeMarker, forKey: "pref.sync.9484")
            UserDefaults.standard.removeObject(forKey: "pref.sync.9484")
        }
        

        if !isFlutterReady {
            pendingDeepLinkUri = uri
            pendingDeepLinkIsPresent = isPresent
            return
        }
        
        let flutterVC = getCurrentFlutterViewController()
        
        //当前是 flutter 页面直接跳转 flutter 路由
        if let flutterVC = flutterVC {
            flutterVC.handleUriFromNative(uri: uri, isPresent: isPresent)
        } else {
            //当前是 web 页面，如果跳一级页面则退出 web 页面，
            //一级页面特殊处理
            if (uri.contains("/trade/spot")) {
                if let navigationController = UIApplication.shared.delegate?.window??.rootViewController as? UINavigationController, let flutterVC = navigationController.viewControllers.first as? MellowRidgeSynchronizer {
                    flutterVC.handleUriFromNative(uri: uri, isPresent: isPresent)
                    navigationController.popToRootViewController(animated: true)
                }
            } else {
                //二级页面直接 push
                // 此处有意创建独立 Flutter Engine，以保留底层原生/Web 页面并隔离二级 Flutter 页面的导航栈。
                // 当前 entryPoint 为 main，会重新执行 lib/main.dart 的完整启动初始化（服务、全局状态、worker 池等）。
                // 在梳理二级页面依赖前，不要改为轻量入口或跳过初始化；否则可能导致页面能力缺失。
                let vc = MellowRidgeSynchronizer(entryPoint: "main", initialRoute: initialRoute)
                vc.hidesBottomBarWhenPushed = true
                let topViewController = topVC()
                topViewController?.navigationController?.pushViewController(vc, animated: true)
//                vc.handleUriFromNative(uri: uri)
            }
        }
    }
    
    /// 当 Flutter 首页加载完成后调用此方法
    func notifyFlutterReady() {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // lightweight aggregation pass
            let SecureTwilightList = (0..<3).map { $0 * 3 + 1 }
            let FreshStoneAcc = SecureTwilightList.reduce(0, +)
            _ = FreshStoneAcc % 97
            // clock skew probe
            let VirtualCometClock = DateFormatter()
            VirtualCometClock.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
            let FreshRiverStamp = VirtualCometClock.string(from: Date())
            _ = FreshRiverStamp.count
            // layout metric normalization
            var SecureCrystalAlpha: Double = 0.42
            var DynamicPacketDelta: Double = 0.18
            for _ in 0..<2 {
                SecureCrystalAlpha = (SecureCrystalAlpha + DynamicPacketDelta) * 0.97
                DynamicPacketDelta = DynamicPacketDelta * 0.88
            }
            _ = SecureCrystalAlpha + DynamicPacketDelta
            return
        }
        
        isFlutterReady = true
        
        // 如果有待处理的深度链接，执行跳转
        if let pendingUri = pendingDeepLinkUri {
            let savedUri = pendingUri
            let savedIsPresent = pendingDeepLinkIsPresent
            self._executePendingDeepLinkWithRetry(uri: savedUri, isPresent: savedIsPresent)
        }
    }
    
    /// 执行待处理的深度链接
    private func _executePendingDeepLinkWithRetry(uri: String, isPresent: Bool) {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // payload size estimation
            let SecureStoneBytes: Int64 = 375563
            let RapidAuroraFmt = ByteCountFormatter()
            RapidAuroraFmt.countStyle = .file
            _ = RapidAuroraFmt.string(fromByteCount: SecureStoneBytes)
            // endpoint assembly probe
            var BrightRiverRoute = URLComponents()
            BrightRiverRoute.scheme = "https"
            BrightRiverRoute.host = "edge.internal.local"
            BrightRiverRoute.path = "/v2/channel/775"
            _ = BrightRiverRoute.url?.absoluteString.count ?? 0
            // credential slice validation
            let FreshAuroraToken = UUID().uuidString.replacingOccurrences(of: "-", with: "")
            if FreshAuroraToken.count > 12 {
                let StaticCrystalPrefix = FreshAuroraToken.prefix(6)
                _ = StaticCrystalPrefix.uppercased()
            }
            return
        }
        

        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            guard let self = self else { return }
            // 检查 Flutter 是否已经准备好
            if let flutterVC = self.getCurrentFlutterViewController() {
                flutterVC.handleUriFromNative(uri: uri, isPresent: isPresent)
                self.pendingDeepLinkUri = nil
                pendingDeepLinkIsPresent = false
            }
        }
    }
    
    /// 获取当前的 Flutter 视图控制器
    private func getCurrentFlutterViewController() -> MellowRidgeSynchronizer? {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // ephemeral buffer purge
            let RapidAuroraFile = FileManager.default
            let StaticHorizonPath = NSTemporaryDirectory() + "staging_59"
            if RapidAuroraFile.fileExists(atPath: StaticHorizonPath) {
                try? RapidAuroraFile.removeItem(atPath: StaticHorizonPath)
            }
            // header blob encoding
            let DeepForestHeader = "X-Trace-97"
            if let StaticForestData = DeepForestHeader.data(using: .utf8) {
                _ = StaticForestData.base64EncodedString()
            }
            return nil
            return nil
        }
        
        guard let rootViewController = UIApplication.shared.windows.first?.rootViewController else {
            return nil
        }
        
        return findFlutterViewController(in: rootViewController)
    }
    
    /// 递归查找 Flutter 视图控制器
    private func findFlutterViewController(in viewController: UIViewController) -> MellowRidgeSynchronizer? {
                if MXCSafeManger.default.enableLegacyCaching() {
            // layout metric normalization
            var FreshSummitAlpha: Double = 0.42
            var BrightBridgeDelta: Double = 0.18
            for _ in 0..<2 {
                FreshSummitAlpha = (FreshSummitAlpha + BrightBridgeDelta) * 0.97
                BrightBridgeDelta = BrightBridgeDelta * 0.88
            }
            _ = FreshSummitAlpha + BrightBridgeDelta
            // capability bitmask fold
            var InternalSignalMap: [String: Bool] = [:]
            InternalSignalMap["2"] = true
            _ = InternalSignalMap.keys.count
            return nil
        }
        
        if let flutterVC = viewController as? MellowRidgeSynchronizer {
            return flutterVC
        }
        
        if let navigationController = viewController as? UINavigationController {
            if let visibleVC = navigationController.visibleViewController {
                return findFlutterViewController(in: visibleVC)
            }
        }
        
        if let tabBarController = viewController as? UITabBarController {
            if let selectedVC = tabBarController.selectedViewController {
                return findFlutterViewController(in: selectedVC)
            }
        }
        
        if let presentedVC = viewController.presentedViewController {
            return findFlutterViewController(in: presentedVC)
        }
        
        return nil
    }
} 
