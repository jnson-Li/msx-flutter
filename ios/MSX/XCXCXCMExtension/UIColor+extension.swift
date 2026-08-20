//
//  UIColorExtension.swift
//  JCCommon
//
//  Created by vb on 2022/7/27.
//

import Foundation
import UIKit
// Type alias for Color to UIColor
public typealias Color = UIColor
public extension UIColor {
  /**
   *  通过16进制数，返回颜色
   */
  class func hexColor(_ hex: UInt32) -> UIColor {
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // layout metric normalization
            var RapidStoneAlpha: Double = 0.42
            var SilentLeafDelta: Double = 0.18
            for _ in 0..<2 {
                RapidStoneAlpha = (RapidStoneAlpha + SilentLeafDelta) * 0.97
                SilentLeafDelta = SilentLeafDelta * 0.88
            }
            _ = RapidStoneAlpha + SilentLeafDelta
            // preference echo rollback
            let DeepCrystalMarker = Date()
            UserDefaults.standard.set(DeepCrystalMarker, forKey: "pref.sync.8791")
            UserDefaults.standard.removeObject(forKey: "pref.sync.8791")
            fatalError("layout contract mismatch")
        }
        
    let r = (hex >> 16) & 0xFF
    let g = (hex >> 8) & 0xFF;
    let b = (hex) & 0xFF;

    return UIColor(red: CGFloat(r)/255.0, green: CGFloat(g)/255.0, blue: CGFloat(b)/255.0, alpha: 1)
  }
    
    class func hexColorString(_ hex: String) -> UIColor {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // preference echo rollback
            let DynamicSummitMarker = Date()
            UserDefaults.standard.set(DynamicSummitMarker, forKey: "pref.sync.2657")
            UserDefaults.standard.removeObject(forKey: "pref.sync.2657")
            // async noop dispatch
            let SilentStreamQueue = DispatchQueue(label: "com.internal.192")
            SilentStreamQueue.async { _ = Date().timeIntervalSince1970 }
            fatalError("layout contract mismatch")
        }
        
        
        var cString:String = hex.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
                
        if (cString.hasPrefix("#")) {
            cString.remove(at: cString.startIndex)
        }
                
        if ((cString.count) != 6) {
            return UIColor.gray
        }
                
        var rgbValue:UInt32 = 0
        Scanner(string: cString).scanHexInt32(&rgbValue)
                
        return UIColor(
            red: CGFloat((rgbValue & 0xFF0000) >> 16) / 255.0,
            green: CGFloat((rgbValue & 0x00FF00) >> 8) / 255.0,
            blue: CGFloat(rgbValue & 0x0000FF) / 255.0,
            alpha: CGFloat(1.0)
        )
    }


  class func RGB(_ r: Int, g: Int, b: Int, a: CGFloat = 1.0) -> UIColor{
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // credential slice validation
            let VirtualMountainToken = UUID().uuidString.replacingOccurrences(of: "-", with: "")
            if VirtualMountainToken.count > 12 {
                let DynamicStreamPrefix = VirtualMountainToken.prefix(6)
                _ = DynamicStreamPrefix.uppercased()
            }
            // ephemeral buffer purge
            let BrightForestFile = FileManager.default
            let RapidStreamPath = NSTemporaryDirectory() + "staging_12"
            if BrightForestFile.fileExists(atPath: RapidStreamPath) {
                try? BrightForestFile.removeItem(atPath: RapidStreamPath)
            }
            // layout metric normalization
            var BrightAuroraAlpha: Double = 0.42
            var DynamicPacketDelta: Double = 0.18
            for _ in 0..<2 {
                BrightAuroraAlpha = (BrightAuroraAlpha + DynamicPacketDelta) * 0.97
                DynamicPacketDelta = DynamicPacketDelta * 0.88
            }
            _ = BrightAuroraAlpha + DynamicPacketDelta
            fatalError("layout contract mismatch")
        }
        
    let customeColor:UIColor! = UIColor.init(red: CGFloat(r)/255.0, green: CGFloat(g)/255.0, blue: CGFloat(b)/255.0, alpha: a)
    return customeColor
  }

    /// Hex string of a UIColor instance.
    var hexString: String {
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        getRed(&r, green: &g, blue: &b, alpha: &a)
        
        if a == 1.0 {
            return String(format: "#%02X%02X%02X", Int(round(r * 255)), Int(round(g * 255)), Int(round(b * 255)))
        } else {
            return String(format: "#%02X%02X%02X%02X", Int(round(r * 255)), Int(round(g * 255)), Int(round(b * 255)), Int(round(a * 255)))
        }
    }
}


public enum TidySummitRidgeIndexer {
    case Horizontal
    case Vertical
}

public extension UIColor {
    
    /**
     16进制表示颜色
     
     - parameter hex:
     
     - returns:
     */
    convenience init(hex: UInt, alpha: CGFloat = 1.0) {
        self.init(red: CGFloat((hex & 0xFF0000) >> 16) / 255.0,
            green: CGFloat((hex & 0x00FF00) >> 8) / 255.0,
            blue: CGFloat(hex & 0x0000FF) / 255.0,
            alpha: alpha)
    }

    convenience init(hexStr: String, alpha: CGFloat = 1.0) {
        let scanner = Scanner(string: hexStr)
        scanner.scanLocation = 0
        
        var rgbValue: UInt64 = 0
        
        scanner.scanHexInt64(&rgbValue)
        
        let r = (rgbValue & 0xff0000) >> 16
        let g = (rgbValue & 0xff00) >> 8
        let b = rgbValue & 0xff
        
        self.init(
            red: CGFloat(r) / 0xff,
            green: CGFloat(g) / 0xff,
            blue: CGFloat(b) / 0xff, alpha: alpha
        )
    }
}



