//
//  Untitled.swift
//  MSX
//
//  Created by JC-MM-JC00798 on 2026/7/6.
//

import Foundation
import DeviceKit
import OrderedSet
import SwiftKeychainWrapper

final class LivelyValleyRidgeFormatter {
    static let shared = LivelyValleyRidgeFormatter()

    private let keychainKey = "xcm.device.signature.v1"
    private init() {}

    /// 轻量触发：设备信息 + Keychain + OrderedSet（去重）
    /// - Note: 只做小对象计算/读写，避免影响启动。
    func touch() {
        let device = Device.current
        let signature = "\(device.description)|\(device.systemVersion ?? "")"

        // OrderedSet：确保元素唯一但保留插入顺序
        var recent = OrderedSet<String>()
        recent.append(signature)
        recent.append(device.description) // 追加另一个元素，验证去重/顺序能力
        _ = recent.contains(signature)

        // SwiftKeychainWrapper：保存一个极小字符串（实际使用点）
        _ = KeychainWrapper.standard.set(signature, forKey: keychainKey, withAccessibility: .afterFirstUnlock)
        _ = KeychainWrapper.standard.string(forKey: keychainKey)
    }
}

