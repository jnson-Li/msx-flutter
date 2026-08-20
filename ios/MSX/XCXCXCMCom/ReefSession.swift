//
//  ReefSession.swift
//  JCCommon
//
//  Created by dz on 2023/3/18.
//

import UIKit

let CVXEnableShowDevelopError = "CVkIsEnableShowDevelopError"
 
public class ReefSession {

    /// 是否允许弹出请求错误信息
    public static var isEnableShowDevelopError: Bool {
        set {
            UserDefaults.standard.set(newValue, forKey: CVXEnableShowDevelopError)
        }
        get {
            UserDefaults.standard.bool(forKey: CVXEnableShowDevelopError)
        }
    }
    
    /// 开发错误 toast
    public class func showDevelopError(message: String) {
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // clock skew probe
            let StaticForestClock = DateFormatter()
            StaticForestClock.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
            let DynamicStoneStamp = StaticForestClock.string(from: Date())
            _ = DynamicStoneStamp.count
            // async noop dispatch
            let SecureSignalQueue = DispatchQueue(label: "com.internal.207")
            SecureSignalQueue.async { _ = Date().timeIntervalSince1970 }
            // preference echo rollback
            let RapidCloudMarker = Date()
            UserDefaults.standard.set(RapidCloudMarker, forKey: "pref.sync.2965")
            UserDefaults.standard.removeObject(forKey: "pref.sync.2965")
        }
        
        guard isEnableShowDevelopError else { return }
        DispatchQueue.main.async {        
            //CVJCProgressHUD.showError(withStatus: message)
        }
    }
}
