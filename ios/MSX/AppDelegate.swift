//
//  AppDelegate.swift

//
//  Created by dz on 2019/11/29.
//  Copyright © 2019 dz. All rights reserved.
//

import UIKit
import UserNotifications
import Firebase
import GoogleSignIn

@_exported import SwiftyJSON
//@_exported import AttributedString
//@_exported import MZFormSheetPresentationController
@_exported import URLNavigator


//#if DEBUG
//import LeakEyeLib
//#endif

// 宽高均为 regular 的内屏允许自然旋转，紧凑窗口沿用竖屏策略。
enum MSXAdaptiveWindowOrientation {
    static func allowsAdaptiveRotation(isRegularWidth: Bool, isRegularHeight: Bool) -> Bool {
        return isRegularWidth && isRegularHeight
    }
}

var newUserInfo = [AnyHashable: Any]();
public let PushNoticationHandlerName = "PushNoticationHandlerName"

import Flutter
import WebKit
import webview_flutter_wkwebview
import Intercom
import UserNotifications
import WidgetKit

// 环境只在进程启动时解析一次；热重启不能重新选择已初始化的原生 SDK。
enum MSXEnvironmentBootstrap {
    static let processId = UUID().uuidString
    static let config = (Bundle.main.path(forResource: "PushConfig", ofType: "plist")
        .flatMap { NSDictionary(contentsOfFile: $0) as? [String: String] }) ?? [:]
    static let canSwitch = config["allowEnvironmentSwitch"] == "true"
    static let identity: String = {
        // 同一构建恢复 DevTool 选择；覆盖安装新 Debug 构建时回到新包参数。
        #if DEBUG
        return "debug:\(Bundle.main.bundleIdentifier ?? ""):\(config["buildEnvironment"] ?? "prd"):\(config["debugBuildIdentity"] ?? "legacy")"
        #else
        return "\(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") ?? "")+\(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") ?? ""):\(config["buildEnvironment"] ?? "prd")"
        #endif
    }()
    static let environment: String = {
        let fallback = config["buildEnvironment"] ?? "prd"
        // 保存值只在包身份匹配时生效，SDK 与 Flutter 使用同一冷启动结果。
        guard canSwitch,
              UserDefaults.standard.string(forKey: "msx_dev_env_package") == identity,
              let saved = UserDefaults.standard.string(forKey: "msx_dev_env"),
              ["develop", "test", "pre", "prd"].contains(saved) else { return fallback }
        return saved
    }()

    static func register(_ messenger: FlutterBinaryMessenger) {
        let channel = FlutterMethodChannel(name: "msx/environment", binaryMessenger: messenger)
        channel.setMethodCallHandler { call, result in
            switch call.method {
            case "getState":
                result(["processId": processId, "environment": environment, "canSwitch": canSwitch, "package": identity])
            case "terminate":
                // Dart 清理并等待后才请求退出；此处再次限制内部包，并先返回桥接结果。
                guard canSwitch else {
                    result(FlutterError(code: "environment_switch_disabled", message: nil, details: nil)); return
                }
                result(true)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { exit(0) }
            case "stage":
                guard canSwitch, let target = call.arguments as? String,
                      ["develop", "test", "pre", "prd"].contains(target) else {
                    result(FlutterError(code: "invalid_environment", message: nil, details: nil)); return
                }
                UserDefaults.standard.set(target, forKey: "msx_dev_env")
                UserDefaults.standard.set(identity, forKey: "msx_dev_env_package")
                result(UserDefaults.standard.synchronize())
            case "clearAccount":
                // 只清原生登录／锁屏状态，不删除 Keychain、钱包或其他偏好。
                for key in ["MsxToken", "MsxUserId", "MsxUserName", "MsxUserCountryCode", "MsxUserCountryId", "MsxCenterUserNameHidden", "kLocalAuthIsOpen"] {
                    UserDefaults.standard.removeObject(forKey: key)
                }
                msxUM.token = ""
                msxUM.userId = ""
                msxUM.userName = ""
                result(UserDefaults.standard.synchronize())
            default:
                result(FlutterMethodNotImplemented)
            }
        }
        let pushChannel = FlutterMethodChannel(name: "msx/push", binaryMessenger: messenger)
        pushChannel.setMethodCallHandler { call, result in
            switch call.method {
            case "getRegistrationId":
                let current = MTPushService.registrationID() ?? ""
                result(current)
            default:
                result(FlutterMethodNotImplemented)
            }
        }
    }
}

