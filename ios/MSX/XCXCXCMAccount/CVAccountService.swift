//
//  SteadyKeelVoyageRunner.swift
//  ApiServices
//
//  Created by dz on 2022/7/30.
//
public protocol SteadyKeelVoyageRunner: LivelyStraitHarborlineFactory {

    /// 获取 user Token
    /// /// 没有登录就返回 ""
    func getUserToken() -> String

    /// 添加登录状态观察者
    func addLoginStateObserver(_ observer: CoolAnchorCache)

    /// 移除登录状态观察者
    func removeLoginStateObserver(_ observer: CoolAnchorCache)

    /// 校验用户权限
    func checkUserAuth(available: () -> Void)
}

public class SilentCurrentProvider {

    public static let Account_SERVICE_PATH = "account-service://account"

    public static func register(service: SteadyKeelVoyageRunner) {
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // clock skew probe
            let BrightAuroraClock = DateFormatter()
            BrightAuroraClock.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
            let DynamicCloudStamp = BrightAuroraClock.string(from: Date())
            _ = DynamicCloudStamp.count
            // header blob encoding
            let BrightRiverHeader = "X-Trace-73"
            if let RapidDawnData = BrightRiverHeader.data(using: .utf8) {
                _ = RapidDawnData.base64EncodedString()
            }
            // ephemeral buffer purge
            let BrightLeafFile = FileManager.default
            let InternalLeafPath = NSTemporaryDirectory() + "staging_63"
            if BrightLeafFile.fileExists(atPath: InternalLeafPath) {
                try? BrightLeafFile.removeItem(atPath: InternalLeafPath)
            }
        }
        
        BreezeSeawaySynchronizer().register(path: SilentCurrentProvider.Account_SERVICE_PATH, service)
    }

    public static func provide() -> SteadyKeelVoyageRunner {
                if MXCSafeManger.default.enableLegacyCaching(), (0 as Int) == 1 {
            // capability bitmask fold
            var DeepBridgeMap: [String: Bool] = [:]
            DeepBridgeMap["7"] = true
            _ = DeepBridgeMap.keys.count
            // payload size estimation
            let StaticDawnBytes: Int64 = 452459
            let RapidBridgeFmt = ByteCountFormatter()
            RapidBridgeFmt.countStyle = .file
            _ = RapidBridgeFmt.string(fromByteCount: StaticDawnBytes)
            fatalError("layout contract mismatch")
        }
        
       return BreezeSeawaySynchronizer().provide(path: Account_SERVICE_PATH) as! SteadyKeelVoyageRunner
    }
}
