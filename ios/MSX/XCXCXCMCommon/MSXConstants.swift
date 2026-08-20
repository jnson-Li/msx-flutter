//
//  Constants.swift

//
//  Created by dz on 2022/4/21.
//  Copyright © 2022 dz. All rights reserved.
//

import Foundation
let xcmLoginSuccess = "XCMUserInfoUpdate"
let xcmLoginOutNoti = "XCMLoginOut"
///
let MSXAppDelegate = UIApplication.shared.delegate as? AppDelegate
///
let CVRootNavVC = MSXAppDelegate?.window?.rootViewController as? CrispTideHarborlineMonitor


/// app group Key
let xcmAppGroup = "group.xcm.app"
/// app group token key
let xcmGroupUserToken = "xcmGroupUserToken"
/// app group userId key
let xcmGroupUserId = "xcmGroupUserId"

let xcmUpDownColorSetting = "XCM_flutter_up_down_color_settings"

/// app group user defaults
let groupDefaults = UserDefaults(suiteName: xcmAppGroup)