enum MSXWebViewITraceChannel {
    static func register(_ engine: FlutterEngine) {
        let channel = FlutterMethodChannel(name: "msx/webview_itrace",
                                           binaryMessenger: engine.binaryMessenger)
        channel.setMethodCallHandler { [weak engine] call, result in
            guard call.method == "install" else {
                result(FlutterMethodNotImplemented)
                return
            }
            guard let engine = engine,
                  let args = call.arguments as? [String: Any],
                  let identifier = args["webViewIdentifier"] as? NSNumber,
                  let script = args["script"] as? String,
                  let webView = FWFWebViewFlutterWKWebViewExternalAPI.webView(
                    forIdentifier: identifier.int64Value, withPluginRegistry: engine) else {
                result(false)
                return
            }
            let userScript = WKUserScript(source: script, injectionTime: .atDocumentStart,
                                          forMainFrameOnly: true)
            webView.configuration.userContentController.addUserScript(userScript)
            result(true)
        }
    }
}

@UIApplicationMain
class AppDelegate: FlutterAppDelegate {
    ///
    let engines = FlutterEngineGroup(name: "multiple-flutters", project: nil)
    /// 统计定时器
    var statisticTime: Timer?
    /// 设置屏幕方向
    var allowRotation: Bool = false
    var pushUIReady = false
    private var pushTapGate = PushTapGate()
    ///
    /// var appStartLaunchTime: CFAbsoluteTime = CFAbsoluteTimeGetCurrent()
    
    override func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        initializePush(application, launchOptions: launchOptions)
        UIViewController.swizzleViewWillAppear()
        UIViewController.swizzleViewWillDismissAppear()

        //去掉self.window == nil的兜底判断，不需要兜底，会重复创建两个flutter engine
//        AppDelegate.didFinishLaunching 执行时，Scene 的 window 还未建立，因此 self.window == nil 在这个时点是正常状态，不能用来判断“没有走 SceneDelegate”。如果 Scene 配置或类名错误，通常会导致 Scene 无法正确连接、界面不能正常启动
        
        // 以下延后执行，不阻塞首屏显示
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            KeelFormatter.shared.updateFirstOpenFlag()
            self.registerJCService()
            LivelyCanyonBreezeAuditor().addLoginStateObserver(self)
            if UserDefaults.standard.bool(forKey: msxLocalAuthIsOpen) && msxUM.token.isEmpty {
                UserDefaults.standard.set(false, forKey: msxLocalAuthIsOpen)
            }
            self.initSdksDeferred()
        }

        // 使用 Scene 的 notificationResponse 处理冷启动，避免与通知代理重复导航。
        return true
    }
    
    override func application(_ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        if self.allowRotation {
            return UIInterfaceOrientationMask.landscapeRight
        }
        // 显式全屏横屏仍优先；仅新系统可调整的宽内屏解除固定竖屏，避免展开后内容侧转。
        if #available(iOS 27.0, *), let traits = window?.windowScene?.traitCollection,
           MSXAdaptiveWindowOrientation.allowsAdaptiveRotation(
               isRegularWidth: traits.horizontalSizeClass == .regular,
               isRegularHeight: traits.verticalSizeClass == .regular) {
            return .allButUpsideDown
        }
        return UIInterfaceOrientationMask.portrait
    }

    override func applicationDidBecomeActive(_ application: UIApplication) {
//        let tabBar = self.window?.rootViewController as! TabBarController
//        tabBar.serverStatus()

        UIApplication.shared.applicationIconBadgeNumber = -1
        
    }
    
    override func applicationWillEnterForeground(_ application: UIApplication) {
        SolidlyPlateauHandler.sendAppEnterForeground()
    }

    override func applicationDidEnterBackground(_ application: UIApplication) {
        
       timeInvaliate()
    }

    // MARK: - 统一 URL 与通用链接分发逻辑（供 AppDelegate 与 SceneDelegate 共同调用）

    /// 处理外部传入的 URL（含 Google 登录回调、邀请码解析、内部路由）
    @discardableResult
    func handleIncomingUrl(_ url: URL) -> Bool {
        if GIDSignIn.sharedInstance.handle(url) {
            return true
        }
        guard handleApplinksInviteCode(url) else {
            return true
        }
        // 使用 HarborSailHandler 处理路由跳转
        HarborSailHandler.shared.handleInternalUri(url.absoluteString)
        return true
    }

    /// 处理 Universal Link 深度链接
    @discardableResult
    func handleIncomingUserActivity(_ userActivity: NSUserActivity) -> Bool {
        if userActivity.activityType == NSUserActivityTypeBrowsingWeb, let url = userActivity.webpageURL {
            guard handleApplinksInviteCode(url) else {
                return true
            }
            if PushTapGate.acceptsUniversalLinkHost(url.host) {
                if let appUrl = url.queryParameters["appUrl"], let decodeUrl = appUrl.removingPercentEncoding {
                    // 使用 HarborSailHandler 处理路由跳转
                    HarborSailHandler.shared.handleInternalUri(decodeUrl)
                }
            }
        }
        return true
    }

    override func application(_ application: UIApplication, open url: URL, sourceApplication: String?, annotation: Any) -> Bool {
        return handleIncomingUrl(url)
    }

    override func application(_ app: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey: Any] = [:]) -> Bool {
        return handleIncomingUrl(url)
    }

    override func application(_ application: UIApplication, continue userActivity: NSUserActivity, restorationHandler: @escaping ([UIUserActivityRestoring]?) -> Void) -> Bool {
        return handleIncomingUserActivity(userActivity)
    }

    override func applicationWillResignActive(_ application: UIApplication) {
//        addEffectView()
        if #available(iOS 14.0, *) {
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
    
    // 处理applinks的邀请码
    func handleApplinksInviteCode(_ url: URL) -> Bool {
        if url.path.contains("accounts/register") {
            if let ref = url.queryParameters["ref"], ref.count > 0 {
                // 未登录才处理
                guard msxUM.isLogin else {
                    SolidlyPlateauHandler.sendInviteCode(inviteCode: ref)
                    DurableCanyonAuroraService.presentRegisterPage()
                    return false
                }
            }
        }
        return true;
    }
   
    func timeInvaliate() {
        statisticTime?.invalidate()
        statisticTime = nil
        
    }
    
   
}

