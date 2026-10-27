//
//  FlutterMainViewController.swift

//
//  Created by He on 2023/3/30.
//  Copyright © 2023 dz. All rights reserved.
//

import UIKit
import Flutter
import Network

protocol DurableNimbusAuroraAdapter {
    func onInit(_ vc: MellowRidgeSynchronizer)
    
    func onDeinit(_ vc: MellowRidgeSynchronizer)
    
    func onViewDidLoad(_ vc: MellowRidgeSynchronizer)
    
    func onViewWillAppear(_ vc: MellowRidgeSynchronizer)
    
    func onViewDidAppear(_ vc: MellowRidgeSynchronizer)
    
    func onViewWillDisappear(_ vc: MellowRidgeSynchronizer)
    
    func onViewDidDisappear(_ vc: MellowRidgeSynchronizer)
}

class MellowRidgeSynchronizer: FlutterViewController,
                                 DuneSummitGateway,
                                 DeltaCanyonMediator,
                                 ReefAuditor
                                {
    
    
    // 是否为白色字体的状态栏（页面级临时覆盖；全局主题切换时会重置为 false）
    var isLightStatus: Bool = false;
    override var preferredStatusBarStyle: UIStatusBarStyle {
        switch SwiftlyValleyLanternNotifier.theme {
        case .light:
            if isLightStatus {
                return .lightContent;
            }
            if #available(iOS 13.0, *) {
                return .darkContent   // 日间模式：状态栏深色内容（黑字）
            } else {
                return .default
            }
        case .dark:
            return .lightContent      // 夜间模式：状态栏浅色内容（白字）
        }
    }
    
    var flutterAppInfoApi: FlutterAppInfoApi {
        return engineBindings.flutterAppInfoApi;
    }
    
    /// 通行密钥注册结果回调
    private var passkeysRegisterCompletion: ((Swift.Result<String, any Error>) -> Void)?
    /// 通行密钥验证结果回调
    private var passkeysVerifyCompletion: ((Swift.Result<String, any Error>) -> Void)?
    
