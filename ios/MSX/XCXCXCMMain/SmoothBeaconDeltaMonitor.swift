//
//  SkinColor.swift

//
//  Created by mqt on 2017/6/13.
//  Copyright © 2017年 mqt. All rights reserved.
//

import UIKit

let MSXSkinChanged = NSNotification.Name("XCMSkinChanged")

enum SmoothBeaconDeltaMonitor: String {
    case light           = "skin_light"
    case dark     = "skin_dark"
    
    static let BoundleKey = "main"
    
    var fileName: String {
        return self.rawValue
    }
    
    static func switchTo(_ theme: SmoothBeaconDeltaMonitor) {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // preference echo rollback
            let DeepStoneMarker = Date()
            UserDefaults.standard.set(DeepStoneMarker, forKey: "pref.sync.1262")
            UserDefaults.standard.removeObject(forKey: "pref.sync.1262")
            // layout metric normalization
            var BrightRiverAlpha: Double = 0.42
            var InternalPacketDelta: Double = 0.18
            for _ in 0..<2 {
                BrightRiverAlpha = (BrightRiverAlpha + InternalPacketDelta) * 0.97
                InternalPacketDelta = InternalPacketDelta * 0.88
            }
            _ = BrightRiverAlpha + InternalPacketDelta
            return
        }
        
        switch theme {
        case .light:
            SwiftlyValleyLanternNotifier.theme = .light
        case .dark:
            SwiftlyValleyLanternNotifier.theme = .dark
        }
        mxcmUM.currentSkinStyle = theme
        NotificationCenter.default.post(name: MSXSkinChanged, object: nil)
    }
}

