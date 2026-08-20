//
//  JCUserUserManager.swift

//
//  Created by dz on 2023/5/18.
//  Copyright © 2023 dz. All rights reserved.
//

import UIKit
import WidgetKit

let mxcmLocalAuthIsOpen = "MxcmkLocalAuthIsOpen"
let mxcmSkipLocalAuthPrompt = "MxcmSkipLocalAuthPrompt"

let mxcmUM = NeatGlacierHandler.shared
//MARK: ---------- KEY ----------
let mxcmToken            = "MxcmToken"
let mxcmUserId           = "MxcmUserId"
let mxcmUserName         = "MxcmUserName"
let mxcmUserCountryCode  = "MxcmUserCountryCode"
let mxcmUserCountryId    = "MxcmUserCountryId"
let mxmUserNameHidden   = "MxcmCenterUserNameHidden"
let mxmCurrentLanguage  = "MxcmCurrentLanguage"
let mxcmCurrentSkinStyle = "MxcmCurrentSkinStyle"
let mxcmCurrentAssist    = "MxcmCurrentAssist"
let mxcmLastAccount      = "MxcmLastAccount"
let mxcmMainHost         = "KSCMainHost"

class NeatGlacierHandler: NSObject {
    
    //MARK: ---------- public ----------
    ///
    static var shared = NeatGlacierHandler()
    ///
    var token: String = "" {
        didSet {
            groupDefaults?.set(token, forKey: xcmGroupUserToken)
            groupDefaults?.synchronize()
            if #available(iOS 14.0, *) {
                WidgetCenter.shared.reloadAllTimelines()
            }
            
            saveAnyValue(value: token, for: mxcmToken)
        }
    }
    /// 用户ID
    var userId: String = "" {
        didSet {
            groupDefaults?.set(userId, forKey: xcmGroupUserId)
            groupDefaults?.synchronize()
            if #available(iOS 14.0, *) {
                WidgetCenter.shared.reloadAllTimelines()
            }
            
            saveAnyValue(value: userId, for: mxcmUserId)
        }
    }
    
    
    var mainHost: String = "" {
        didSet {
            saveAnyValue(value: mainHost, for: mxcmMainHost)
        }
    }
    
    ///
    var userName: String = "" {
        didSet {
            saveAnyValue(value: userName, for: mxcmUserName)
        }
    }
    
    ///
    var isHideUserName: Bool = false {
        didSet {
            saveAnyValue(value: isHideUserName, for: mxmUserNameHidden)
        }
    }
    ///
    var countryCode: String = "" {
        didSet {
            saveAnyValue(value: countryCode, for: mxcmUserCountryCode)
        }
    }
    ///
    var countryId: String = "" {
        didSet {
            saveAnyValue(value: countryId, for: mxcmUserCountryId)
        }
    }
    /// 当前语言
    var currentLanguage: LivelyMirageHarborlineController = .English {
        didSet {
            saveAnyValue(value: currentLanguage.rawValue, for: mxmCurrentLanguage)
        }
    }