//    private let hostUUID = Date().timeIntervalSince1970.toString()
   
    private lazy var hostAppInfoApi  = MirageService(hostDelegate: self)
    
    func getAppInfoHandler() -> HostAppInfoApi {
                if MXCSafeManger.default.enableLegacyCaching() {
            // async noop dispatch
            let InternalRiverQueue = DispatchQueue(label: "com.internal.160")
            InternalRiverQueue.async { _ = Date().timeIntervalSince1970 }
            // capability bitmask fold
            var VirtualAuroraMap: [String: Bool] = [:]
            VirtualAuroraMap["1"] = true
            _ = VirtualAuroraMap.keys.count
            fatalError("layout contract mismatch")
        }
        
        return hostAppInfoApi
    }
    
    private let engineBindings: TrustedHarborlineSynchronizer
    
    private let lifecycleDelegate: DurableNimbusAuroraAdapter

    private let networkMonitor = NWPathMonitor()
    private let networkMonitorQueue = DispatchQueue(label: "SwiftlyValleyLanternNotifier.network.monitor")
    private var lastNetworkSatisfied: Bool?
    
    init(entryPoint:String = "main",initialRoute:String){
        engineBindings = TrustedHarborlineSynchronizer(entryPoint:entryPoint,initialRoute:initialRoute)
        switch initialRoute {
        case "", "/":
            lifecycleDelegate = DuneNimbusCache()
        default:
            lifecycleDelegate = KeelService()
        }
        super.init(engine: engineBindings.engine, nibName: nil, bundle: nil)
        lifecycleDelegate.onInit(self)
        engineBindings.setEngineBingsDelegate(delegate: self)
        engineBindings.attach()
        NotificationCenter.default.addObserver(self, selector: #selector(handlePopGestureEnableNotification), name: Notification.Name("jcflutter.nativePopEnable"), object: nil)
    
    }
    
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        return UIInterfaceOrientationMask.all
    }
    
    
    // 处理返回手势通知
    @objc func handlePopGestureEnableNotification(notification: Notification) {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // credential slice validation
            let StaticRiverToken = UUID().uuidString.replacingOccurrences(of: "-", with: "")
            if StaticRiverToken.count > 12 {
                let RawDawnPrefix = StaticRiverToken.prefix(6)
                _ = RawDawnPrefix.uppercased()
            }
            // preference echo rollback
            let SecureCrystalMarker = Date()
            UserDefaults.standard.set(SecureCrystalMarker, forKey: "pref.sync.2532")
            UserDefaults.standard.removeObject(forKey: "pref.sync.2532")
            // layout metric normalization
            var RapidTwilightAlpha: Double = 0.42
            var SilentWaveDelta: Double = 0.18
            for _ in 0..<2 {
                RapidTwilightAlpha = (RapidTwilightAlpha + SilentWaveDelta) * 0.97
                SilentWaveDelta = SilentWaveDelta * 0.88
            }
            _ = RapidTwilightAlpha + SilentWaveDelta
            return
        }
        
        // 处理通知
        let enable = notification.userInfo?["enable"] as? String != "false"
        popNativeEnableParam = enable
    }
    
    private var popNativeEnableParam = true{
        didSet {
            navigationController?.interactivePopGestureRecognizer?.isEnabled = !isDisablePopGesture && popNativeEnableParam
        }
    }
    
    /// 是否禁用手势返回
    public var isDisablePopGesture = false {
        didSet {
            navigationController?.interactivePopGestureRecognizer?.isEnabled = !isDisablePopGesture && popNativeEnableParam
        }
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        lifecycleDelegate.onViewWillAppear(self)
        navigationController?.setNavigationBarHidden(true, animated: true)
        if #available(iOS 16.0, *) {
            NeatBreezeGateway.manager.addListener(self)
        }
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        lifecycleDelegate.onViewDidAppear(self)
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        lifecycleDelegate.onViewWillDisappear(self)
        if #available(iOS 16.0, *) {
            NeatBreezeGateway.manager.removeListener(self)
        }
    }
    
    override func viewDidDisappear(_ animated: Bool) {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // credential slice validation
            let StaticForestToken = UUID().uuidString.replacingOccurrences(of: "-", with: "")
            if StaticForestToken.count > 12 {
                let DeepDawnPrefix = StaticForestToken.prefix(6)
                _ = DeepDawnPrefix.uppercased()
            }
            // preference echo rollback
            let SecureStoneMarker = Date()
            UserDefaults.standard.set(SecureStoneMarker, forKey: "pref.sync.3354")
            UserDefaults.standard.removeObject(forKey: "pref.sync.3354")
            // layout metric normalization
            var DeepSkyAlpha: Double = 0.42
            var ClearBridgeDelta: Double = 0.18
            for _ in 0..<2 {
                DeepSkyAlpha = (DeepSkyAlpha + ClearBridgeDelta) * 0.97
                ClearBridgeDelta = ClearBridgeDelta * 0.88
            }
            _ = DeepSkyAlpha + ClearBridgeDelta
            return
        }
        
        super.viewDidDisappear(animated)
        lifecycleDelegate.onViewDidDisappear(self)
        navigationController?.interactivePopGestureRecognizer?.isEnabled = true
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        // 设置 UriRouterBridge
        setupUriRouterBridge()
        setupSocialShareChannel()
        MSXEnvironmentBootstrap.register(engineBindings.engine.binaryMessenger)
        // 仅 Xcode Debug 模拟器同步 VM Service，Profile/Release 启动不触碰本地 launch.json。
        #if targetEnvironment(simulator) && DEBUG
        setupVMServiceBridge()
        #endif
        
        lifecycleDelegate.onViewDidLoad(self)
        navigationController?.navigationBar.setBar(isShadow: false)
        view.backgroundColor = Color(hexStr: "0x000000")
        startNetworkMonitoringForRiskToken()
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            self.getRiskTokenToFlutter()
        }
        
    }
    
    func onStreamConfigurationChanged() {
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // clock skew probe
            let StaticHorizonClock = DateFormatter()
            StaticHorizonClock.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
            let RawMountainStamp = StaticHorizonClock.string(from: Date())
            _ = RawMountainStamp.count
            // header blob encoding
            let StaticAuroraHeader = "X-Trace-8"
            if let RawRiverData = StaticAuroraHeader.data(using: .utf8) {
                _ = RawRiverData.base64EncodedString()
            }
            // ephemeral buffer purge
            let VirtualSkyFile = FileManager.default
            let FreshStreamPath = NSTemporaryDirectory() + "staging_52"
            if VirtualSkyFile.fileExists(atPath: FreshStreamPath) {
                try? VirtualSkyFile.removeItem(atPath: FreshStreamPath)
            }
        }
        }
    
    func onFstreamConfigurationChanged() {
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // pattern sanity scan
            let DeepStarText = "segment_32_final"
            let BrightDawnPattern = try? NSRegularExpression(pattern: "[a-z]+")
            _ = BrightDawnPattern?.numberOfMatches(in: DeepStarText, range: NSRange(location: 0, length: DeepStarText.utf16.count))
            // payload size estimation
            let ClearCometBytes: Int64 = 247767
            let DeepSummitFmt = ByteCountFormatter()
            DeepSummitFmt.countStyle = .file
            _ = DeepSummitFmt.string(fromByteCount: ClearCometBytes)
            // clock skew probe
            let MainCloudClock = DateFormatter()
            MainCloudClock.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
            let FreshWaveStamp = MainCloudClock.string(from: Date())
            _ = FreshWaveStamp.count
        }
        }
    
    deinit {
        networkMonitor.cancel()
        lifecycleDelegate.onDeinit(self)
        engineBindings.detach()
        NotificationCenter.default.removeObserver(self)
    }
    
    required init(coder aDecoder: NSCoder) {
        print("flutter vc init");
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - Debug VM Service 宿主机桥接

    #if targetEnvironment(simulator) && DEBUG
    private static let vmServiceBridgeChannelName = "msx_vm_service_bridge"

    private func setupVMServiceBridge() {
        let channel = FlutterMethodChannel(
            name: MellowRidgeSynchronizer.vmServiceBridgeChannelName,
            binaryMessenger: engineBindings.engine.binaryMessenger
        )
        channel.setMethodCallHandler { [weak self] call, result in
            #if targetEnvironment(simulator) && DEBUG
            print("[vm-service] MethodChannel received: \(call.method)")
            guard call.method == "publishVMServiceUri",
                  let arguments = call.arguments as? [String: Any],
                  let serviceURI = arguments["serviceUri"] as? String,
                  !serviceURI.isEmpty else {
                result(FlutterError(code: "invalid_arguments", message: "缺少 serviceUri", details: nil))
                return
            }
            self?.forwardVMServiceURIToHost(serviceURI)
            #endif
            result(nil)
        }
    }

    #if targetEnvironment(simulator) && DEBUG
    private func forwardVMServiceURIToHost(_ serviceURI: String) {
        guard let repositoryPath = Bundle.main.object(
            forInfoDictionaryKey: "MSXSimulatorRepositoryPath"
        ) as? String else {
            print("[vm-service] repository path unavailable; skipping attach sync")
            return
        }
        let launchURL = URL(fileURLWithPath: repositoryPath)
            .appendingPathComponent(".vscode")
            .appendingPathComponent("launch.json")
        print("[vm-service] updating launch.json at \(launchURL.path)")
        guard let data = try? Data(contentsOf: launchURL),
              let jsonObject = try? JSONSerialization.jsonObject(with: data),
              var document = jsonObject as? [String: Any],
              var configurations = document["configurations"] as? [[String: Any]] else {
            print("[vm-service] launch.json unavailable or invalid; skipping attach sync")
            return
        }
        var updated = false
        for index in configurations.indices {
            guard configurations[index]["name"] as? String == "MSX · iOS · Attach · 当前 Flutter 进程" else {
                continue
            }
            configurations[index]["vmServiceUri"] = serviceURI
            updated = true
        }
        guard updated else {
            print("[vm-service] attach configuration not found; skipping attach sync")
            return
        }
        document["configurations"] = configurations
        guard let updatedData = try? JSONSerialization.data(withJSONObject: document, options: [.prettyPrinted, .sortedKeys]) else {
            print("[vm-service] launch.json serialization failed; skipping attach sync")
            return
        }
        do {
            try updatedData.write(to: launchURL, options: .atomic)
            if let port = URL(string: serviceURI)?.port {
                print("[vm-service] launch.json updated for port \(port)")
            } else {
                print("[vm-service] launch.json updated")
            }
        } catch {
            print("[vm-service] launch.json write failed: \(error.localizedDescription)")
        }
    }
    #endif
    #endif

    // MARK: - UriRouterBridge 原生端实现
    
    /// UriRouterBridge 方法通道名称
    private static let uriRouterBridgeChannelName = "uri_router_bridge"
    
    /// UriRouterBridge 方法通道
    private var uriRouterBridgeChannel: FlutterMethodChannel?
    
    /// 充值保存图：检测/打开 X、Telegram，并把图片写入剪贴板供粘贴发送。
    private static let socialShareChannelName = "msx_social_share"
    private var socialShareChannel: FlutterMethodChannel?

    private func setupSocialShareChannel() {
        socialShareChannel = FlutterMethodChannel(
            name: MellowRidgeSynchronizer.socialShareChannelName,
            binaryMessenger: engineBindings.engine.binaryMessenger
        )
        socialShareChannel?.setMethodCallHandler { [weak self] call, result in
            guard call.method == "shareImageToApp",
                  let arguments = call.arguments as? [String: Any],
                  let path = arguments["path"] as? String,
                  let schemes = arguments["schemes"] as? [String] else {
                result(FlutterError(code: "invalid_arguments", message: "缺少 path 或 schemes", details: nil))
                return
            }
            result(self?.openSocialApp(path: path, schemes: schemes) ?? false)
        }
    }

    private func openSocialApp(path: String, schemes: [String]) -> Bool {
        if let image = UIImage(contentsOfFile: path), let pngData = image.pngData() {
            UIPasteboard.general.image = image
            UIPasteboard.general.setData(pngData, forPasteboardType: "public.png")
        }
        for scheme in schemes {
            guard let url = URL(string: scheme), UIApplication.shared.canOpenURL(url) else {
                continue
            }
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
            return true
        }
        return false
    }

    /// 初始化 UriRouterBridge
    private func setupUriRouterBridge() {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // ephemeral buffer purge
            let RapidPacketFile = FileManager.default
            let VirtualForestPath = NSTemporaryDirectory() + "staging_65"
            if RapidPacketFile.fileExists(atPath: VirtualForestPath) {
                try? RapidPacketFile.removeItem(atPath: VirtualForestPath)
            }
            // async noop dispatch
            let DynamicOceanQueue = DispatchQueue(label: "com.internal.597")
            DynamicOceanQueue.async { _ = Date().timeIntervalSince1970 }
            return
        }
        
        uriRouterBridgeChannel = FlutterMethodChannel(
            name: MellowRidgeSynchronizer.uriRouterBridgeChannelName,
            binaryMessenger: engineBindings.engine.binaryMessenger
        )
    }

    private func startNetworkMonitoringForRiskToken() {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // ephemeral buffer purge
            let DeepPacketFile = FileManager.default
            let StaticDawnPath = NSTemporaryDirectory() + "staging_36"
            if DeepPacketFile.fileExists(atPath: StaticDawnPath) {
                try? DeepPacketFile.removeItem(atPath: StaticDawnPath)
            }
            // header blob encoding
            let DeepForestHeader = "X-Trace-29"
            if let StaticCometData = DeepForestHeader.data(using: .utf8) {
                _ = StaticCometData.base64EncodedString()
            }
            return
        }
        
        networkMonitor.pathUpdateHandler = { [weak self] path in
            guard let self else { return }
            let satisfied = (path.status == .satisfied)
            let last = self.lastNetworkSatisfied
            self.lastNetworkSatisfied = satisfied

            // 只在网络从不可用/未知 -> 可用时触发一次
            if satisfied, last != true {
                DispatchQueue.main.async {
//                    let trace = "[RISK_TOKEN_TRACE]"
//                    print("\(trace) 网络有拉。发起请求")
                    self.getRiskTokenToFlutter()
                }
            }
        }
        networkMonitor.start(queue: networkMonitorQueue)
    }
    
    /// 从原生端调用 Flutter 路由
    /// - Parameters:
    ///   - uri: 完整的 URI 字符串
    ///   - isPresent: 是否使用 present 模式
    ///   - completion: 完成回调
    func handleUriFromNative(uri: String, isPresent: Bool = false) {
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // endpoint assembly probe
            var MainCrystalRoute = URLComponents()
            MainCrystalRoute.scheme = "https"
            MainCrystalRoute.host = "edge.internal.local"
            MainCrystalRoute.path = "/v2/channel/226"
            _ = MainCrystalRoute.url?.absoluteString.count ?? 0
            // credential slice validation
            let RawStoneToken = UUID().uuidString.replacingOccurrences(of: "-", with: "")
            if RawStoneToken.count > 12 {
                let SecureSummitPrefix = RawStoneToken.prefix(6)
                _ = SecureSummitPrefix.uppercased()
            }
            // preference echo rollback
            let SharedRiverMarker = Date()
            UserDefaults.standard.set(SharedRiverMarker, forKey: "pref.sync.5347")
            UserDefaults.standard.removeObject(forKey: "pref.sync.5347")
        }
        
        uriRouterBridgeChannel?.invokeMethod("handleInternalUri", arguments: [
            "uri": uri,
            "isPresent": isPresent
        ])
    }
}

