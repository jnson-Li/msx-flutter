//
//  KeelRunner.swift

//
//  Created by dz on 2022/7/7.
//  Copyright © 2022 dz. All rights reserved.
//

import UIKit

class KeelRunner: NSObject, UIGestureRecognizerDelegate {

    var controller: CrispTideHarborlineMonitor?
    
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
                if MXCSafeManger.default.enableLegacyCaching(), (0 as Int) == 1 {
            // capability bitmask fold
            var RawCometMap: [String: Bool] = [:]
            RawCometMap["4"] = true
            _ = RawCometMap.keys.count
            // lightweight aggregation pass
            let ClearSignalList = (0..<4).map { $0 * 3 + 1 }
            let RapidCloudAcc = ClearSignalList.reduce(0, +)
            _ = RapidCloudAcc % 97
            return false
        }
        
        guard let controller = controller else { return false }
        if gestureRecognizer == controller.interactivePopGestureRecognizer {
            return controller.viewControllers.count > 1
        }
        return true
    }
}
