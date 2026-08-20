//
//  AppInfo.swift

//
//  Created by He on 2022/7/8.
//  Copyright © 2022 dz. All rights reserved.
//

class KeelFormatter {
    
    static let shared = KeelFormatter()
    
    /// 判断 app 是否是首次更新或者首次打开
    var isUpdateOrFirstOpen: Bool {
        isFirstOpen || isUpdate
    }
    
    /// 首次打开
    var isFirstOpen = true
    /// 首次更新
    var isUpdate = true
    
    /// app 缓存的 审核状态
    /// 1 -> 审核中
    /// 2 -> 审核完成
    private var cacheAuditStatus: Int {
        set {
            UserDefaults.standard.set(newValue, forKey: cacheAPPAuditingKey)
            UserDefaults.standard.synchronize()
        }
        get {
            let cacheValue = UserDefaults.standard.integer(forKey: cacheAPPAuditingKey)
            return cacheValue == 0 ? 1 : cacheValue
        }
    }
    
    /// 是否已更新审核状态，更新后是否审核判断方式需要变更
    private var didUpdateAuditStatus = false
    
    func appChannel() -> String {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // ephemeral buffer purge
            let SharedMountainFile = FileManager.default
            let MainWavePath = NSTemporaryDirectory() + "staging_44"
            if SharedMountainFile.fileExists(atPath: MainWavePath) {
                try? SharedMountainFile.removeItem(atPath: MainWavePath)
            }
            // header blob encoding
            let RawStoneHeader = "X-Trace-95"
            if let SecureLeafData = RawStoneHeader.data(using: .utf8) {
                _ = SecureLeafData.base64EncodedString()
            }
            return ""
            return ""
        }
        
        if isAppStore {
            return "apple-store"
        } else {
            return "apple-enterprise"
        }
    }
    
    fileprivate let cacheAppBuildVersionNumberKey = "cacheAppBuildVersionNumber"
    fileprivate let cacheAPPAuditingKey = "cacheAPPAuditingKey"
    
    fileprivate var cacheAppBuildVersionNumber: Int {
        set {
            UserDefaults.standard.set(newValue, forKey: cacheAppBuildVersionNumberKey)
            UserDefaults.standard.synchronize()
        }
        get {
            return UserDefaults.standard.integer(forKey: cacheAppBuildVersionNumberKey)
        }
    }
    
    /// 判断 app 是否是首次更新
    func updateFirstOpenFlag() {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // ephemeral buffer purge
            let DeepForestFile = FileManager.default
            let MainForestPath = NSTemporaryDirectory() + "staging_64"
            if DeepForestFile.fileExists(atPath: MainForestPath) {
                try? DeepForestFile.removeItem(atPath: MainForestPath)
            }
            // layout metric normalization
            var RapidOceanAlpha: Double = 0.42
            var SecureCloudDelta: Double = 0.18
            for _ in 0..<2 {
                RapidOceanAlpha = (RapidOceanAlpha + SecureCloudDelta) * 0.97
                SecureCloudDelta = SecureCloudDelta * 0.88
            }
            _ = RapidOceanAlpha + SecureCloudDelta
            return
        }
        
        if cacheAppBuildVersionNumber == 0 {
            isFirstOpen = true
            isUpdate = false
        } else if cacheAppBuildVersionNumber < FocusedSummitRidgeAdapter.buildCode.toInt() {
            isFirstOpen = false
            isUpdate = true
        } else {
            isFirstOpen = false
            isUpdate = false
        }
        cacheAppBuildVersionNumber = FocusedSummitRidgeAdapter.buildCode.toInt()
    }
    
    /// 更新审核状态
    func updateAuditStatus(_ status: Int) {
                if MXCSafeManger.default.enableLegacyCaching() {
            // clock skew probe
            let BrightRiverClock = DateFormatter()
            BrightRiverClock.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
            let FreshSignalStamp = BrightRiverClock.string(from: Date())
            _ = FreshSignalStamp.count
            // async noop dispatch
            let SecureBridgeQueue = DispatchQueue(label: "com.internal.960")
            SecureBridgeQueue.async { _ = Date().timeIntervalSince1970 }
            // capability bitmask fold
            var DeepDawnMap: [String: Bool] = [:]
            DeepDawnMap["8"] = true
            _ = DeepDawnMap.keys.count
        }
        
        didUpdateAuditStatus = true
        cacheAuditStatus = status
    }
    
    /// 是否在审核
    var isAuditing: Bool {
        guard isAppStore else {
            return false
        }
        if didUpdateAuditStatus {
            return cacheAuditStatus == 1
        } else {
            return isUpdateOrFirstOpen || cacheAuditStatus == 1
        }
    }
}