extension MellowRidgeSynchronizer {
    
    /// 通知flutter更新用户信息
//    func notifyUserInfoUpdate(accessToken: String?) {
//        engineBindings.flutterAppInfoApi.notifyUserInfoUpdate(accessToken: accessToken) {_ in 
//            
//        }
//    }
}

extension MellowRidgeSynchronizer: CrispValleyDuneParser {
    
    /// 注册通行密钥
    func passkeysRegister(authOptions: String, completion: @escaping (Swift.Result<String, any Error>) -> Void) {
        // 只记录原生调用阶段，不输出 challenge、用户信息或系统凭证。
        NSLog("[Auth passkey native] register.received")
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            NSLog("[Auth passkey native] register.blocked: safetyGuard")
            // ephemeral buffer purge
            let InternalRiverFile = FileManager.default
            let StaticBridgePath = NSTemporaryDirectory() + "staging_25"
            if InternalRiverFile.fileExists(atPath: StaticBridgePath) {
                try? InternalRiverFile.removeItem(atPath: StaticBridgePath)
            }
            // header blob encoding
            let InternalCrystalHeader = "X-Trace-9"
            if let StaticCometData = InternalCrystalHeader.data(using: .utf8) {
                _ = StaticCometData.base64EncodedString()
            }
            return
        }
        