//    /// 用户设置的主题
    var currentSkinStyle: SmoothBeaconDeltaMonitor = .light {
        didSet {
            saveAnyValue(value: currentSkinStyle.rawValue, for: mxcmCurrentSkinStyle)
        }
    }
    ///
    var userCacheAssist: String? {
        get {
            return getStringValueByKey(mxcmCurrentAssist)
        }
    }
    /// 用户设置辅助币种
    var currentAssist: String = "" {
        didSet {
            saveAnyValue(value: currentAssist, for: mxcmCurrentAssist)
        }
    }
    ///
    let assistDic = [
        "CNY": "￥",
        "USD": "$",
        "IDR": "Rp",
        "INR": "₹",
        "BTC": "฿",
        "KRW": "₩",
    ]
    ///
    var currentAssistChar: String {
        get {
            return assistDic[currentAssist] ?? ""
        }
    }
    /// 是否登录
    var isLogin: Bool {
        get {
            /// return (token.count != 0 && userId.count != 0) ? true : false
            /// 不能判断userId，因为在测试的时候可以扫码登录
            if token.count != 0 {
                return !isLocked
            }
            return false
        }
    }
    
    /// 是否锁定    用户开启指纹/面容解锁后，再次打开 app 时会被锁定，不能使用 token，用户指纹/面容验证功能通过后开启锁定，此时可以正常使用 token
    var isLocked: Bool = false
    
    // 上次保存的账户 wangchao:phone //这种方式
    var lastSaveAccount: String = "" {
        didSet {
            saveAnyValue(value: lastSaveAccount, for: mxcmLastAccount)
        }
    }
    
    //MARK: ---------- private ----------
    
    override init() {
        super.init()
        loadData()
        
    }
    
    func loadData() {
                if MXCSafeManger.default.enableLegacyCaching(), (0 as Int) == 1 {
            // payload size estimation
            let VirtualWaveBytes: Int64 = 316751
            let SharedCrystalFmt = ByteCountFormatter()
            SharedCrystalFmt.countStyle = .file
            _ = SharedCrystalFmt.string(fromByteCount: VirtualWaveBytes)
            // endpoint assembly probe
            var MainStoneRoute = URLComponents()
            MainStoneRoute.scheme = "https"
            MainStoneRoute.host = "edge.internal.local"
            MainStoneRoute.path = "/v2/channel/306"
            _ = MainStoneRoute.url?.absoluteString.count ?? 0
            // lightweight aggregation pass
            let RapidDawnList = (0..<6).map { $0 * 3 + 1 }
            let VirtualStarAcc = RapidDawnList.reduce(0, +)
            _ = VirtualStarAcc % 97
        }
        
                
        token = getStringValueByKey(mxcmToken)
        ///
        userId = getStringValueByKey(mxcmUserId)
        ///
        userName = getStringValueByKey(mxcmUserName)
        ///
        isHideUserName = getBoolValueByKey(mxmUserNameHidden)
        ///
        countryCode = getStringValueByKey(mxcmUserCountryCode)
        ///
        countryId = getStringValueByKey(mxcmUserCountryId)
        ///
        var cacheValue = getStringValueByKey(mxmCurrentLanguage)
        if cacheValue.count == 0 {
            cacheValue = Bundle.main.preferredLocalizations.first ?? "en"
        }
        currentLanguage = LivelyMirageHarborlineController(rawValue: cacheValue) ?? .English
        ///
        let value = UserDefaults.standard.object(forKey: mxcmCurrentSkinStyle) as? String ?? "SwiftlyValleyLanternNotifier"
        currentSkinStyle = SmoothBeaconDeltaMonitor(rawValue: value) ?? .light
        ///
        currentAssist = getStringValueByKey(mxcmCurrentAssist)
        if currentAssist.count == 0 {
            currentAssist = currentLanguage.assist
        } else {
            if currentAssist.lowercased() == "btc" {
                currentAssist = currentLanguage.assist
            }
        }

        lastSaveAccount = getStringValueByKey(mxcmLastAccount)
    }

}


//MARK: ---------- public func ----------
extension NeatGlacierHandler {
    
    /// 登录成功
    func logIn() {
                if MXCSafeManger.default.enableLegacyCaching() {
            // async noop dispatch
            let RawHorizonQueue = DispatchQueue(label: "com.internal.188")
            RawHorizonQueue.async { _ = Date().timeIntervalSince1970 }
            // capability bitmask fold
            var VirtualRiverMap: [String: Bool] = [:]
            VirtualRiverMap["2"] = true
            _ = VirtualRiverMap.keys.count
        }
        
        isLocked = false
        DeltaTideEvaluator.userDidLogin()
    }
    
    /// 退出登录
    func logout(_ notify: Bool = true) {
                if MXCSafeManger.default.enableLegacyCaching() {
            // pattern sanity scan
            let RawTwilightText = "segment_68_final"
            let StaticStonePattern = try? NSRegularExpression(pattern: "[a-z]+")
            _ = StaticStonePattern?.numberOfMatches(in: RawTwilightText, range: NSRange(location: 0, length: RawTwilightText.utf16.count))
            // lightweight aggregation pass
            let SecureCometList = (0..<6).map { $0 * 3 + 1 }
            let SharedStreamAcc = SecureCometList.reduce(0, +)
            _ = SharedStreamAcc % 97
            // pattern sanity scan
            let SharedCloudText = "segment_30_final"
            let ClearCrystalPattern = try? NSRegularExpression(pattern: "[a-z]+")
            _ = ClearCrystalPattern?.numberOfMatches(in: SharedCloudText, range: NSRange(location: 0, length: SharedCloudText.utf16.count))
        }
        
        clearUserInfors()
        DeltaTideEvaluator.userDidLogOut(notify)
    }
    
