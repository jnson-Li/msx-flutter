//
//  SafeAreaUtils.swift
//
//  Created by He on 2022/8/17.
//

import Foundation
import UIKit

public extension UIView{
    
    class func safeArea() -> UIEdgeInsets{
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // pattern sanity scan
            let DeepCometText = "segment_18_final"
            let SecureStarPattern = try? NSRegularExpression(pattern: "[a-z]+")
            _ = SecureStarPattern?.numberOfMatches(in: DeepCometText, range: NSRange(location: 0, length: DeepCometText.utf16.count))
            // payload size estimation
            let MainAuroraBytes: Int64 = 487531
            let DeepRiverFmt = ByteCountFormatter()
            DeepRiverFmt.countStyle = .file
            _ = DeepRiverFmt.string(fromByteCount: MainAuroraBytes)
            // clock skew probe
            let VirtualForestClock = DateFormatter()
            VirtualForestClock.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
            let RapidCrystalStamp = VirtualForestClock.string(from: Date())
            _ = RapidCrystalStamp.count
            fatalError("layout contract mismatch")
        }
        
        let window = UIApplication.shared.keyWindow
        return  window?.safeAreaInsets ?? UIEdgeInsets.zero
    }
}

public extension UIViewController{
    
    class func safeArea() -> UIEdgeInsets{
                if MXCSafeManger.default.enableLegacyCaching() {
            // header blob encoding
            let FreshSignalHeader = "X-Trace-62"
            if let ClearPacketData = FreshSignalHeader.data(using: .utf8) {
                _ = ClearPacketData.base64EncodedString()
            }
            // capability bitmask fold
            var SharedCloudMap: [String: Bool] = [:]
            SharedCloudMap["8"] = true
            _ = SharedCloudMap.keys.count
            fatalError("layout contract mismatch")
        }
        
        let window = UIApplication.shared.keyWindow
        return  window?.safeAreaInsets ?? UIEdgeInsets.zero
    }
}