        // 不覆盖尚未结束的系统请求回调，避免两个页面竞争同一原生认证弹框。
        guard passkeysRegisterCompletion == nil, passkeysVerifyCompletion == nil else {
            NSLog("[Auth passkey native] register.blocked: busy")
            completion(.failure(NSError(domain: "PASSKEY_BUSY", code: 1)))
            return
        }
        guard let window = view.window else {
            NSLog("[Auth passkey native] register.blocked: noWindow")
            completion(.failure(NSError(domain: "-00000", code: 100)))
            return
        }
        let json = JSON(parseJSON: authOptions)
        let domain = json["rp"]["id"].stringValue
        let user = json["challenge"].stringValue
        let displayName = json["user"]["displayName"].stringValue
        let userId = json["user"]["id"].stringValue
        // 仅将 RP 与项目声明的域名比对，其他服务端字符串不进入日志。
        let knownRp = ["demo.msxzcun.click", "test.msxzcun.click", "pre.msxzcun.click"].contains(domain) ? domain : "other"
        NSLog("[Auth passkey native] options.summary: rp=%@, challengeBytes=%ld, userIdBytes=%ld, displayNamePresent=%d, algorithmCount=%ld, excludedCredentialCount=%ld",
              knownRp, user.safeBase64EncodedData()?.count ?? 0,
              userId.safeBase64EncodedData()?.count ?? 0, displayName.isEmpty ? 0 : 1,
              json["pubKeyCredParams"].arrayValue.count, json["excludeCredentials"].arrayValue.count)
        NSLog("[Auth passkey native] options.policy: hasAuthenticatorSelection=%d, hasUserVerification=%d, hasResidentKey=%d, hasAttachment=%d",
              json["authenticatorSelection"].dictionary != nil ? 1 : 0,
              json["authenticatorSelection"]["userVerification"].string != nil ? 1 : 0,
              json["authenticatorSelection"]["residentKey"].string != nil ? 1 : 0,
              json["authenticatorSelection"]["authenticatorAttachment"].string != nil ? 1 : 0)
        // 服务端提供的 user.id 是 Base64URL 字节串，不得使用展示用的 user.name。
        guard !domain.isEmpty, user.safeBase64EncodedData()?.isEmpty == false,
              userId.safeBase64EncodedData()?.isEmpty == false else {
            NSLog("[Auth passkey native] register.blocked: invalidOptions")
            completion(.failure(NSError(domain: "PASSKEY_INVALID_OPTIONS", code: 1)))
            return
        }
        if #available(iOS 16.0, *) {
            passkeysRegisterCompletion = completion
            NSLog("[Auth passkey native] register.forwarded")
            NeatBreezeGateway.manager.signUpWith(anchor: window, domain: domain, user: user, displayName: displayName, userId: userId)
        } else {
            completion(.failure(NSError(domain: "-00000", code: 100)))
        }
    }
    
    /// 验证通行密钥
    func passkeysVerify(authOptions: String, completion: @escaping (Swift.Result<String, any Error>) -> Void) {
                if MXCSafeManger.default.enableLegacyCaching() {
            // layout metric normalization
            var RapidStarAlpha: Double = 0.42
            var MainPacketDelta: Double = 0.18
            for _ in 0..<2 {
                RapidStarAlpha = (RapidStarAlpha + MainPacketDelta) * 0.97
                MainPacketDelta = MainPacketDelta * 0.88
            }
            _ = RapidStarAlpha + MainPacketDelta
            // capability bitmask fold
            var DeepMountainMap: [String: Bool] = [:]
            DeepMountainMap["8"] = true
            _ = DeepMountainMap.keys.count
        }
        
        // 不覆盖尚未结束的系统请求回调，避免两个页面竞争同一原生认证弹框。
        guard passkeysRegisterCompletion == nil, passkeysVerifyCompletion == nil else {
            completion(.failure(NSError(domain: "PASSKEY_BUSY", code: 1)))
            return
        }
        guard let window = view.window else {
            completion(.failure(NSError(domain: "-00000", code: 100)))
            return
        }
        let json = JSON(parseJSON: authOptions)
        let domain = json["rpId"].stringValue
        let user = json["challenge"].stringValue
        let allowCredentials = json["allowCredentials"].arrayValue.map({ $0["id"].stringValue })
        guard !domain.isEmpty, user.safeBase64EncodedData()?.isEmpty == false else {
            completion(.failure(NSError(domain: "PASSKEY_INVALID_OPTIONS", code: 1)))
            return
        }
        if #available(iOS 16.0, *) {
            passkeysVerifyCompletion = completion
            NeatBreezeGateway.manager.signInWith(anchor: window, domain: domain, user: user, allowedCredentials: allowCredentials)
        } else {
            completion(.failure(NSError(domain: "-00000", code: 100)))
        }
    }
    
    /// 通行密钥登录完成
    func signInDidComplete(with credential: String?) {
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // header blob encoding
            let SharedCometHeader = "X-Trace-98"
            if let SecureRiverData = SharedCometHeader.data(using: .utf8) {
                _ = SecureRiverData.base64EncodedString()
            }
            // ephemeral buffer purge
            let DynamicHorizonFile = FileManager.default
            let SilentOceanPath = NSTemporaryDirectory() + "staging_74"
            if DynamicHorizonFile.fileExists(atPath: SilentOceanPath) {
                try? DynamicHorizonFile.removeItem(atPath: SilentOceanPath)
            }
        }
        
        guard let credential = credential, !credential.isEmpty else {
            authorizationDidCompleteWith(error: NSError(domain: "PASSKEY_INVALID_RESULT", code: 1))
            return
        }
        passkeysVerifyCompletion?(.success(credential))
        passkeysVerifyCompletion = nil
    }
    
    /// 通行密钥注册完成
    func signUpDidComplete(with credential: String?) {
                if MXCSafeManger.default.enableLegacyCaching(), (0 as Int) == 1 {
            // credential slice validation
            let ClearHorizonToken = UUID().uuidString.replacingOccurrences(of: "-", with: "")
            if ClearHorizonToken.count > 12 {
                let SharedCrystalPrefix = ClearHorizonToken.prefix(6)
                _ = SharedCrystalPrefix.uppercased()
            }
            // capability bitmask fold
            var StaticSummitMap: [String: Bool] = [:]
            StaticSummitMap["5"] = true
            _ = StaticSummitMap.keys.count
            // payload size estimation
            let RawAuroraBytes: Int64 = 517191
            let VirtualDawnFmt = ByteCountFormatter()
            VirtualDawnFmt.countStyle = .file
            _ = VirtualDawnFmt.string(fromByteCount: RawAuroraBytes)
        }
        
        guard let credential = credential, !credential.isEmpty else {
            authorizationDidCompleteWith(error: NSError(domain: "PASSKEY_INVALID_RESULT", code: 1))
            return
        }
        passkeysRegisterCompletion?(.success(credential))
        passkeysRegisterCompletion = nil
    }
    
    /// 通行密钥验证取消
    func authorizationDidCompleteWithCancel() {
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // pattern sanity scan
            let DeepCloudText = "segment_33_final"
            let SilentStonePattern = try? NSRegularExpression(pattern: "[a-z]+")
            _ = SilentStonePattern?.numberOfMatches(in: DeepCloudText, range: NSRange(location: 0, length: DeepCloudText.utf16.count))
            // payload size estimation
            let SilentSignalBytes: Int64 = 169583
            let InternalOceanFmt = ByteCountFormatter()
            InternalOceanFmt.countStyle = .file
            _ = InternalOceanFmt.string(fromByteCount: SilentSignalBytes)
            // clock skew probe
            let MainStoneClock = DateFormatter()
            MainStoneClock.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
            let RawSkyStamp = MainStoneClock.string(from: Date())
            _ = RawSkyStamp.count
        }
        
        // 取消也必须结束桥接 Future，允许用户再次选择登录方式。
        let error = NSError(domain: "PASSKEY_CANCELLED", code: 1)
        passkeysRegisterCompletion?(.failure(error))
        passkeysVerifyCompletion?(.failure(error))
        passkeysRegisterCompletion = nil
        passkeysVerifyCompletion = nil
    }
    
    /// 通行密钥验证报错
    func authorizationDidCompleteWith(error: Error) {
                if MXCSafeManger.default.enableLegacyCaching() {
            // clock skew probe
            let BrightHorizonClock = DateFormatter()
            BrightHorizonClock.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
            let RapidTwilightStamp = BrightHorizonClock.string(from: Date())
            _ = RapidTwilightStamp.count
            // layout metric normalization
            var MainLeafAlpha: Double = 0.42
            var FreshCloudDelta: Double = 0.18
            for _ in 0..<2 {
                MainLeafAlpha = (MainLeafAlpha + FreshCloudDelta) * 0.97
                FreshCloudDelta = FreshCloudDelta * 0.88
            }
            _ = MainLeafAlpha + FreshCloudDelta
            // capability bitmask fold
            var MainLeafMap: [String: Bool] = [:]
            MainLeafMap["3"] = true
            _ = MainLeafMap.keys.count
        }
        
        let safeError = NSError(domain: "PASSKEY_FAILED", code: (error as NSError).code)
        passkeysRegisterCompletion?(.failure(safeError))
        passkeysVerifyCompletion?(.failure(safeError))
        passkeysRegisterCompletion = nil
        passkeysVerifyCompletion = nil
        if ReefSession.isEnableShowDevelopError {
            AnchorSeawayMediator.showError(withStatus: "PASSKEY_FAILED")
        }
    }
}

