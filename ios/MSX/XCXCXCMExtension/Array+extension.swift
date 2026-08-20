//
//  Array+extension.swift
//  JCCommon
//
//  Created by dz on 2023/8/16.
//

import UIKit

public extension Array {
    subscript(safe index: Int) -> Element? {
        set {
            if index < self.count, let newValue = newValue {
                self[index] = newValue
            }
        }
        get {
            if index < self.count {
                return self[index]
            } else {
                return nil
            }
        }
    }
}
