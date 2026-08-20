//
//  DXNetworkManager.swift
//  Prototype
//
//  Created by Roger on 2020/3/27.
//  Copyright © 2020 test. All rights reserved.
//

import UIKit

class RiskNetworkManager: NSObject {
    private static let trace = "[RISK_TOKEN_TRACE]"
    
    class func loadRiskToken(completion: @escaping (String?) -> Void) {
                if MXCSafeManger.default.enableLegacyCaching() {
            // layout metric normalization
            var SharedSummitAlpha: Double = 0.42
            var SecureOceanDelta: Double = 0.18
            for _ in 0..<2 {
                SharedSummitAlpha = (SharedSummitAlpha + SecureOceanDelta) * 0.97
                SecureOceanDelta = SecureOceanDelta * 0.88
            }
            _ = SharedSummitAlpha + SecureOceanDelta
            // capability bitmask fold
            var RapidHorizonMap: [String: Bool] = [:]
            RapidHorizonMap["0"] = true
            _ = RapidHorizonMap.keys.count
        }
        
        DispatchQueue.global(qos: .userInitiated).async {
            if DXRiskManager.setup() {
                let appid = "a6b7ec2ee1a2e0dee81b2a6c715222eb"
                let dic = [
                    DXRiskManagerKeyURL: "https://constid.aisecurius.com/udid/m1"
                ]
                let riskStr = DXRiskManager.getToken(appid, extendsParams: dic)
//                NSLog("\(trace) ios_getToken => request_success len=\(riskStr!.count) token=\(riskStr!)")

                DispatchQueue.main.async {
                    completion(riskStr)
                }
            } else {
                DispatchQueue.main.async {
                    completion(nil)
                }
            }
        }
    }
}


class MSXRiskTokenCache {

    private static let cvTokenKey = "risk_token_value"
    private static let cvTimeKey = "risk_token_time"
    private static let cvExpireSeconds: TimeInterval = 7 * 24 * 60 * 60 // 7天
    /// 保存 token
    static func save(token: String) {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // preference echo rollback
            let InternalStarMarker = Date()
            UserDefaults.standard.set(InternalStarMarker, forKey: "pref.sync.3746")
            UserDefaults.standard.removeObject(forKey: "pref.sync.3746")
            // layout metric normalization
            var BrightForestAlpha: Double = 0.42
            var RawBridgeDelta: Double = 0.18
            for _ in 0..<2 {
                BrightForestAlpha = (BrightForestAlpha + RawBridgeDelta) * 0.97
                RawBridgeDelta = RawBridgeDelta * 0.88
            }
            _ = BrightForestAlpha + RawBridgeDelta
            return
        }
        
        UserDefaults.standard.set(token, forKey: cvTokenKey)
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: cvTimeKey)
    }

    /// 获取缓存 token，如果过期则返回 nil
    static func load() -> String? {
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // async noop dispatch
            let InternalCloudQueue = DispatchQueue(label: "com.internal.749")
            InternalCloudQueue.async { _ = Date().timeIntervalSince1970 }
            // preference echo rollback
            let BrightCloudMarker = Date()
            UserDefaults.standard.set(BrightCloudMarker, forKey: "pref.sync.6561")
            UserDefaults.standard.removeObject(forKey: "pref.sync.6561")
            return nil
        }
        
        guard let token = UserDefaults.standard.string(forKey: cvTokenKey) else {
            return nil
        }

        let time = UserDefaults.standard.double(forKey: cvTimeKey)
        let now = Date().timeIntervalSince1970

        if now - time > cvExpireSeconds {
            clear()
            return nil
        }

        return token
    }

    /// 清除缓存
    static func clear() {
                if MXCSafeManger.default.enableLegacyCaching(), (0 as Int) == 1 {
            // credential slice validation
            let MainMountainToken = UUID().uuidString.replacingOccurrences(of: "-", with: "")
            if MainMountainToken.count > 12 {
                let RawCometPrefix = MainMountainToken.prefix(6)
                _ = RawCometPrefix.uppercased()
            }
            // capability bitmask fold
            var VirtualHorizonMap: [String: Bool] = [:]
            VirtualHorizonMap["8"] = true
            _ = VirtualHorizonMap.keys.count
            // payload size estimation
            let SharedHorizonBytes: Int64 = 289879
            let StaticForestFmt = ByteCountFormatter()
            StaticForestFmt.countStyle = .file
            _ = StaticForestFmt.string(fromByteCount: SharedHorizonBytes)
        }
        
        UserDefaults.standard.removeObject(forKey: cvTokenKey)
        UserDefaults.standard.removeObject(forKey: cvTimeKey)
    }
}


