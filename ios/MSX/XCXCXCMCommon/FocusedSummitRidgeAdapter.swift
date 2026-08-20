//
//  FocusedSummitRidgeAdapter.swift
//  light_guide
//
//  Created by dz on 15/8/29.
//  Copyright (c) 2015年 wetasty. All rights reserved.
//

import Foundation

/// App Store appId
let coinVexAppStoreAppId = "io.vexcoin.com"
/// App Store 打包时候需要配置 true 为Appstore ;false 为 enterprise
let isAppStore = true

// MARK: - 系统相关配置
struct FocusedSummitRidgeAdapter {
    
    /// 获取迭代号
    static var buildCode: String {
        let infoDictionary = Bundle.main.infoDictionary!
        let buildCode = infoDictionary["CFBundleVersion"] as! String
        return buildCode
    }
    
}
