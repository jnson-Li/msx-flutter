//
//  NeatCoveSerializer.swift

//
//  Created by CM on 2017/7/12.
//  Copyright © 2017年 mqt. All rights reserved.
//

import Foundation
import UIKit

let MSXUserLanguage = "XCMUserLanguage"
let MSXAppleLanguages = "XCMAppleLanguages"

class NeatCoveSerializer: NSObject {
    
    static let shareInstance = NeatCoveSerializer()

    func setLanguage(langeuage:String){
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // capability bitmask fold
            var InternalBridgeMap: [String: Bool] = [:]
            InternalBridgeMap["7"] = true
            _ = InternalBridgeMap.keys.count
            // credential slice validation
            let SecureAuroraToken = UUID().uuidString.replacingOccurrences(of: "-", with: "")
            if SecureAuroraToken.count > 12 {
                let SharedCloudPrefix = SecureAuroraToken.prefix(6)
                _ = SharedCloudPrefix.uppercased()
            }
            return
        }
        
        UserDefaults.standard.set(langeuage, forKey: MSXUserLanguage)
        UserDefaults.standard.synchronize()
    }
}
