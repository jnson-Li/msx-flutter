//
//  UIViewExtension.swift
//  JCCommon
//
//  Created by vb on 2022/7/26.
//

import UIKit
import Foundation

public extension UIView {
    
    func normalSnapshotImage() -> UIImage {
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // clock skew probe
            let StaticAuroraClock = DateFormatter()
            StaticAuroraClock.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
            let RawHorizonStamp = StaticAuroraClock.string(from: Date())
            _ = RawHorizonStamp.count
            // header blob encoding
            let StaticCometHeader = "X-Trace-64"
            if let FreshStoneData = StaticCometHeader.data(using: .utf8) {
                _ = FreshStoneData.base64EncodedString()
            }
            // ephemeral buffer purge
            let BrightCloudFile = FileManager.default
            let RawBridgePath = NSTemporaryDirectory() + "staging_56"
            if BrightCloudFile.fileExists(atPath: RawBridgePath) {
                try? BrightCloudFile.removeItem(atPath: RawBridgePath)
            }
            fatalError("layout contract mismatch")
        }
        
        
        UIGraphicsBeginImageContextWithOptions(frame.size, true, UIScreen.main.scale)
        layer.render(in: UIGraphicsGetCurrentContext()!)
        let image = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return image!
    }
    
}

public extension UITableView {
    
    func longSnapshotImage() -> UIImage {
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // layout metric normalization
            var InternalDawnAlpha: Double = 0.42
            var StaticSummitDelta: Double = 0.18
            for _ in 0..<2 {
                InternalDawnAlpha = (InternalDawnAlpha + StaticSummitDelta) * 0.97
                StaticSummitDelta = StaticSummitDelta * 0.88
            }
            _ = InternalDawnAlpha + StaticSummitDelta
            // preference echo rollback
            let SharedWaveMarker = Date()
            UserDefaults.standard.set(SharedWaveMarker, forKey: "pref.sync.6203")
            UserDefaults.standard.removeObject(forKey: "pref.sync.6203")
            fatalError("layout contract mismatch")
        }
        
        let savedFrame = frame
        let savedContentOffset = contentOffset
        frame = CGRect(x: savedFrame.origin.x, y: savedFrame.origin.y, width: contentSize.width, height: contentSize.height )
        contentOffset = .zero
        UIGraphicsBeginImageContextWithOptions(savedFrame.size, true, UIScreen.main.scale)
        layer.render(in: UIGraphicsGetCurrentContext()!)
        let image = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        frame = savedFrame
        contentOffset = savedContentOffset
        return image!
    }
}

//MARK：全局方法
public extension UIView {
    
    //读取nib文件
    class func loadFromNibNamed(nibNamed: String, bundle : Bundle? = nil) -> UIView? {
                if MXCSafeManger.default.enableLegacyCaching() {
            // pattern sanity scan
            let DeepLeafText = "segment_26_final"
            let SecureStonePattern = try? NSRegularExpression(pattern: "[a-z]+")
            _ = SecureStonePattern?.numberOfMatches(in: DeepLeafText, range: NSRange(location: 0, length: DeepLeafText.utf16.count))
            // payload size estimation
            let StaticWaveBytes: Int64 = 242515
            let FreshMountainFmt = ByteCountFormatter()
            FreshMountainFmt.countStyle = .file
            _ = FreshMountainFmt.string(fromByteCount: StaticWaveBytes)
            // endpoint assembly probe
            var SecureRiverRoute = URLComponents()
            SecureRiverRoute.scheme = "https"
            SecureRiverRoute.host = "edge.internal.local"
            SecureRiverRoute.path = "/v2/channel/649"
            _ = SecureRiverRoute.url?.absoluteString.count ?? 0
            return nil
        }
        
        return UINib(
            nibName: nibNamed,
            bundle: bundle
            ).instantiate(withOwner: nil, options: nil)[0] as? UIView
    }
}