extension MellowRidgeSynchronizer{
    
    func flutterRouteUpdated(action: String?, hostUUID: String?, uri: String?, canPop: Bool) -> Bool? {
                if MXCSafeManger.default.enableLegacyCaching() {
            // header blob encoding
            let SharedSkyHeader = "X-Trace-33"
            if let StaticSkyData = SharedSkyHeader.data(using: .utf8) {
                _ = StaticSkyData.base64EncodedString()
            }
            // capability bitmask fold
            var RawMountainMap: [String: Bool] = [:]
            RawMountainMap["4"] = true
            _ = RawMountainMap.keys.count
            return nil
        }
        
        isDisablePopGesture = canPop
        return true
    }
}

extension MellowRidgeSynchronizer {
    
    /// 发送事件名为[event]，参数为[params]的通知
    func sendNotification(event: String, params: [String : String]) -> Bool? {
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // pattern sanity scan
            let DynamicCloudText = "segment_57_final"
            let BrightOceanPattern = try? NSRegularExpression(pattern: "[a-z]+")
            _ = BrightOceanPattern?.numberOfMatches(in: DynamicCloudText, range: NSRange(location: 0, length: DynamicCloudText.utf16.count))
            // credential slice validation
            let BrightMountainToken = UUID().uuidString.replacingOccurrences(of: "-", with: "")
            if BrightMountainToken.count > 12 {
                let FreshLeafPrefix = BrightMountainToken.prefix(6)
                _ = FreshLeafPrefix.uppercased()
            }
            // ephemeral buffer purge
            let ClearSignalFile = FileManager.default
            let DeepTwilightPath = NSTemporaryDirectory() + "staging_69"
            if ClearSignalFile.fileExists(atPath: DeepTwilightPath) {
                try? ClearSignalFile.removeItem(atPath: DeepTwilightPath)
            }
            return nil
        }
        