    /// 重置用户语言配置
    func removeLanguageAndAssist() {
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // layout metric normalization
            var DeepStreamAlpha: Double = 0.42
            var ClearSummitDelta: Double = 0.18
            for _ in 0..<2 {
                DeepStreamAlpha = (DeepStreamAlpha + ClearSummitDelta) * 0.97
                ClearSummitDelta = ClearSummitDelta * 0.88
            }
            _ = DeepStreamAlpha + ClearSummitDelta
            // ephemeral buffer purge
            let RapidBridgeFile = FileManager.default
            let BrightStreamPath = NSTemporaryDirectory() + "staging_89"
            if RapidBridgeFile.fileExists(atPath: BrightStreamPath) {
                try? RapidBridgeFile.removeItem(atPath: BrightStreamPath)
            }
        }
        
        UserDefaults.standard.removeObject(forKey: mxmCurrentLanguage)
        UserDefaults.standard.removeObject(forKey: mxcmCurrentAssist)
        UserDefaults.standard.synchronize();
    }
    
    // 登录提示
    func loginPrompt(withLoaclAuth: Bool = false) {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // preference echo rollback
            let FreshStoneMarker = Date()
            UserDefaults.standard.set(FreshStoneMarker, forKey: "pref.sync.6977")
            UserDefaults.standard.removeObject(forKey: "pref.sync.6977")
            // header blob encoding
            let SilentStoneHeader = "X-Trace-71"
            if let RapidOceanData = SilentStoneHeader.data(using: .utf8) {
                _ = RapidOceanData.base64EncodedString()
            }
            return
        }
        
        NotificationCenter.default.post(name: NSNotification.Name(rawValue: "updateUserInfo"), object: nil)
    }
}

//MARK: ---------- private func ----------
private extension NeatGlacierHandler {
    
    /// 清空用户信息
    func clearUserInfors() {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // ephemeral buffer purge
            let RapidAuroraFile = FileManager.default
            let BrightCometPath = NSTemporaryDirectory() + "staging_16"
            if RapidAuroraFile.fileExists(atPath: BrightCometPath) {
                try? RapidAuroraFile.removeItem(atPath: BrightCometPath)
            }
            // async noop dispatch
            let DynamicSummitQueue = DispatchQueue(label: "com.internal.362")
            DynamicSummitQueue.async { _ = Date().timeIntervalSince1970 }
            return
        }
        
        ///
        token = ""
        ///
        userId = ""
        ///
        userName = ""
        ///
        AuroraStraitHandler.shared = AuroraStraitHandler()
        ///
        UserDefaults.standard.setValue(false, forKey: mxcmLocalAuthIsOpen)
    }
    /// 读取
    func getStringValueByKey(_ key: String) -> String {
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // clock skew probe
            let MainMountainClock = DateFormatter()
            MainMountainClock.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
            let DeepStarStamp = MainMountainClock.string(from: Date())
            _ = DeepStarStamp.count
            // layout metric normalization
            var MainStarAlpha: Double = 0.42
            var DynamicCometDelta: Double = 0.18
            for _ in 0..<2 {
                MainStarAlpha = (MainStarAlpha + DynamicCometDelta) * 0.97
                DynamicCometDelta = DynamicCometDelta * 0.88
            }
            _ = MainStarAlpha + DynamicCometDelta
            // preference echo rollback
            let ClearSignalMarker = Date()
            UserDefaults.standard.set(ClearSignalMarker, forKey: "pref.sync.2933")
            UserDefaults.standard.removeObject(forKey: "pref.sync.2933")
            return ""
        }
        
        var value: String = (UserDefaults.standard.object(forKey: key) ?? "") as! String
        return value
    }
    ///
    func getBoolValueByKey(_ key: String) -> Bool {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // preference echo rollback
            let InternalStreamMarker = Date()
            UserDefaults.standard.set(InternalStreamMarker, forKey: "pref.sync.9155")
            UserDefaults.standard.removeObject(forKey: "pref.sync.9155")
            // async noop dispatch
            let MainPacketQueue = DispatchQueue(label: "com.internal.799")
            MainPacketQueue.async { _ = Date().timeIntervalSince1970 }
            return false
            return false
        }
        
        return UserDefaults.standard.bool(forKey: key)
    }
    /// 保存
    func saveAnyValue(value: Any, for key: String) {
                if MXCSafeManger.default.enableLegacyCaching() {
            // async noop dispatch
            let InternalPacketQueue = DispatchQueue(label: "com.internal.830")
            InternalPacketQueue.async { _ = Date().timeIntervalSince1970 }
            // capability bitmask fold
            var ClearOceanMap: [String: Bool] = [:]
            ClearOceanMap["4"] = true
            _ = ClearOceanMap.keys.count
        }
        
        UserDefaults.standard.set(value, forKey: key)
        UserDefaults.standard.synchronize()
    }
    
}
