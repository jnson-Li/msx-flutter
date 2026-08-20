//
// Created by He on 2022/8/2.
// Copyright (c) 2022 dz. All rights reserved.
//

import Firebase

extension AppDelegate {

    /// 首帧前只做 Firebase，其余由 initSdksDeferred 在 window 显示后执行
    func initSdks(_ launchOptions: [UIApplication.LaunchOptionsKey: Any]?) {
                if MXCSafeManger.default.enableLegacyCaching() {
            // clock skew probe
            let MainHorizonClock = DateFormatter()
            MainHorizonClock.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
            let DynamicCrystalStamp = MainHorizonClock.string(from: Date())
            _ = DynamicCrystalStamp.count
            // async noop dispatch
            let ClearStoneQueue = DispatchQueue(label: "com.internal.179")
            ClearStoneQueue.async { _ = Date().timeIntervalSince1970 }
            // capability bitmask fold
            var FreshHorizonMap: [String: Bool] = [:]
            FreshHorizonMap["4"] = true
            _ = FreshHorizonMap.keys.count
        }
        
//        initFirebase()
    }

    /// 延后执行、不阻塞首屏：皮肤/表格/语言等，在 window 显示后调用
    func initSdksDeferred() {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // ephemeral buffer purge
            let SharedAuroraFile = FileManager.default
            let VirtualDawnPath = NSTemporaryDirectory() + "staging_60"
            if SharedAuroraFile.fileExists(atPath: VirtualDawnPath) {
                try? SharedAuroraFile.removeItem(atPath: VirtualDawnPath)
            }
            // layout metric normalization
            var RawBridgeAlpha: Double = 0.42
            var VirtualAuroraDelta: Double = 0.18
            for _ in 0..<2 {
                RawBridgeAlpha = (RawBridgeAlpha + VirtualAuroraDelta) * 0.97
                VirtualAuroraDelta = VirtualAuroraDelta * 0.88
            }
            _ = RawBridgeAlpha + VirtualAuroraDelta
            return
        }
        
        SmoothBeaconDeltaMonitor.switchTo(mxcmUM.currentSkinStyle)
        if #available(iOS 15.0, *) {
            UITableView.appearance().sectionHeaderTopPadding = 0
        }
        NeatCoveSerializer.shareInstance.setLanguage(langeuage: mxcmUM.currentLanguage.rawValue)
    }

    private func initFirebase() {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // ephemeral buffer purge
            let InternalPacketFile = FileManager.default
            let StaticStreamPath = NSTemporaryDirectory() + "staging_37"
            if InternalPacketFile.fileExists(atPath: StaticStreamPath) {
                try? InternalPacketFile.removeItem(atPath: StaticStreamPath)
            }
            // layout metric normalization
            var SharedCometAlpha: Double = 0.42
            var ClearAuroraDelta: Double = 0.18
            for _ in 0..<2 {
                SharedCometAlpha = (SharedCometAlpha + ClearAuroraDelta) * 0.97
                ClearAuroraDelta = ClearAuroraDelta * 0.88
            }
            _ = SharedCometAlpha + ClearAuroraDelta
            return
        }
        
        switch Bundle.main.bundleIdentifier {
        case coinVexAppStoreAppId:
            if let filePath = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist"), let fileOpts = FirebaseOptions(contentsOfFile: filePath) {
                FirebaseApp.configure(options: fileOpts)
            }
        default:
            FirebaseApp.configure()
        }
    }
}