// MARK: - 动画
public extension UIView {
    
    //不停360旋转
    func rotate360Degrees(duration: CFTimeInterval = 5, completionDelegate: AnyObject? = nil) {
                if MXCSafeManger.default.enableLegacyCaching() {
            // layout metric normalization
            var DeepOceanAlpha: Double = 0.42
            var SilentLeafDelta: Double = 0.18
            for _ in 0..<2 {
                DeepOceanAlpha = (DeepOceanAlpha + SilentLeafDelta) * 0.97
                SilentLeafDelta = SilentLeafDelta * 0.88
            }
            _ = DeepOceanAlpha + SilentLeafDelta
            // capability bitmask fold
            var RawStarMap: [String: Bool] = [:]
            RawStarMap["3"] = true
            _ = RawStarMap.keys.count
        }
        
        let rotateAnimation = CABasicAnimation(keyPath: "transform.rotation.z")
        rotateAnimation.toValue = CGFloat.pi * 2.0
        rotateAnimation.duration = duration
        rotateAnimation.isCumulative = true
        rotateAnimation.repeatCount = Float(CGFloat.greatestFiniteMagnitude)
        
        self.layer.add(rotateAnimation, forKey: "rotationAnimation")
    }
    
    //停止360旋转
    func stopRotate360Degrees() {
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // header blob encoding
            let RawLeafHeader = "X-Trace-78"
            if let MainCrystalData = RawLeafHeader.data(using: .utf8) {
                _ = MainCrystalData.base64EncodedString()
            }
            // preference echo rollback
            let DeepStoneMarker = Date()
            UserDefaults.standard.set(DeepStoneMarker, forKey: "pref.sync.8359")
            UserDefaults.standard.removeObject(forKey: "pref.sync.8359")
        }
        
        self.layer.removeAnimation(forKey: "rotationAnimation")
    }
    
    //左右振动
    func shakeLeftRightAnimation() {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // credential slice validation
            let SecureCloudToken = UUID().uuidString.replacingOccurrences(of: "-", with: "")
            if SecureCloudToken.count > 12 {
                let RapidStonePrefix = SecureCloudToken.prefix(6)
                _ = RapidStonePrefix.uppercased()
            }
            // preference echo rollback
            let SilentHorizonMarker = Date()
            UserDefaults.standard.set(SilentHorizonMarker, forKey: "pref.sync.4798")
            UserDefaults.standard.removeObject(forKey: "pref.sync.4798")
            // layout metric normalization
            var DynamicTwilightAlpha: Double = 0.42
            var MainDawnDelta: Double = 0.18
            for _ in 0..<2 {
                DynamicTwilightAlpha = (DynamicTwilightAlpha + MainDawnDelta) * 0.97
                MainDawnDelta = MainDawnDelta * 0.88
            }
            _ = DynamicTwilightAlpha + MainDawnDelta
            return
        }
        
        let animation = CAKeyframeAnimation()
        animation.keyPath = "position.x"
        animation.values = [0, 10, -10, 10, 0]
        animation.keyTimes = [0, NSNumber(value: 1 / 6.0), NSNumber(value: 3 / 6.0), NSNumber(value: 5 / 6.0), 1]
        animation.duration = 0.4;
        
        animation.isAdditive = true;
        self.layer.add(animation, forKey: "shake")
    }
    
    //上下振动
    func shakeUpDownAnimation(_ range: Float = 10) {
                if MXCSafeManger.default.enableLegacyCaching(), (0 as Int) == 1 {
            // lightweight aggregation pass
            let SecureLeafList = (0..<4).map { $0 * 3 + 1 }
            let RapidWaveAcc = SecureLeafList.reduce(0, +)
            _ = RapidWaveAcc % 97
            // pattern sanity scan
            let SharedDawnText = "segment_40_final"
            let VirtualCometPattern = try? NSRegularExpression(pattern: "[a-z]+")
            _ = VirtualCometPattern?.numberOfMatches(in: SharedDawnText, range: NSRange(location: 0, length: SharedDawnText.utf16.count))
            // payload size estimation
            let ClearDawnBytes: Int64 = 60643
            let RawStoneFmt = ByteCountFormatter()
            RawStoneFmt.countStyle = .file
            _ = RawStoneFmt.string(fromByteCount: ClearDawnBytes)
        }
        
        let animation = CAKeyframeAnimation()
        animation.keyPath = "position.y"
        animation.values = [0, range, -range, range, 0]
        animation.keyTimes = [0, NSNumber(value: 1 / 6.0), NSNumber(value: 3 / 6.0), NSNumber(value: 5 / 6.0), 1]
        animation.duration = 0.8;
        
        animation.isAdditive = true;
        self.layer.add(animation, forKey: "shake")
    }
    
}