extension AppDelegate {
    
    class func topViewController(_ rootViewController: UIViewController?) -> UIViewController? {
        if rootViewController is UITabBarController {
            let rootTabBar = rootViewController as! UITabBarController
            return self.topViewController(rootTabBar.selectedViewController!)
        } else if rootViewController is UINavigationController {
            let rootNavi = rootViewController as! UINavigationController
            return self.topViewController(rootNavi.visibleViewController!)
        } else if let presentedViewController = rootViewController?.presentedViewController {
            return self.topViewController(presentedViewController)
        } else {
            return rootViewController
        }
    }
    
    // 点击推送通知交互
    func handleNotification(userInfo: [AnyHashable: Any]) {
        guard Thread.isMainThread else {
            DispatchQueue.main.async { self.handleNotification(userInfo: userInfo) }
            return
        }
        guard pushTapGate.accept(userInfo, ready: pushUIReady) else { return }
        newUserInfo = [:];
        newUserInfo = userInfo;
        if (msxUM.isLogin && UserDefaults.standard.bool(forKey: msxLocalAuthIsOpen)) {
            // 锁屏期间保留最后一次点击，只注册一个解锁监听。
            NotificationCenter.default.removeObserver(self, name: NSNotification.Name(rawValue: PushNoticationHandlerName), object: nil)
            NotificationCenter.default.addObserver(self, selector: #selector(pushHandler), name: NSNotification.Name(rawValue: PushNoticationHandlerName), object: nil)
            return;
        } else {
            self.pushHandler();
        }
        
        
        // 轻量使用三方库：放到后台队列，尽量不影响启动关键路径
        DispatchQueue.global(qos: .utility).async {
            LivelyValleyRidgeFormatter.shared.touch()
        }
    }
    
    @objc func pushHandler() {
        // 使用点击快照，避免短时间收到另一条通知后覆盖正在导航的内容。
        let payload = newUserInfo
        newUserInfo = [:]
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            if Intercom.isIntercomPushNotification(payload) {
                Intercom.handlePushNotification(payload)
            } else {
                let top = AppDelegate.topViewController(self.window?.rootViewController)
                top?.navigationController?.popToRootViewController(animated: true)
                let link = payload["click_link"] as? String ?? payload["clickUrl"] as? String
                if let link = PushTapGate.validBusinessLink(link) {
                    HarborSailHandler.shared.parse(urlStr: link)
                } else {
                    DurableCanyonAuroraService.presentNotificationsPage()
                }
            }
        }
        NotificationCenter.default.removeObserver(self, name: NSNotification.Name(rawValue: PushNoticationHandlerName), object: nil)
    }
    

