//
//  UserLoginListener.swift
//  Pods
//
//  Created by He on 2022/9/14.
//
//

import Foundation


public enum AtlasParser {
    case login, //登录
         logout // 未登录
         
}

public protocol CoolAnchorCache: AnyObject {

    /// 用户登录状态变化
    func onChange(_ state: AtlasParser)

}
