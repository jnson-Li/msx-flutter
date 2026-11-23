import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show debugDefaultTargetPlatformOverride;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_user_center/msx_user_center_repository.dart';
import 'package:msx/msx_biz/msx_user_center/msx_model/msx_app_version_model.dart';
import 'package:msx/msx_biz/msx_user_center/msx_utils/msx_check_version.dart';
import 'package:msx/msx_biz/msx_user_center/msx_utils/msx_check_version_dialog_page.dart';
import 'package:msx/msx_biz/msx_user_center/msx_utils/msx_check_version_enum.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const packagePurpose = String.fromEnvironment('MSX_PACKAGE_PURPOSE');
  const isStorePackage = packagePurpose == 'store';
  const isTestFlight = bool.fromEnvironment('MSX_IOS_TESTFLIGHT');

  setUp(() async {
    await Lokalise.initMock();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity_status'),
      (_) async => null,
    );
  });

  Widget buildTestApp(Widget body) {
    return ProviderScope(
      child: MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: body,
          ),
        ),
      ),
    );
  }

  Widget buildTestDialog(MSXAppVersionModel model) =>
      buildTestApp(MSXCheckVersionDialogPage(model));

  group('Android 更新渠道', () {
    final channels = ['google-play', if (appFlavor == 'MSXProPlay') null];
    for (final channel in channels) {
      testWidgets('Play 更新忽略后台地址及官网兜底，安装来源为 $channel',
          (tester) async {
        final manager = MSXAppInfoManager();
        final previousAppInfo = manager.appInfo;
        manager.appInfo = MSXAppInfo(appChannel: channel, versionCode: '100');
        addTearDown(() => manager.appInfo = previousAppInfo);

        RequestOptions? request;
        final interceptors = MSXRequest().dioForTesting.interceptors;
        final interceptor = InterceptorsWrapper(onRequest: (options, handler) {
          request = options;
          handler.resolve(Response<Object>(
            requestOptions: options,
            statusCode: 200,
            data: {
              'code': 200,
              'data': {
                'build': 101,
                'version': '3.2.5',
                'url': 'https://example.com/updates/latest.apk',
              },
            },
          ));
        });
        interceptors.insert(0, interceptor);
        addTearDown(() => interceptors.remove(interceptor));
        final version = await tester.runAsync(
          () => MSXUserCenterRepository().getAppVersion(),
        );
        expect(request?.queryParameters['client'], 'android-google-play');

        final messenger = tester.binding.defaultBinaryMessenger;
        final launchedUrls = <String>[];
        messenger.setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/url_launcher'),
          (call) async {
            if (call.method == 'launch') {
              launchedUrls.add((call.arguments as Map)['url'] as String);
              return channel != null;
            }
            return true;
          },
        );
        var downloadAttempts = 0;
        messenger.setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/connectivity'),
          (_) async {
            downloadAttempts++;
            return ['none'];
          },
        );

        await tester.pumpWidget(buildTestDialog(version!));
        await tester.pumpAndSettle();
        await tester.drag(
            find.byType(MSXSlideToUpdateButton), const Offset(750, 0));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 1));

        expect(downloadAttempts, 0);
        expect(launchedUrls, [
          'https://play.google.com/store/apps/details?id=com.msx.exapp',
        ]);
      }, variant: const TargetPlatformVariant({TargetPlatform.android}));
    }

    if (appFlavor != 'MSXProPlay') {
      testWidgets('普通 Android 渠道仍可从后台地址进入 APK 下载',
          (tester) async {
        final manager = MSXAppInfoManager();
        final previousAppInfo = manager.appInfo;
        manager.appInfo = MSXAppInfo(appChannel: 'exApk');
        addTearDown(() => manager.appInfo = previousAppInfo);

        final messenger = tester.binding.defaultBinaryMessenger;
        var connectivityChecks = 0;
        messenger.setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/connectivity'),
          (_) async {
            connectivityChecks++;
            // 进入下载入口后用离线结果结束，避免启动下载或安装插件。
            return ['none'];
          },
        );

        await tester.pumpWidget(buildTestDialog(MSXAppVersionModel(
          version: '3.2.5',
          url: 'https://example.com/updates/latest.apk',
        )));
        await tester.pumpAndSettle();
        await tester.drag(
            find.byType(MSXSlideToUpdateButton), const Offset(750, 0));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 1));

        expect(connectivityChecks, 1);
      }, variant: const TargetPlatformVariant({TargetPlatform.android}));
    }
  });

  group('iOS 更新渠道', () {
    test('正式包只有在配置有效商店产品页时才返回更新', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final diagnostics = <String>[];
      final originalDebugPrint = debugPrint;
      debugPrint = (message, {wrapWidth}) {
        if (message != null && message.startsWith('iOS Store 强更已跳过')) {
          diagnostics.add(message);
        }
      };
      addTearDown(() => debugPrint = originalDebugPrint);

      const liveUrl = 'https://apps.apple.com/app/id1234567890';
      final response = <String, Object?>{
        'build': 101,
        'alertType': 0,
        'url': 'https://apps.apple.com/us/app/id1234567890',
      };
      final interceptors = MSXRequest().dioForTesting.interceptors;
      final interceptor = InterceptorsWrapper(onRequest: (options, handler) {
        handler.resolve(Response<Object>(
          requestOptions: options,
          statusCode: 200,
          data: {'code': 200, 'data': response},
        ));
      });
      interceptors.insert(0, interceptor);
      addTearDown(() => interceptors.remove(interceptor));

      for (final invalid in [
        null,
        '',
        false,
        'https://apps.apple.com.evil.example/app/id1234567890',
        'https://apps.apple.com@evil.example/app/id1234567890',
        'http://apps.apple.com/app/id1234567890',
        'https://apps.apple.com/search',
      ]) {
        response['appStoreUrl'] = invalid;
        final version = await MSXUserCenterRepository().getAppVersion();
        expect(version?.build, isStorePackage ? isNull : 101, reason: '$invalid');
        if (isStorePackage) {
          expect(diagnostics.removeLast(),
              'iOS Store 强更已跳过：商店产品页缺失或无效（目标 build 101）');
        }
      }

      response['appStoreUrl'] = liveUrl;
      final available = await MSXUserCenterRepository().getAppVersion();
      expect(available?.build, 101);
      expect(available?.alertType, 0);
      expect(diagnostics, isEmpty);
    });

    if (isStorePackage) {
      testWidgets('首发前首页不弹强更，后台配置产品页后同一安装包恢复强更',
          (tester) async {
        final appInfoManager = MSXAppInfoManager();
        final previousAppInfo = appInfoManager.appInfo;
        appInfoManager.appInfo = MSXAppInfo(versionCode: '100');
        addTearDown(() => appInfoManager.appInfo = previousAppInfo);

        final response = <String, Object?>{
          'build': 101,
          'version': '3.2.5',
          'alertType': 0,
          'url': 'https://apps.apple.com/us/app/id1234567890',
        };
        final interceptors = MSXRequest().dioForTesting.interceptors;
        final interceptor = InterceptorsWrapper(onRequest: (options, handler) {
          handler.resolve(Response<Object>(
            requestOptions: options,
            statusCode: 200,
            data: {'code': 200, 'data': response},
          ));
        });
        interceptors.insert(0, interceptor);
        addTearDown(() => interceptors.remove(interceptor));

        late BuildContext pageContext;
        await tester.pumpWidget(buildTestApp(Builder(
          builder: (context) {
            pageContext = context;
            return const Text('首页');
          },
        )));
        await tester.pumpAndSettle();

        Future<void> checkFromHome() async {
          await tester.runAsync(() => MSXCheckVersionUtils()
              .checkVersion(pageContext, MSXCheckVersionType.home));
          await tester.pumpAndSettle();
        }

        await checkFromHome();
        expect(find.text('首页').hitTestable(), findsOneWidget);
        expect(find.byType(MSXCheckVersionDialogPage), findsNothing);
        expect(isCheckVersionDialogShowing, isFalse);

        response['appStoreUrl'] = 'https://apps.apple.com/app/id1234567890';
        await checkFromHome();
        expect(find.byType(MSXCheckVersionDialogPage), findsOneWidget);
        expect(find.text('V3.2.5'), findsOneWidget);
        expect(isCheckVersionDialogShowing, isTrue);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(MSXCheckVersionDialogPage), findsOneWidget);
        Navigator.of(pageContext).pop();
        await tester.pumpAndSettle();
        // 弹窗 Future 由 runAsync 创建，其完成回调在真实事件循环中执行。
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        expect(find.byType(MSXCheckVersionDialogPage), findsNothing);
        expect(isCheckVersionDialogShowing, isFalse);
      }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));
    }

    test('iOS 各分发渠道都发送 client=ios，并保留 build 参数', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      final appInfoManager = MSXAppInfoManager();
      final previousAppInfo = appInfoManager.appInfo;
      final channel = resolveAppChannel(isAndroid: false, isIOS: true);
      appInfoManager.appInfo = MSXAppInfo(
        appChannel: channel,
        versionCode: '100',
      );
      addTearDown(() => appInfoManager.appInfo = previousAppInfo);

      RequestOptions? request;
      final interceptors = MSXRequest().dioForTesting.interceptors;
      final interceptor = InterceptorsWrapper(onRequest: (options, handler) {
        request = options;
        handler.resolve(Response<Object>(
          requestOptions: options,
          statusCode: 200,
          data: {
            'code': 200,
            'data': {
              'build': 101,
              'appStoreUrl': 'https://apps.apple.com/app/id1234567890',
            },
          },
        ));
      });
      interceptors.insert(0, interceptor);
      addTearDown(() => interceptors.remove(interceptor));

      final version = await MSXUserCenterRepository().getAppVersion();

      expect(request?.method, 'GET');
      expect(request?.uri.path, '/ex/app/public/app-info/version');
      if (isStorePackage) {
        expect(channel, 'apple-store');
      } else if (isTestFlight) {
        expect(channel, 'testflight');
      } else {
        expect(channel, packagePurpose == 'internal' ? 'AdHoc' : 'ipa');
      }
      expect(request?.queryParameters['client'], 'ios');
      expect(request?.queryParameters['build'], '100');
      expect(version?.build, 101);
    });

    for (final url in [
      null,
      'https://example.com/internal/install',
      'itms-beta://testflight',
    ]) {
      testWidgets('更新滑块处理服务端地址 $url', (tester) async {
        const launcher = MethodChannel('plugins.flutter.io/url_launcher');
        final messenger = tester.binding.defaultBinaryMessenger;
        final launchedUrls = <String>[];
        messenger.setMockMethodCallHandler(launcher, (call) async {
          if (call.method == 'canLaunch') return true;
          if (call.method == 'launch') {
            launchedUrls.add((call.arguments as Map)['url'] as String);
            // 正式包唤起失败时也不能跳转服务端地址或官网。
            return !isStorePackage || url != 'itms-beta://testflight';
          }
          return null;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(launcher, null));

        await tester.pumpWidget(buildTestDialog(MSXAppVersionModel(
          version: '3.2.5',
          alertType: 0,
          url: url,
          appStoreUrl: 'https://apps.apple.com/sg/app/update/id1234567890',
        )));
        await tester.pumpAndSettle();
        await tester.drag(
            find.byType(MSXSlideToUpdateButton), const Offset(750, 0));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 1));

        if (isStorePackage) {
          expect(launchedUrls, [
            'https://apps.apple.com/app/id1234567890',
          ]);
        } else if (url == null) {
          expect(Uri.parse(launchedUrls.single).path, endsWith('/app'));
        } else {
          expect(launchedUrls, [url]);
        }
      }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));
    }
  });

  testWidgets('展示版本号、更新内容与滑动更新样式按钮', (tester) async {
    final model = MSXAppVersionModel(
      version: '3.2.3',
      description: '优化系统性能并修复若干已知缺陷。',
      alertType: 1,
    );

    await tester.pumpWidget(buildTestDialog(model));
    await tester.pumpAndSettle();

    expect(find.text('更新 App，体验最新版本'), findsOneWidget);
    expect(find.text('V3.2.3'), findsOneWidget);
    expect(find.text('更新内容'), findsOneWidget);
    expect(find.text('优化系统性能并修复若干已知缺陷。'), findsOneWidget);
    expect(find.text('滑动更新'), findsOneWidget);
    // alertType != 0 时底部关闭按钮存在
    expect(find.byType(InkWell), findsWidgets);
  });

  testWidgets('描述为空时使用默认文案兜底', (tester) async {
    final model = MSXAppVersionModel(
      version: '3.2.4',
      description: '',
      alertType: 1,
    );

    await tester.pumpWidget(buildTestDialog(model));
    await tester.pumpAndSettle();

    expect(find.text('我们优化了性能并修复了部分问题。立即更新App，获取最新版MSX。'), findsOneWidget);
  });

  testWidgets('强制更新时隐藏底部关闭按钮', (tester) async {
    final forceModel = MSXAppVersionModel(
      version: '3.2.5',
      description: '紧急修复',
      alertType: 0,
    );

    await tester.pumpWidget(buildTestDialog(forceModel));
    await tester.pumpAndSettle();

    expect(find.byType(SizedBox), findsWidgets);
  });

  testWidgets('滑块拖拽超过阈值触发成功回调', (tester) async {
    var successCalled = false;
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 320,
                child: MSXSlideToUpdateButton(
                  text: '滑动更新',
                  isDownloading: false,
                  downloadProgress: 0.0,
                  onSlideSuccess: () {
                    successCalled = true;
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 拖拽超过阈值（向右滑动 280 像素）
    await tester.drag(
        find.byType(MSXSlideToUpdateButton), const Offset(280, 0));
    await tester.pumpAndSettle();

    expect(successCalled, isTrue);
    // 等待未进入下载时的自动复位计时器执行完毕
    await tester.pump(const Duration(milliseconds: 600));
  });

  testWidgets('滑块未超过阈值回弹且不触发回调', (tester) async {
    var successCalled = false;
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 320,
                child: MSXSlideToUpdateButton(
                  text: '滑动更新',
                  isDownloading: false,
                  downloadProgress: 0.0,
                  onSlideSuccess: () {
                    successCalled = true;
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 微小拖拽未达 85% 阈值（向右滑动 30 像素）
    await tester.drag(find.byType(MSXSlideToUpdateButton), const Offset(30, 0));
    await tester.pumpAndSettle();

    expect(successCalled, isFalse);
    expect(find.text('滑动更新'), findsOneWidget);
  });

  testWidgets('下载中展示进度且不可再拖拽触发', (tester) async {
    var successCalled = false;
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 320,
                child: MSXSlideToUpdateButton(
                  text: '滑动更新',
                  isDownloading: true,
                  downloadProgress: 0.45,
                  onSlideSuccess: () {
                    successCalled = true;
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('滑动更新 (45%)'), findsOneWidget);
    await tester.drag(
        find.byType(MSXSlideToUpdateButton), const Offset(280, 0));
    await tester.pumpAndSettle();

    expect(successCalled, isFalse);
  });

  testWidgets('滑块滑动至最右端或下载中时绿色覆盖层充满整条轨道', (tester) async {
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 300,
                child: MSXSlideToUpdateButton(
                  text: '滑动更新',
                  isDownloading: true,
                  downloadProgress: 1.0,
                  onSlideSuccess: () {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 查找荧光绿填充层 Positioned widget，其 width 应该等于总宽度 300
    final positionedFinder = find.byWidgetPredicate(
      (widget) => widget is Positioned && widget.width == 300.0,
    );
    expect(positionedFinder, findsOneWidget);
  });

  testWidgets('触发成功但未进入下载时，滑块在延迟后自动复位至起点并可再次滑动', (tester) async {
    var triggerCount = 0;
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 320,
                child: MSXSlideToUpdateButton(
                  text: '滑动更新',
                  isDownloading: false,
                  downloadProgress: 0.0,
                  onSlideSuccess: () {
                    triggerCount++;
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 第一次拖拽到右侧
    await tester.drag(
        find.byType(MSXSlideToUpdateButton), const Offset(280, 0));
    await tester.pumpAndSettle();
    expect(triggerCount, 1);

    // 500ms 后自动回弹复位
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    // 验证手柄回到左侧起点（left 为 6.0）
    final thumbPositionedFinder = find.byWidgetPredicate(
      (widget) => widget is Positioned && widget.left == 6.0,
    );
    expect(thumbPositionedFinder, findsOneWidget);

    // 再次拖拽，能够再次成功触发
    await tester.drag(
        find.byType(MSXSlideToUpdateButton), const Offset(280, 0));
    await tester.pumpAndSettle();
    expect(triggerCount, 2);

    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
  });

  testWidgets('长日志文本受限在最大高度且支持滚动，不引发小屏溢出', (tester) async {
    // 构造超长 40 行更新日志
    final longDescription =
        List.generate(40, (i) => '更新条目 $i：详细功能说明与已知问题修复。').join('\n');
    final model = MSXAppVersionModel(
      version: '3.3.0',
      description: longDescription,
      alertType: 1,
    );

    // 设置小屏尺寸（360 x 600）
    tester.view.physicalSize = const Size(360, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestDialog(model));
    await tester.pumpAndSettle();

    // 验证无任何异常抛出
    expect(tester.takeException(), isNull);
    // 验证存在 SingleChildScrollView 可滚动区域
    expect(find.byType(SingleChildScrollView), findsWidgets);
    // 验证包含 ConstrainedBox 且最大高度限制为 120
    final constrainedFinder = find.byWidgetPredicate(
      (widget) =>
          widget is ConstrainedBox && widget.constraints.maxHeight == 120.0,
    );
    expect(constrainedFinder, findsOneWidget);
  });

  testWidgets('轻触滑块执行微动提示，不误触发升级回调', (tester) async {
    var successCalled = false;
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 320,
                child: MSXSlideToUpdateButton(
                  text: '滑动更新',
                  isDownloading: false,
                  downloadProgress: 0.0,
                  onSlideSuccess: () {
                    successCalled = true;
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 点击滑块
    await tester.tap(find.byType(MSXSlideToUpdateButton));
    await tester.pump();
    // 动画推进
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pumpAndSettle();

    expect(successCalled, isFalse);
  });

  testWidgets('屏幕阅读器用户可通过语义双击操作成功触发升级回调', (tester) async {
    final semantics = tester.ensureSemantics();
    var successCalled = false;
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 320,
                child: MSXSlideToUpdateButton(
                  text: '滑动更新',
                  isDownloading: false,
                  downloadProgress: 0.0,
                  onSlideSuccess: () {
                    successCalled = true;
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 屏幕阅读器执行语义激活操作（模拟 TalkBack/VoiceOver 双击）
    tester.semantics.tap(find.semantics.byLabel('滑动更新'));
    await tester.pumpAndSettle();

    expect(successCalled, isTrue);

    // 等待未进入下载时的自动复位计时器
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    semantics.dispose();
  });

  testWidgets('下载中屏幕阅读器语义按钮处于禁用状态', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 320,
                child: MSXSlideToUpdateButton(
                  text: '滑动更新',
                  isDownloading: true,
                  downloadProgress: 0.5,
                  onSlideSuccess: () {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 验证找到语义节点，且下载中无 tap 动作
    final node = tester.getSemantics(find.bySemanticsLabel('滑动更新'));
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);

    semantics.dispose();
  });
}
