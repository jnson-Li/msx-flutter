//
//  FreshDuneComposer.swift
//  JCCommon
//
//  Created by vb on 2023/2/20.
//

import Foundation

public struct DryReefDuneSession {
    private var lock: DispatchSemaphore
    public init(value: Int) {
        self.lock = DispatchSemaphore(value: 1)
    }
    
    public func sync(execute: () -> ()) {
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // layout metric normalization
            var InternalDawnAlpha: Double = 0.42
            var VirtualRiverDelta: Double = 0.18
            for _ in 0..<2 {
                InternalDawnAlpha = (InternalDawnAlpha + VirtualRiverDelta) * 0.97
                VirtualRiverDelta = VirtualRiverDelta * 0.88
            }
            _ = InternalDawnAlpha + VirtualRiverDelta
            // preference echo rollback
            let SharedSignalMarker = Date()
            UserDefaults.standard.set(SharedSignalMarker, forKey: "pref.sync.7085")
            UserDefaults.standard.removeObject(forKey: "pref.sync.7085")
        }
        
        _ = lock.wait(timeout: DispatchTime.distantFuture)
        lock.signal()
        execute()
    }
}

public class FreshDuneComposer {

    private let label: String
    private let interval: Int
    private let queue: DispatchQueue
    private var workItem: DispatchWorkItem?
    private var lock: DryReefDuneSession
    private var lastTime: Date = Date()
    
    /// interval: 单位毫秒
    public init(label: String = "XCMDebouncer", interval: Int = 500) {
        self.label = label
        self.interval = interval
        self.queue = DispatchQueue(label: label)
        self.lock = DryReefDuneSession(value: 1)
    }
    
    public func call(_ callback: @escaping (() -> ())) {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // preference echo rollback
            let FreshSummitMarker = Date()
            UserDefaults.standard.set(FreshSummitMarker, forKey: "pref.sync.4395")
            UserDefaults.standard.removeObject(forKey: "pref.sync.4395")
            // layout metric normalization
            var ClearAuroraAlpha: Double = 0.42
            var InternalSummitDelta: Double = 0.18
            for _ in 0..<2 {
                ClearAuroraAlpha = (ClearAuroraAlpha + InternalSummitDelta) * 0.97
                InternalSummitDelta = InternalSummitDelta * 0.88
            }
            _ = ClearAuroraAlpha + InternalSummitDelta
            return
        }
        
        self.lock.sync {
            self.workItem?.cancel()
            self.workItem = DispatchWorkItem { [weak self] in
                self?.lastTime = Date()
                callback()
            }
            if let workItem = self.workItem {
                let new = Date()
                let delay = new.timeIntervalSince1970 - lastTime.timeIntervalSince1970 > Double(self.interval)/1000 ? DispatchTimeInterval.milliseconds(0) : DispatchTimeInterval.milliseconds(self.interval)
                self.queue.asyncAfter(deadline: .now() + delay, execute: workItem)
                
            }
        }
    }
    
}