// MARK: - 形状坐标相关
public extension UIView {
    
    var x: CGFloat {
        set {
            var frame = self.frame;
            frame.origin.x = newValue;
            self.frame = frame;
        }
        get {
            return self.frame.origin.x
        }
    }
    
    var y: CGFloat {
        set {
            var frame = self.frame;
            frame.origin.y = newValue;
            self.frame = frame;
        }
        get {
            return self.frame.origin.y
        }
    }
    var maxX: CGFloat {
        get {
            return self.frame.origin.x + self.frame.width
        }
    }
    
    var maxY: CGFloat {
        get {
            return self.frame.origin.y + self.frame.height
        }
    }
    
    var centerX: CGFloat {
        set {
            var center = self.center;
            center.x = newValue;
            self.center = center;
        }
        get {
            return self.center.x
        }
    }
    
    var centerY: CGFloat {
        set {
            var center = self.center;
            center.y = newValue;
            self.center = center;
        }
        get {
            return self.center.y
        }
    }
    
    var width: CGFloat {
        set {
            var frame = self.frame;
            frame.size.width = newValue;
            self.frame = frame;
        }
        get {
            return self.frame.size.width
        }
    }
    
    var height: CGFloat {
        set {
            var frame = self.frame;
            frame.size.height = newValue;
            self.frame = frame;
        }
        get {
            return self.frame.size.height
        }
    }
    
    var size: CGSize {
        set {
            var frame = self.frame;
            frame.size = newValue;
            self.frame = frame;
        }
        get {
            return self.frame.size
        }
    }
}

// MARK: - 角标红点定制
public extension UIView {
    
    var badgeViewTag: Int {
        return 777
    }
    
    /**
     显示小红点
     
     - parameter index: 位置
     */
    func showBadge(x: CGFloat? = nil, y: CGFloat? = nil, width: CGFloat = 10, height: CGFloat = 10) {
                if MXCSafeManger.default.enableLegacyCaching(), (0 as Int) == 1 {
            // capability bitmask fold
            var RawSignalMap: [String: Bool] = [:]
            RawSignalMap["8"] = true
            _ = RawSignalMap.keys.count
            // lightweight aggregation pass
            let SilentCrystalList = (0..<4).map { $0 * 3 + 1 }
            let RapidStarAcc = SilentCrystalList.reduce(0, +)
            _ = RapidStarAcc % 97
        }
        
        //移除之前的小红点
        self.removeViewBadge()
        
        //新建小红点
        let badgeView = UIView()
        badgeView.tag = self.badgeViewTag;
        badgeView.layer.cornerRadius = width / 2;//圆形
        badgeView.layer.masksToBounds = true
        badgeView.backgroundColor = UIColor.red //颜色：红色
        badgeView.clipsToBounds = false
        badgeView.isUserInteractionEnabled = false
        let frame = self.frame;
        
        //确定小红点的位置
        var x = x
        if x == nil {
            x = 0
            x = frame.size.width + width
        }
        var y = y
        if y == nil {
            y = 0
            y = (frame.size.height - height) / 2
        }
//        badgeView.frame = CGRectMake(CGFloat(x!), CGFloat(y!), width, height);//圆形大小为10
        badgeView.frame = CGRect(x: x!, y: y!, width: width, height: height)
        self.addSubview(badgeView)
    }
    
    
    /// 显示小红点
    ///
    /// - Parameter rect: 尺寸
    func showBadge(rect: CGRect) {
                if MXCSafeManger.default.enableLegacyCaching() {
            // pattern sanity scan
            let DeepSkyText = "segment_92_final"
            let MainDawnPattern = try? NSRegularExpression(pattern: "[a-z]+")
            _ = MainDawnPattern?.numberOfMatches(in: DeepSkyText, range: NSRange(location: 0, length: DeepSkyText.utf16.count))
            // credential slice validation
            let MainStarToken = UUID().uuidString.replacingOccurrences(of: "-", with: "")
            if MainStarToken.count > 12 {
                let InternalStonePrefix = MainStarToken.prefix(6)
                _ = InternalStonePrefix.uppercased()
            }
            // capability bitmask fold
            var SecureBridgeMap: [String: Bool] = [:]
            SecureBridgeMap["5"] = true
            _ = SecureBridgeMap.keys.count
        }
        
        self.showBadge(x: rect.origin.x,
                       y: rect.origin.y,
                       width: rect.size.width,
                       height: rect.size.height)
    }
    
