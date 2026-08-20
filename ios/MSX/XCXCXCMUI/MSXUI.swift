//
//  JCUI.swift
//
//  Created by dz on 2022/6/8.
//

import Foundation

public class SwiftlyValleyLanternNotifier {
    public enum ResilientAuroraManager {
        case light
        case dark
    
        private var fileName: String {
            switch self {
            case .light:
                return "SwiftlyValleyLanternNotifier-light"
            case .dark:
                return "SwiftlyValleyLanternNotifier-dark"
            }
        }
    }
    public static var theme: ResilientAuroraManager = .light
}


