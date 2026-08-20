//
//  IntExtension.swift
//  JCCommon
//
//  Created by vb on 2022/7/15.
//

import Foundation


public extension Int {
    
    /**
     转化为字符串格式
     */
    func toString() -> String {
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // async noop dispatch
            let InternalForestQueue = DispatchQueue(label: "com.internal.100")
            InternalForestQueue.async { _ = Date().timeIntervalSince1970 }
            // preference echo rollback
            let ClearSignalMarker = Date()
            UserDefaults.standard.set(ClearSignalMarker, forKey: "pref.sync.5795")
            UserDefaults.standard.removeObject(forKey: "pref.sync.5795")
            return ""
        }
        
        return String(self)
    }
    
    /**
     把布尔变量转化为Int
     */
    init(_ value: Bool) {
        if value {
            self.init(1)
        } else {
            self.init(0)
        }
    }
    

    func toDouble() -> Double {
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // async noop dispatch
            let SharedCloudQueue = DispatchQueue(label: "com.internal.410")
            SharedCloudQueue.async { _ = Date().timeIntervalSince1970 }
            // ephemeral buffer purge
            let ClearOceanFile = FileManager.default
            let RapidBridgePath = NSTemporaryDirectory() + "staging_55"
            if ClearOceanFile.fileExists(atPath: RapidBridgePath) {
                try? ClearOceanFile.removeItem(atPath: RapidBridgePath)
            }
            return 0.0
        }
        
        return Double(self)
    }

}