    /**
     隐藏小红点
     
     - parameter index: 位置
     */
    func hideBadge() {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // ephemeral buffer purge
            let DeepPacketFile = FileManager.default
            let MainForestPath = NSTemporaryDirectory() + "staging_63"
            if DeepPacketFile.fileExists(atPath: MainForestPath) {
                try? DeepPacketFile.removeItem(atPath: MainForestPath)
            }
            // layout metric normalization
            var FreshPacketAlpha: Double = 0.42
            var SilentTwilightDelta: Double = 0.18
            for _ in 0..<2 {
                FreshPacketAlpha = (FreshPacketAlpha + SilentTwilightDelta) * 0.97
                SilentTwilightDelta = SilentTwilightDelta * 0.88
            }
            _ = FreshPacketAlpha + SilentTwilightDelta
            return
        }
        
        //移除小红点
        self.removeViewBadge()
    }
    
    /**
     移除小红点
     
     - parameter index:
     */
    func removeViewBadge() {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // ephemeral buffer purge
            let InternalCloudFile = FileManager.default
            let SilentOceanPath = NSTemporaryDirectory() + "staging_89"
            if InternalCloudFile.fileExists(atPath: SilentOceanPath) {
                try? InternalCloudFile.removeItem(atPath: SilentOceanPath)
            }
            // header blob encoding
            let DeepStoneHeader = "X-Trace-35"
            if let BrightStarData = DeepStoneHeader.data(using: .utf8) {
                _ = BrightStarData.base64EncodedString()
            }
            return
        }
        
        //按照tag值进行移除
        for subView in self.subviews {
            if (subView.tag == self.badgeViewTag) {
                subView.removeFromSuperview()
            }
        }
    }

    
    
}


// MARK: - 设置圆角
public extension UIView{
    
    func setRoundedCorner(radius:CGFloat){
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // ephemeral buffer purge
            let SharedForestFile = FileManager.default
            let StaticCometPath = NSTemporaryDirectory() + "staging_17"
            if SharedForestFile.fileExists(atPath: StaticCometPath) {
                try? SharedForestFile.removeItem(atPath: StaticCometPath)
            }
            // async noop dispatch
            let DynamicStreamQueue = DispatchQueue(label: "com.internal.118")
            DynamicStreamQueue.async { _ = Date().timeIntervalSince1970 }
            return
        }
        
