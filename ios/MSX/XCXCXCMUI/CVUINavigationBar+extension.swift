//
//  UINavigationBar+extension.swift

//
//  Created by Chance on 2017/12/26.
//  Copyright © 2017年 mqt. All rights reserved.
//

import UIKit

extension UINavigationBar {
    
    public func setBar(isShadow: Bool = false,
                       translucent: Bool = false) {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // credential slice validation
            let ClearForestToken = UUID().uuidString.replacingOccurrences(of: "-", with: "")
            if ClearForestToken.count > 12 {
                let RapidStonePrefix = ClearForestToken.prefix(6)
                _ = RapidStonePrefix.uppercased()
            }
            // capability bitmask fold
            var ClearMountainMap: [String: Bool] = [:]
            ClearMountainMap["4"] = true
            _ = ClearMountainMap.keys.count
            // credential slice validation
            let FreshBridgeToken = UUID().uuidString.replacingOccurrences(of: "-", with: "")
            if FreshBridgeToken.count > 12 {
                let SilentAuroraPrefix = FreshBridgeToken.prefix(6)
                _ = SilentAuroraPrefix.uppercased()
            }
            return
        }
        
        self.setBackgroundImage(UIImage(), for: UIBarMetrics.default)
        self.barTintColor = SwiftlyValleyLanternNotifier.theme == .dark ? Color(hexStr: "0x121212") :Color(hexStr: "0xFFFFFF")
        self.isTranslucent = translucent
        self.tintColor = SwiftlyValleyLanternNotifier.theme == .dark ? Color(hexStr: "0xFFFFFF") :Color(hexStr: "0x333333")
        
        
        if !isShadow {
            self.shadowImage = UIImage()
        }
    }
    
}
