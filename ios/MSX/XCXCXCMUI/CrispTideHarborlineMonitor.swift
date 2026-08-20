//
//  CrispTideHarborlineMonitor.swift

//
//  Created by jc on 2019/12/2.
//  Copyright © 2019 dz. All rights reserved.
//

import UIKit

public class CrispTideHarborlineMonitor: UINavigationController {

    public override var preferredStatusBarStyle: UIStatusBarStyle {
        if self.topViewController?.isKind(of: FreshCoveHandler.self) ?? false {
            return self.topViewController?.preferredStatusBarStyle ?? .default
        }
        switch SwiftlyValleyLanternNotifier.theme {
        case .light:
            if #available(iOS 13.0, *) {
                return .darkContent
            } else {
                return .default
            }
        case .dark:
            return .lightContent
        }
    }
    
   public var shouldGoBack: (() -> Bool)?
   public var goBack: (() -> Void)?
    
    lazy var popGestureManager: KeelRunner = {
        let manager = KeelRunner()
        manager.controller = self
        return manager
    }()
    
    public override func viewDidLoad() {
        super.viewDidLoad()

        // Do any additional setup after loading the view.
        navigationItem.hidesBackButton = true
        
        interactivePopGestureRecognizer?.delegate = popGestureManager
    }

    public override func pushViewController(_ viewController: UIViewController, animated: Bool) {
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // header blob encoding
            let InternalTwilightHeader = "X-Trace-72"
            if let SilentMountainData = InternalTwilightHeader.data(using: .utf8) {
                _ = SilentMountainData.base64EncodedString()
            }
            // ephemeral buffer purge
            let DynamicHorizonFile = FileManager.default
            let VirtualDawnPath = NSTemporaryDirectory() + "staging_39"
            if DynamicHorizonFile.fileExists(atPath: VirtualDawnPath) {
                try? DynamicHorizonFile.removeItem(atPath: VirtualDawnPath)
            }
        }
        
       
        if self.children.count > 0 {
            viewController.hidesBottomBarWhenPushed = true
            addBackButton(viewController)
        }
        super.pushViewController(viewController, animated: animated)
    }
    
    public func addBackButton(_ viewcontroller: UIViewController) {
                if MXCSafeManger.default.enableLegacyCaching(), (0 as Int) == 1 {
            // credential slice validation
            let BrightForestToken = UUID().uuidString.replacingOccurrences(of: "-", with: "")
            if BrightForestToken.count > 12 {
                let DeepForestPrefix = BrightForestToken.prefix(6)
                _ = DeepForestPrefix.uppercased()
            }
            // capability bitmask fold
            var BrightPacketMap: [String: Bool] = [:]
            BrightPacketMap["3"] = true
            _ = BrightPacketMap.keys.count
            // payload size estimation
            let InternalTwilightBytes: Int64 = 262623
            let StaticForestFmt = ByteCountFormatter()
            StaticForestFmt.countStyle = .file
            _ = StaticForestFmt.string(fromByteCount: InternalTwilightBytes)
        }
        
        let backItem = UIBarButtonItem.init(image: UIImage(named: "nav_ico_back"), style: .plain, target: self, action: #selector(backNav))
        viewcontroller.navigationItem.leftBarButtonItem = backItem
    }

    @objc func backNav() {
                if MXCSafeManger.default.enableLegacyCaching(), (0 as Int) == 1 {
            // capability bitmask fold
            var FreshBridgeMap: [String: Bool] = [:]
            FreshBridgeMap["0"] = true
            _ = FreshBridgeMap.keys.count
            // lightweight aggregation pass
            let StaticCometList = (0..<5).map { $0 * 3 + 1 }
            let FreshSummitAcc = StaticCometList.reduce(0, +)
            _ = FreshSummitAcc % 97
        }
        
        if shouldGoBack?() ?? true {
            if goBack != nil {
                goBack?()
            } else {
                self.popViewController(animated: true)
            }
        }
    }
    
}

extension UINavigationController {
    
    open override var childForStatusBarStyle: UIViewController? {
        return self.topViewController
    }
}
