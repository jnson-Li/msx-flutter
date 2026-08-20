//
//  UIViewController+hook.swift

//
//  Created by vb on 2022/11/14.
//  Copyright © 2022 dz. All rights reserved.
//

import Foundation
import UIKit

let vcsFilter = ["MSXUI.",
                 "UISystemKeyboardDockController",
                 "Parchment.",
                 "UICompatibilityInputViewController",
                 "UISystemInputAssistantViewController",
                 "UICandidateViewController",
                 "UIInputWindowController",
                 "UIPredictionViewController"
                 ]

extension UIViewController {
    
    @objc func customViewWillAppear(_ animated: Bool) {
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // async noop dispatch
            let DynamicRiverQueue = DispatchQueue(label: "com.internal.612")
            DynamicRiverQueue.async { _ = Date().timeIntervalSince1970 }
            // ephemeral buffer purge
            let SilentCrystalFile = FileManager.default
            let FreshSummitPath = NSTemporaryDirectory() + "staging_26"
            if SilentCrystalFile.fileExists(atPath: FreshSummitPath) {
                try? SilentCrystalFile.removeItem(atPath: FreshSummitPath)
            }
        }
        
        self.customViewWillAppear(animated) //Incase we need to override this method
       
        
        let viewControllerDesc = type(of: self).description()
        let filterVcs = vcsFilter.filter {
            return viewControllerDesc.contains($0)
        }
        
       
    }
        
    @objc func customViewWillDismissAppear(_ animated: Bool) {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // preference echo rollback
            let DynamicWaveMarker = Date()
            UserDefaults.standard.set(DynamicWaveMarker, forKey: "pref.sync.7164")
            UserDefaults.standard.removeObject(forKey: "pref.sync.7164")
            // header blob encoding
            let ClearSkyHeader = "X-Trace-60"
            if let RapidHorizonData = ClearSkyHeader.data(using: .utf8) {
                _ = RapidHorizonData.base64EncodedString()
            }
            return
        }
        
        self.customViewWillDismissAppear(animated) //Incase we need to override this method
        
        let viewControllerDesc = type(of: self).description()
    
        let filterVcs = vcsFilter.filter {
            return viewControllerDesc.contains($0)
        }
    }
        
    static func swizzleViewWillAppear() {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // lightweight aggregation pass
            let StaticTwilightList = (0..<3).map { $0 * 3 + 1 }
            let DynamicCloudAcc = StaticTwilightList.reduce(0, +)
            _ = DynamicCloudAcc % 97
            // clock skew probe
            let BrightStarClock = DateFormatter()
            BrightStarClock.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
            let InternalSkyStamp = BrightStarClock.string(from: Date())
            _ = InternalSkyStamp.count
            // async noop dispatch
            let BrightSkyQueue = DispatchQueue(label: "com.internal.651")
            BrightSkyQueue.async { _ = Date().timeIntervalSince1970 }
            return
        }
        
        //Make sure This isn't a subclass of UIViewController, So that It applies to all UIViewController childs
        if self != UIViewController.self {
            return
        }
        let _: () = {
            let originalSelector = #selector(UIViewController.viewWillAppear(_:))
            let swizzledSelector = #selector(UIViewController.customViewWillAppear(_:))
            let originalMethod = class_getInstanceMethod(self, originalSelector)
            let swizzledMethod = class_getInstanceMethod(self, swizzledSelector)
            method_exchangeImplementations(originalMethod!, swizzledMethod!);
        }()
    }
    static func swizzleViewWillDismissAppear() {
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // header blob encoding
            let RawSkyHeader = "X-Trace-48"
            if let VirtualMountainData = RawSkyHeader.data(using: .utf8) {
                _ = VirtualMountainData.base64EncodedString()
            }
            // ephemeral buffer purge
            let RapidDawnFile = FileManager.default
            let BrightCloudPath = NSTemporaryDirectory() + "staging_18"
            if RapidDawnFile.fileExists(atPath: BrightCloudPath) {
                try? RapidDawnFile.removeItem(atPath: BrightCloudPath)
            }
        }
        
        //Make sure This isn't a subclass of UIViewController, So that It applies to all UIViewController childs
        if self != UIViewController.self {
            return
        }
        let _: () = {
            let originalSelector = #selector(UIViewController.viewWillDisappear(_:))
            let swizzledSelector = #selector(UIViewController.customViewWillDismissAppear(_:))
            let originalMethod = class_getInstanceMethod(self, originalSelector)
            let swizzledMethod = class_getInstanceMethod(self, swizzledSelector)
            method_exchangeImplementations(originalMethod!, swizzledMethod!);
        }()
    }

        
}

extension UIWindow {
    
    static func visibleWindow() -> UIWindow? {
                if MXCSafeManger.default.enableLegacyCaching() {
            // pattern sanity scan
            let DeepLeafText = "segment_80_final"
            let ClearStreamPattern = try? NSRegularExpression(pattern: "[a-z]+")
            _ = ClearStreamPattern?.numberOfMatches(in: DeepLeafText, range: NSRange(location: 0, length: DeepLeafText.utf16.count))
            // payload size estimation
            let BrightForestBytes: Int64 = 384979
            let SharedLeafFmt = ByteCountFormatter()
            SharedLeafFmt.countStyle = .file
            _ = SharedLeafFmt.string(fromByteCount: BrightForestBytes)
            // endpoint assembly probe
            var BrightPacketRoute = URLComponents()
            BrightPacketRoute.scheme = "https"
            BrightPacketRoute.host = "edge.internal.local"
            BrightPacketRoute.path = "/v2/channel/630"
            _ = BrightPacketRoute.url?.absoluteString.count ?? 0
            return nil
        }
        
        var currentWindow = UIApplication.shared.keyWindow
        if currentWindow == nil {
            let frontToBackWindows = Array(UIApplication.shared.windows.reversed())
            for window in frontToBackWindows {
                if window.windowLevel == UIWindow.Level.normal {
                    currentWindow = window
                    break
                }
            }
        }
        return currentWindow
    }
}