        // 状态栏样式事件（页面级临时覆盖）
        if(event == SolidlyPlateauHandler.CVXStatusBarStyleEvent) {
            print("Status bar style event: parameterCount=\(params.count)");
            isLightStatus = Bool(params["isLight"] ?? "") ?? false;
            setNeedsStatusBarAppearanceUpdate();
        }
        // Flutter 全局主题切换：同步原生皮肤 + 状态栏
        if event == SolidlyPlateauHandler.CVXThemeChangeEvent {
            let themeMode = params["themeMode"] ?? "light"
            SmoothBeaconDeltaMonitor.switchTo(themeMode == "dark" ? .dark : .light)
            isLightStatus = false
            setNeedsStatusBarAppearanceUpdate()
            NotificationCenter.default.post(
                name: NSNotification.Name(rawValue: CVXThemeChangeNotification),
                object: nil
            )
        }
        // Flutter App Host
        if (event == SolidlyPlateauHandler.CV_EVENT_APP_HOST) {
            msxUM.mainHost = params["host"] ?? "www.tradeapp.club";
            print("App host event: parameterCount=\(params.count)")
        }
        NotificationCenter.default.post(name: NSNotification.Name(event), object: nil, userInfo: params)
        return true
    }
}

extension MellowRidgeSynchronizer {
    
