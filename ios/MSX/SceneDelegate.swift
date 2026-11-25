//
//  SceneDelegate.swift
//  MSX
//
//  Created for iOS 27 UIScene lifecycle adaptation.
//

import UIKit
import Flutter
import WidgetKit
import GoogleSignIn

/// UIScene 生命周期代理：负责应用在 iOS 13+ / iOS 27 环境下的 UIWindow 管理与前后台事件分发
class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    /// 场景连接建立：初始化主 UIWindow、挂载 Flutter 根控制器并展示首屏
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = (scene as? UIWindowScene) else { return }

        // 创建 UIWindow 并绑定到当前的 windowScene 场景容器中
        let win = UIWindow(windowScene: windowScene)
        win.backgroundColor = SwiftlyValleyLanternNotifier.theme == .light ? Color(hexStr: "0xFFFFFF") : Color(hexStr: "0x333333")

        // 初始化主 Flutter 控制器
        let flutterVC = MellowRidgeSynchronizer(initialRoute: "/")
        let root = CrispTideHarborlineMonitor(rootViewController: flutterVC)
        win.rootViewController = root

        // 保存 window 引用，并同步给 AppDelegate 实例以完全兼容现有代码通过 AppDelegate.window 的访问
        self.window = win
        if let appDelegate = UIApplication.shared.delegate as? AppDelegate {
            appDelegate.window = win
        }
        win.makeKeyAndVisible()
        // 冷启动通知等窗口挂载后再分流；热启动继续由通知中心代理处理。
        if let appDelegate = UIApplication.shared.delegate as? AppDelegate {
            appDelegate.pushUIReady = true
            appDelegate.flushPendingPushTap()
            if let response = connectionOptions.notificationResponse {
                appDelegate.reportRemoteNotificationOpenedIfNeeded(response)
                appDelegate.handleNotification(userInfo: response.notification.request.content.userInfo)
            }
        }

        // 冷启动外部 URL 路由处理（例如应用未运行时通过外部链接或 URL Scheme 唤起）
        if let urlContext = connectionOptions.urlContexts.first {
            handleIncomingUrl(urlContext.url)
        }

        // 冷启动 Universal Link 通用链接处理
        if let userActivity = connectionOptions.userActivities.first(where: { $0.activityType == NSUserActivityTypeBrowsingWeb }) {
            handleIncomingUserActivity(userActivity)
        }
    }

    /// 折叠可能只改变窗口尺寸而不改变尺寸类别，仍需让当前场景重新评估方向。
    func windowScene(_ windowScene: UIWindowScene, didUpdate previousCoordinateSpace: UICoordinateSpace,
                     interfaceOrientation previousInterfaceOrientation: UIInterfaceOrientation,
                     traitCollection previousTraitCollection: UITraitCollection) {
        if #available(iOS 27.0, *),
           (previousCoordinateSpace.bounds.size != windowScene.coordinateSpace.bounds.size ||
            previousTraitCollection.horizontalSizeClass != windowScene.traitCollection.horizontalSizeClass ||
            previousTraitCollection.verticalSizeClass != windowScene.traitCollection.verticalSizeClass) {
            window?.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
        }
    }

    /// 热启动 URL 处理：响应 Scheme 外部跳转、第三方授权回跳（如 Google SignIn）
    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        for context in URLContexts {
            handleIncomingUrl(context.url)
        }
    }

    /// 热启动 Universal Link 处理：响应通用链接深度跳转
    func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
        handleIncomingUserActivity(userActivity)
    }

    /// 应用场景进入前台并处于活跃状态：更新未读角标等
    func sceneDidBecomeActive(_ scene: UIScene) {
        UIApplication.shared.applicationIconBadgeNumber = -1
    }

    /// 应用场景即将进入前台活跃态：通知业务层前台恢复事件
    func sceneWillEnterForeground(_ scene: UIScene) {
        SolidlyPlateauHandler.sendAppEnterForeground()
    }

    /// 应用场景进入后台：清理轮询定时器
    func sceneDidEnterBackground(_ scene: UIScene) {
        (UIApplication.shared.delegate as? AppDelegate)?.timeInvaliate()
    }

    /// 应用场景即将失去活跃状态：刷新 iOS 系统 Widget 桌面小组件
    func sceneWillResignActive(_ scene: UIScene) {
        if #available(iOS 14.0, *) {
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    // MARK: - 内部路由分发辅助方法

    /// 统一分发外部调起的 URL（包含 Google 登录、邀请码解析与内部路由跳转）
    @discardableResult
    private func handleIncomingUrl(_ url: URL) -> Bool {
        if let appDelegate = UIApplication.shared.delegate as? AppDelegate {
            return appDelegate.handleIncomingUrl(url)
        }
        return false
    }

    /// 统一分发 Universal Link 深度链接
    @discardableResult
    private func handleIncomingUserActivity(_ userActivity: NSUserActivity) -> Bool {
        if let appDelegate = UIApplication.shared.delegate as? AppDelegate {
            return appDelegate.handleIncomingUserActivity(userActivity)
        }
        return false
    }
}
