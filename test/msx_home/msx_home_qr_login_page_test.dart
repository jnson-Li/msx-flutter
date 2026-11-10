import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_home/msx_home_login_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  setUp(() async {
    await Lokalise.initMock();
  });

  // 统一主题与本地化宿主，覆盖亮色和深色两种主题下的扫码登录结果页。
  Widget buildPage(MSXHomeLoginPage page, {bool dark = false}) {
    return MSXAppTheme(
      theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: page,
      ),
    );
  }

  group('扫码登录确认页', () {
    for (final dark in [false, true]) {
      testWidgets('成功态展示网页登录提示、客户端信息与确认/取消操作 dark=$dark', (tester) async {
        await tester.pumpWidget(buildPage(
          const MSXHomeLoginPage(
            isSuccress: true,
            qrKey: 'qr-key',
            privateKey: 'private-key',
            clientIp: '10.0.0.1',
            clientIpAddr: '中国-广东-深圳',
            clientDeviceName: 'iPhone 15 Pro',
          ),
          dark: dark,
        ));
        await tester.pumpAndSettle();

        // 导航栏与正文标题
        expect(find.text('扫码登录'), findsOneWidget);
        expect(find.text('MSX 网页版登录确认'), findsOneWidget);

        // 三项客户端信息及其真实值，用于用户核对本次登录来源
        expect(find.text('IP 地址'), findsOneWidget);
        expect(find.text('10.0.0.1'), findsOneWidget);
        expect(find.text('所在地'), findsOneWidget);
        expect(find.text('中国-广东-深圳'), findsOneWidget);
        expect(find.text('设备'), findsOneWidget);
        expect(find.text('iPhone 15 Pro'), findsOneWidget);

        // 底部确认登录与取消两个操作入口
        expect(find.text('确认登录'), findsOneWidget);
        expect(find.text('取消'), findsOneWidget);
      });
    }

    testWidgets('客户端信息缺失时统一展示占位符', (tester) async {
      await tester.pumpWidget(buildPage(const MSXHomeLoginPage(
        isSuccress: true,
        qrKey: 'qr-key',
        privateKey: 'private-key',
      )));
      await tester.pumpAndSettle();

      expect(find.text('IP 地址'), findsOneWidget);
      expect(find.text('所在地'), findsOneWidget);
      expect(find.text('设备'), findsOneWidget);
      // 三项信息均未下发时都显示 '-'，避免出现空白行
      expect(find.text('-'), findsNWidgets(3));
      expect(find.text('确认登录'), findsOneWidget);
      expect(find.text('取消'), findsOneWidget);
    });

    testWidgets('失败态展示登录失败提示且不提供确认登录操作', (tester) async {
      await tester.pumpWidget(buildPage(const MSXHomeLoginPage(
        isSuccress: false,
      )));
      await tester.pumpAndSettle();

      expect(find.text('登录失败'), findsOneWidget);
      expect(find.text('二维码已失效或扫描功能出现故障'), findsOneWidget);
      expect(find.text('确认登录'), findsNothing);
      expect(find.text('取消'), findsNothing);
      expect(find.text('MSX 网页版登录确认'), findsNothing);
    });
  });

  group('扫码登录结果页路由参数', () {
    test('私钥包含 URL 特殊字符时，路由解析后可还原原标题内容', () {
      const privateKey = 'MIIEvQ+/aBc==';

      final location = MSXRouterManifest.qrLoginPage(
        isSuccess: true,
        qrKey: 'qr-key-1',
        privateKey: privateKey,
        clientIp: '10.0.0.1',
        clientIpAddr: '广东',
        clientDeviceName: 'iPhone 15 Pro',
      );
      final uri = Uri.parse(location);

      expect(uri.path, MSXRouterManifest.qrLoginPath);
      expect(uri.queryParameters['isSuccess'], '1');
      expect(uri.queryParameters['qrKey'], 'qr-key-1');
      // 私钥必须先编码再拼入路由，否则 + / = 会被查询串拆分或改写
      expect(uri.queryParameters['privateKey'], privateKey);
      expect(uri.queryParameters['clientIp'], '10.0.0.1');
    });

    test('失败态路由不携带登录成功标记', () {
      final location = MSXRouterManifest.qrLoginPage(isSuccess: false);
      final uri = Uri.parse(location);

      expect(uri.path, MSXRouterManifest.qrLoginPath);
      expect(uri.queryParameters['isSuccess'], '0');
    });
  });
}