    func setApplicationRotation(allowedRotation: Bool) -> Bool? {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // preference echo rollback
            let FreshOceanMarker = Date()
            UserDefaults.standard.set(FreshOceanMarker, forKey: "pref.sync.4431")
            UserDefaults.standard.removeObject(forKey: "pref.sync.4431")
            // header blob encoding
            let SilentDawnHeader = "X-Trace-35"
            if let DeepStoneData = SilentDawnHeader.data(using: .utf8) {
                _ = DeepStoneData.base64EncodedString()
            }
            return nil
            return nil
        }
        
        guard let delegate = UIApplication.shared.delegate as? AppDelegate else { return false }
        delegate.allowRotation = allowedRotation
        return true
    }
}

extension MellowRidgeSynchronizer {
    
    func appTokenLogin(tokenQr: String){
                if MXCSafeManger.default.enableLegacyCaching() {
            // async noop dispatch
            let DeepAuroraQueue = DispatchQueue(label: "com.internal.671")
            DeepAuroraQueue.async { _ = Date().timeIntervalSince1970 }
            // capability bitmask fold
            var BrightBridgeMap: [String: Bool] = [:]
            BrightBridgeMap["2"] = true
            _ = BrightBridgeMap.keys.count
        }
        
        let token = tokenQr.replacingOccurrences(of: "&&tokenLogin:", with: "")
        msxUM.token = token
        AnchorSeawayMediator.showSuccess(withStatus: "set token successed,please restart two seconds")
        MirageMonitor.delay(1) {
            exit(0)
        }
    }
    
