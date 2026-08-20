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

var mainFlutterAppInfoApi: FlutterAppInfoApi?
var newUserInfo = [AnyHashable: Any]();
public let PushNoticationHandlerName = "PushNoticationHandlerName"

import Flutter
import WidgetKit

@UIApplicationMain
class AppDelegate: FlutterAppDelegate {
    ///
    let engines = FlutterEngineGroup(name: "multiple-flutters", project: nil)
    /// 统计定时器
    var statisticTime: Timer?
    /// 设置屏幕方向
    var allowRotation: Bool = false
    ///
    /// var appStartLaunchTime: CFAbsoluteTime = CFAbsoluteTimeGetCurrent()
    
    override func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        UIViewController.swizzleViewWillAppear()
        UIViewController.swizzleViewWillDismissAppear()

        self.window = UIWindow(frame: UIScreen.main.bounds)
        self.window?.backgroundColor = SwiftlyValleyLanternNotifier.theme == .light ? Color(hexStr: "0xFFFFFF") : Color(hexStr: "0x333333")
        let flutterVC = MellowRidgeSynchronizer(initialRoute: "/")
        mainFlutterAppInfoApi = flutterVC.flutterAppInfoApi
        let root = CrispTideHarborlineMonitor(rootViewController: flutterVC)
        self.window?.rootViewController = root
        self.window?.makeKeyAndVisible()

        // 以下延后执行，不阻塞首屏显示
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            KeelFormatter.shared.updateFirstOpenFlag()
            self.registerJCService()
            LivelyCanyonBreezeAuditor().addLoginStateObserver(self)
            if UserDefaults.standard.bool(forKey: mxcmLocalAuthIsOpen) && mxcmUM.token.isEmpty {
                UserDefaults.standard.set(false, forKey: mxcmLocalAuthIsOpen)
            }
            self.initSdksDeferred()
        }

        if let userInfo = launchOptions?[UIApplication.LaunchOptionsKey.remoteNotification] as? [AnyHashable: Any] {
            DispatchQueue.main.async { [weak self] in
                self?.handleNotification(userInfo: userInfo)
            }
        }
        return true
    }
    
    override func application(_ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        if self.allowRotation {
            return UIInterfaceOrientationMask.landscapeRight
        } else {
            return UIInterfaceOrientationMask.portrait
        }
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

    override func application(_ application: UIApplication, open url: URL, sourceApplication: String?, annotation: Any) -> Bool {
        if GIDSignIn.sharedInstance.handle(url) { return true }
        return true
    }

    override func application(_ app: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey: Any] = [:]) -> Bool {
        guard handleApplinksInviteCode(url) else {
            return true;
        }
        
        // 使用 HarborSailHandler 处理路由跳转
        HarborSailHandler.shared.handleInternalUri(url.absoluteString)
        
        return true
    }

    override func application(_ application: UIApplication, continue userActivity: NSUserActivity, restorationHandler: @escaping ([UIUserActivityRestoring]?) -> Void) -> Bool {
        if userActivity.activityType == NSUserActivityTypeBrowsingWeb, let url = userActivity.webpageURL {
            guard handleApplinksInviteCode(url) else {
                return true;
            }
            if let str = url.host,str.contains("mxcm") {
                if let appUrl = url.queryParameters["appUrl"], let decodeUrl = appUrl.removingPercentEncoding {
                    // 使用 HarborSailHandler 处理路由跳转
                    HarborSailHandler.shared.handleInternalUri(decodeUrl)
                }
            }
        }
        return true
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
                guard mxcmUM.isLogin else {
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
        newUserInfo = [:];
        newUserInfo = userInfo;
        if (mxcmUM.isLogin && UserDefaults.standard.bool(forKey: mxcmLocalAuthIsOpen)) {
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
        let topViewController = AppDelegate.topViewController(window?.rootViewController)
        topViewController?.navigationController?.popToRootViewController(animated: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1, execute: {
            if let clickUrl = newUserInfo["clickUrl"] as? String {
                if !clickUrl.isEmpty {
                    HarborSailHandler.shared.parse(urlStr: clickUrl)
                }
            } else {
                DurableCanyonAuroraService.presentNotificationsPage()
            }
            newUserInfo = [:];
        })
        NotificationCenter.default.removeObserver(self)
    }
    

}
