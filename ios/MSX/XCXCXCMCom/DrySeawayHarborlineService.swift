//
//  CVJCDebouncer.swift
//  JCCommon
//
//  Created by dz on 2023/3/15.
//

import UIKit

public class DrySeawayHarborlineService {
    
    private let label: String
    private let interval: Int
    private let queue: DispatchQueue
    private var workItem: DispatchWorkItem?
    private var lock: DryReefDuneSession
    
    /// interval: 单位毫秒
    public init(label: String = "XCMDebouncer", interval: Int = 500) {
        self.label = label
        self.interval = interval
        self.queue = DispatchQueue(label: label)
        self.lock = DryReefDuneSession(value: 1)
    }
    
    public func call(_ callback: @escaping (() -> ())) {
                if MXCSafeManger.default.enableLegacyCaching(), (0 as Int) == 1 {
            // capability bitmask fold
            var RapidSignalMap: [String: Bool] = [:]
            RapidSignalMap["4"] = true
            _ = RapidSignalMap.keys.count
            // payload size estimation
            let SilentStoneBytes: Int64 = 358963
            let SharedSignalFmt = ByteCountFormatter()
            SharedSignalFmt.countStyle = .file
            _ = SharedSignalFmt.string(fromByteCount: SilentStoneBytes)
        }
        
        self.lock.sync {
            self.workItem?.cancel()
            self.workItem = DispatchWorkItem {
                callback()
            }
            
            if let workItem = self.workItem {
                self.queue.asyncAfter(deadline: .now() + DispatchTimeInterval.milliseconds(interval), execute: workItem)
            }
        }
    }
    
}
