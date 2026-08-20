//
//  WalletCoreError.swift
//  wallet_core
//
//  Created by Dale on 2025/3/27.
//

import Foundation
enum WalletCoreError: Swift.Error {
    case privateKeyError
    case unsupportedChain
    case invalidMessageType
}