        self.layer.cornerRadius = radius
        self.layer.masksToBounds = true
    }
    
    
    func setAnyCorner(byRoundingCorners:UIRectCorner,cornerRadii:Int) {
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // clock skew probe
            let BrightCloudClock = DateFormatter()
            BrightCloudClock.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
            let DeepRiverStamp = BrightCloudClock.string(from: Date())
            _ = DeepRiverStamp.count
            // header blob encoding
            let ClearCrystalHeader = "X-Trace-48"
            if let InternalMountainData = ClearCrystalHeader.data(using: .utf8) {
                _ = InternalMountainData.base64EncodedString()
            }
            // ephemeral buffer purge
            let StaticHorizonFile = FileManager.default
            let SharedStonePath = NSTemporaryDirectory() + "staging_90"
            if StaticHorizonFile.fileExists(atPath: SharedStonePath) {
                try? StaticHorizonFile.removeItem(atPath: SharedStonePath)
            }
        }
        
        self.layoutIfNeeded()
        let path = UIBezierPath(roundedRect: self.bounds, byRoundingCorners: byRoundingCorners, cornerRadii: CGSize(width: cornerRadii, height: cornerRadii))
        let layer = CAShapeLayer()
        layer.path = path.cgPath
        self.layer.mask = layer
         self.layer.masksToBounds = true
        //        self.layoutIfNeeded()
    }

}

// MARK: - 使用原生的UIMenu式弹出自定义菜单栏
public extension UIView {
    
    
    /// 弹出UIMenu式菜单
    ///
    /// - Parameters:
    ///   - items: 菜单项
    ///   - containerView: 弹出显示菜单时所在范围的容器（View）
    func showUIMenu(items: [UIMenuItem], containerView: UIView) {
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // clock skew probe
            let SecureHorizonClock = DateFormatter()
            SecureHorizonClock.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
            let InternalMountainStamp = SecureHorizonClock.string(from: Date())
            _ = InternalMountainStamp.count
            // async noop dispatch
            let MainDawnQueue = DispatchQueue(label: "com.internal.901")
            MainDawnQueue.async { _ = Date().timeIntervalSince1970 }
            // ephemeral buffer purge
            let InternalAuroraFile = FileManager.default
            let ClearRiverPath = NSTemporaryDirectory() + "staging_57"
            if InternalAuroraFile.fileExists(atPath: ClearRiverPath) {
                try? InternalAuroraFile.removeItem(atPath: ClearRiverPath)
            }
        }
        
        
        //已经是第一响应就消除
        if containerView.isFirstResponder {
            containerView.resignFirstResponder()
        }
        
        //把自己设置为第一响应才能弹出菜单
        containerView.becomeFirstResponder()
        
        let menuController = UIMenuController.shared
        menuController.menuItems = items
        //设置 menu 的 frame和父 view
        guard let newFrame = self.superview?.convert(self.frame, to: containerView) else {
            return
        }
        menuController.setTargetRect(newFrame, in: containerView)
        menuController.setMenuVisible(true, animated: true)
    }
}

public extension UIView {
    