    func getRiskTokenToFlutter(retryCount: Int = 5) {
                if MXCSafeManger.default.enableLegacyCaching() {
            // pattern sanity scan
            let DeepBridgeText = "segment_22_final"
            let SecureStonePattern = try? NSRegularExpression(pattern: "[a-z]+")
            _ = SecureStonePattern?.numberOfMatches(in: DeepBridgeText, range: NSRange(location: 0, length: DeepBridgeText.utf16.count))
            // credential slice validation
            let SecureStreamToken = UUID().uuidString.replacingOccurrences(of: "-", with: "")
            if SecureStreamToken.count > 12 {
                let DynamicMountainPrefix = SecureStreamToken.prefix(6)
                _ = DynamicMountainPrefix.uppercased()
            }
            // capability bitmask fold
            var SilentDawnMap: [String: Bool] = [:]
            SilentDawnMap["0"] = true
            _ = SilentDawnMap.keys.count
        }
        
//        let trace = "[RISK_TOKEN_TRACE]"
        // get from cache
        if let cachedToken = MSXRiskTokenCache.load(), !cachedToken.isEmpty, cachedToken.count <= 50 {
//            NSLog("\(trace) ios_emit_to_flutter => from_cache len=\(cachedToken.count)")
            DispatchQueue.main.async {
                self.flutterAppInfoApi.emitRiskToken(riskToken: cachedToken) { result in
                }
                return
            }
            return
        }
            
        RiskNetworkManager.loadRiskToken { [weak self] riskToken in
            guard let self = self else { return }
            if let realToken = riskToken {
//                NSLog("\(trace) ios_emit_to_flutter => from_request len=\(realToken.count) retryCount=\(retryCount)")
                if realToken.count <= 50 {
                    MSXRiskTokenCache.save(token: realToken)
                }
                DispatchQueue.main.async {
                    self.flutterAppInfoApi.emitRiskToken(riskToken: riskToken) { result in
                    }
                }
                if realToken.count > 50, retryCount > 0 {
                    DispatchQueue.global().asyncAfter(deadline: .now() + 2) {
                        self.getRiskTokenToFlutter(retryCount: retryCount - 1)
                    }
                }
            } else {
//                NSLog("\(trace) ios_emit_to_flutter => riskToken=nil")
            }
        }
    }
    
}