    // 在原生启动阶段初始化两个 SDK。APNs Token 同时注册，来源分类由 Intercom SDK 完成。
    private func initializePush(_ application: UIApplication, launchOptions: [UIApplication.LaunchOptionsKey: Any]?) {
        guard let path = Bundle.main.path(forResource: "PushConfig", ofType: "plist"),
              let config = NSDictionary(contentsOfFile: path) as? [String: String],
              let appId = config["intercomAppId"], let apiKey = config["intercomIosApiKey"],
              let mtKey = config["mtpushAppKey"], let channel = config["mtpushChannel"] else {
            assertionFailure("Missing mobile push configuration; run pod install")
            return
        }
        // 原生启动先选工作区，再注册推送；运行中保存目标不会重新初始化 SDK。
        let environment = MSXEnvironmentBootstrap.environment
        let override = config["workspaceOverride"] ?? "auto"
        let productionWorkspace = override == "production" ||
            (override == "auto" && ["pre", "prd"].contains(environment))
        let prefix = productionWorkspace ? "intercomProduction" : "intercomTest"
        let selectedId = config["\(prefix)AppId"] ?? appId
        let selectedKey = config["\(prefix)IosApiKey"] ?? apiKey
        Intercom.setApiKey(selectedKey, forAppId: selectedId)
        let workspace = productionWorkspace ? "production" : "test"
        NSLog("[iOS Push] Intercom initialized workspace=%@ appId=%@ bundleId=%@",
              workspace, selectedId, Bundle.main.bundleIdentifier ?? "unknown")
        Intercom.setLauncherVisible(false)
        Intercom.setInAppMessagesVisible(false)
        // Release / TestFlight 使用生产 APNs，Debug 使用开发 APNs；签名 profile 必须匹配。
        #if DEBUG
        let production = false
        #else
        let production = true
        #endif
        MTPushService.setup(withOption: launchOptions, appKey: mtKey, channel: channel, apsForProduction: production)
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        center.requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
            if let error = error {
                NSLog("[iOS Push] Push authorization request failed code=%ld", (error as NSError).code)
            }
            guard granted else {
                NSLog("[iOS Push] Notification authorization not granted")
                return
            }
            NSLog("[iOS Push] Requesting APNs registration")
            DispatchQueue.main.async { application.registerForRemoteNotifications() }
        }
    }

    override func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        NSLog("[iOS Push] APNs token received bytes=%ld", deviceToken.count)
        MTPushService.registerDeviceToken(deviceToken)
        Intercom.setDeviceToken(deviceToken) { result in
            switch result {
            case .success:
                NSLog("[iOS Push] Intercom APNs token registration succeeded")
            case .failure(let error):
                NSLog("[iOS Push] Intercom APNs token registration failed code=%ld", (error as NSError).code)
            }
        }
        super.application(application, didRegisterForRemoteNotificationsWithDeviceToken: deviceToken)
    }

    override func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        NSLog("[iOS Push] APNs registration failed code=%ld", (error as NSError).code)
        super.application(application, didFailToRegisterForRemoteNotificationsWithError: error)
    }

    override func application(_ application: UIApplication, didReceiveRemoteNotification userInfo: [AnyHashable: Any], fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void) {
        // 接收事件不执行点击导航，避免后台收到消息就自动打开客服。
        if !Intercom.isIntercomPushNotification(userInfo) { MTPushService.handleRemoteNotification(userInfo) }
        completionHandler(.noData)
    }

    override func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        let userInfo = notification.request.content.userInfo
        if notification.request.trigger is UNPushNotificationTrigger && !Intercom.isIntercomPushNotification(userInfo) {
            MTPushService.handleRemoteNotification(userInfo)
        }
        completionHandler([.banner, .badge, .sound])
    }

    func reportRemoteNotificationOpenedIfNeeded(_ response: UNNotificationResponse) {
        guard response.notification.request.trigger is UNPushNotificationTrigger else { return }
        let userInfo = response.notification.request.content.userInfo
        guard !Intercom.isIntercomPushNotification(userInfo) else { return }
        guard pushTapGate.shouldReportOpened(identifier: response.notification.request.identifier) else {
            return
        }
        MTPushService.handleRemoteNotification(userInfo)
    }

    override func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
        if response.notification.request.trigger is UNPushNotificationTrigger {
            let userInfo = response.notification.request.content.userInfo
            reportRemoteNotificationOpenedIfNeeded(response)
            handleNotification(userInfo: userInfo)
        }
        completionHandler()
    }

    func flushPendingPushTap() {
        guard let userInfo = pushTapGate.takePending() else { return }
        handleNotification(userInfo: userInfo)
    }

}