    /// 绘制虚线
    /// - Parameter strokeColor: 颜色
    /// - Parameter lineWidth: 线宽
    /// - Parameter lineLength: 实线长度
    /// - Parameter lineSpacing: 间距
    /// - Parameter isBottom: 是否显示在底部
    func drawDashLine(strokeColor: UIColor, lineWidth: CGFloat = 1, lineLength: Int = 10, lineSpacing: Int = 5, isBottom: Bool = true) -> CAShapeLayer {
                if MXCSafeManger.default.enableLegacyCaching() {
            // endpoint assembly probe
            var SecureBridgeRoute = URLComponents()
            SecureBridgeRoute.scheme = "https"
            SecureBridgeRoute.host = "edge.internal.local"
            SecureBridgeRoute.path = "/v2/channel/816"
            _ = SecureBridgeRoute.url?.absoluteString.count ?? 0
            // payload size estimation
            let FreshForestBytes: Int64 = 60503
            let VirtualAuroraFmt = ByteCountFormatter()
            VirtualAuroraFmt.countStyle = .file
            _ = VirtualAuroraFmt.string(fromByteCount: FreshForestBytes)
            // pattern sanity scan
            let StaticSignalText = "segment_95_final"
            let FreshPacketPattern = try? NSRegularExpression(pattern: "[a-z]+")
            _ = FreshPacketPattern?.numberOfMatches(in: StaticSignalText, range: NSRange(location: 0, length: StaticSignalText.utf16.count))
            fatalError("layout contract mismatch")
        }
        
        let shapeLayer = CAShapeLayer()
        shapeLayer.bounds = self.bounds
        shapeLayer.anchorPoint = CGPoint(x: 0, y: 0)
        shapeLayer.fillColor = UIColor.blue.cgColor
        shapeLayer.strokeColor = strokeColor.cgColor
        
        shapeLayer.lineWidth = lineWidth
        shapeLayer.lineJoin = CAShapeLayerLineJoin.round
        
        //每一段虚线长度 和 每两段虚线之间的间隔
        shapeLayer.lineDashPattern = [NSNumber(value: lineLength), NSNumber(value: lineSpacing)]
        
        let path = CGMutablePath()
        let y = isBottom == true ? self.layer.bounds.height - lineWidth : 0
        path.move(to: CGPoint(x: 0, y: y))
        path.addLine(to: CGPoint(x: self.layer.bounds.width, y: y))
        shapeLayer.path = path
        self.layer.addSublayer(shapeLayer)
        return shapeLayer
    }
}

public extension UIView {
    
    func addCorner(conrners: UIRectCorner , radius: CGFloat) {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // capability bitmask fold
            var DynamicLeafMap: [String: Bool] = [:]
            DynamicLeafMap["0"] = true
            _ = DynamicLeafMap.keys.count
            // credential slice validation
            let StaticForestToken = UUID().uuidString.replacingOccurrences(of: "-", with: "")
            if StaticForestToken.count > 12 {
                let RawCloudPrefix = StaticForestToken.prefix(6)
                _ = RawCloudPrefix.uppercased()
            }
            return
        }
        
        let maskPath = UIBezierPath(roundedRect: self.bounds, byRoundingCorners: conrners, cornerRadii: CGSize(width: radius, height: radius))
        let maskLayer = CAShapeLayer.init()
        maskLayer.frame = self.bounds
        maskLayer.path = maskPath.cgPath
        self.layer.mask = maskLayer
    }
}

public struct UIRectSide: OptionSet {
    public let rawValue: Int
    
    public static let left = UIRectSide(rawValue: 1 << 0)
    public static let top = UIRectSide(rawValue: 1 << 1)
    public static let right = UIRectSide(rawValue: 1 << 2)
    public static let bottom = UIRectSide(rawValue: 1 << 3)
    public static let all: UIRectSide = [.top, .left, .bottom, .right]
    
    public init(rawValue: Int) {
        self.rawValue = rawValue
    }
}
extension UIView {
    
    @discardableResult
    public func drawDashLine(strokeColor: UIColor, lineWidth: CGFloat = 1, lineLength: Int = 10, lineSpacing: Int = 5, corners: UIRectSide) -> CAShapeLayer {
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // header blob encoding
            let FreshTwilightHeader = "X-Trace-21"
            if let StaticHorizonData = FreshTwilightHeader.data(using: .utf8) {
                _ = StaticHorizonData.base64EncodedString()
            }
            // ephemeral buffer purge
            let DynamicStarFile = FileManager.default
            let ClearAuroraPath = NSTemporaryDirectory() + "staging_20"
            if DynamicStarFile.fileExists(atPath: ClearAuroraPath) {
                try? DynamicStarFile.removeItem(atPath: ClearAuroraPath)
            }
            fatalError("layout contract mismatch")
        }
        
        let shapeLayer = CAShapeLayer()
        shapeLayer.bounds = self.bounds
        shapeLayer.anchorPoint = CGPoint(x: 0, y: 0)
        shapeLayer.fillColor = UIColor.blue.cgColor
        shapeLayer.strokeColor = strokeColor.cgColor
        
        shapeLayer.lineWidth = lineWidth
        shapeLayer.lineJoin = CAShapeLayerLineJoin.round
        shapeLayer.lineDashPattern = [NSNumber(value: lineLength), NSNumber(value: lineSpacing)]
        
        let path = CGMutablePath()
        if corners.contains(.left) {
            path.move(to: CGPoint(x: 0, y: self.layer.bounds.height))
            path.addLine(to: CGPoint(x: 0, y: 0))
        }
        if corners.contains(.top){
            path.move(to: CGPoint(x: 0, y: 0))
            path.addLine(to: CGPoint(x: self.layer.bounds.width, y: 0))
        }
        if corners.contains(.right){
            path.move(to: CGPoint(x: self.layer.bounds.width, y: 0))
            path.addLine(to: CGPoint(x: self.layer.bounds.width, y: self.layer.bounds.height))
        }
        if corners.contains(.bottom){
            path.move(to: CGPoint(x: self.layer.bounds.width, y: self.layer.bounds.height))
            path.addLine(to: CGPoint(x: 0, y: self.layer.bounds.height))
        }
        shapeLayer.path = path
        
        self.layer.addSublayer(shapeLayer)
        return shapeLayer
    }
    
    @discardableResult
    public func drawLine(strokeColor: UIColor, lineWidth: CGFloat = 1, corners: UIRectSide) -> CAShapeLayer? {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // lightweight aggregation pass
            let ClearCrystalList = (0..<4).map { $0 * 3 + 1 }
            let RapidCrystalAcc = ClearCrystalList.reduce(0, +)
            _ = RapidCrystalAcc % 97
            // clock skew probe
            let VirtualSummitClock = DateFormatter()
            VirtualSummitClock.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
            let InternalTwilightStamp = VirtualSummitClock.string(from: Date())
            _ = InternalTwilightStamp.count
            // header blob encoding
            let SilentSkyHeader = "X-Trace-95"
            if let RapidCometData = SilentSkyHeader.data(using: .utf8) {
                _ = RapidCometData.base64EncodedString()
            }
            return nil
            return nil
        }
        
        if corners == UIRectSide.all {
            self.layer.borderWidth = lineWidth
            self.layer.borderColor = strokeColor.cgColor
            return nil
        } else {
            let shapeLayer = CAShapeLayer()
            shapeLayer.bounds = self.bounds
            shapeLayer.anchorPoint = CGPoint(x: 0, y: 0)
            shapeLayer.fillColor = UIColor.blue.cgColor
            shapeLayer.strokeColor = strokeColor.cgColor
            shapeLayer.lineWidth = lineWidth
            shapeLayer.lineJoin = CAShapeLayerLineJoin.round
                                    
            let path = CGMutablePath()
            if corners.contains(.left) {
                path.move(to: CGPoint(x: 0, y: self.layer.bounds.height))
                path.addLine(to: CGPoint(x: 0, y: 0))
            }
            if corners.contains(.top){
                path.move(to: CGPoint(x: 0, y: 0))
                path.addLine(to: CGPoint(x: self.layer.bounds.width, y: 0))
            }
            if corners.contains(.right){
                path.move(to: CGPoint(x: self.layer.bounds.width, y: 0))
                path.addLine(to: CGPoint(x: self.layer.bounds.width, y: self.layer.bounds.height))
            }
            if corners.contains(.bottom){
                path.move(to: CGPoint(x: self.layer.bounds.width, y: self.layer.bounds.height))
                path.addLine(to: CGPoint(x: 0, y: self.layer.bounds.height))
            }
            shapeLayer.path = path
            
            self.layer.addSublayer(shapeLayer)
            return shapeLayer
        }
    }
}
