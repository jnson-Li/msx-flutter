import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_user_center/msx_about_jc_page.dart';
import 'package:msx/msx_biz/msx_user_center/msx_model/msx_app_version_model.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  setUp(() async {
    await Lokalise.initMock();
    PackageInfo.setMockInitialValues(
        appName: 'MSX',
        packageName: 'com.dac.msx',
        version: '1.10.1',
        buildNumber: '1794571680',
        buildSignature: '');
    final previous = MSXAppInfoManager().appInfo;
    // 与安装包不一致的缓存不得覆盖版本标签。
    MSXAppInfoManager().appInfo =
        MSXAppInfo(versionName: '0.0.1', versionCode: '1');
    addTearDown(() => MSXAppInfoManager().appInfo = previous);
  });

  Future<void> mount(WidgetTester tester, Widget page) async {
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
          theme: MSXJCThemeData.light,
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: page),
    ));
    await tester.pumpAndSettle();
  }

  for (final sequence in ['16894', '']) {
    for (final fails in [false, true]) {
      testWidgets('真实关于页 sequence=$sequence 更新检查失败=$fails 保留本包完整版本',
          (tester) async {
        final response = Completer<MSXAppVersionModel?>();
        final expected = sequence.isEmpty
            ? '1.10.1(1794571680)'
            : '1.10.1.16894(1794571680)';
        await mount(
            tester, _Page(sequence: sequence, response: response.future));
        expect(find.text(expected), findsOneWidget);
        expect(find.text('V1.10.1'), findsOneWidget);
        if (fails) {
          response.completeError(StateError('fixture offline'));
        } else {
          response.complete(
              MSXAppVersionModel(version: '9.9.9', build: 2000000000));
        }
        await tester.pumpAndSettle();
        expect(find.text(expected), findsOneWidget);
        expect(find.text('V1.10.1'), findsOneWidget);
        expect(find.textContaining('9.9.9'), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets('关于页销毁后忽略在途检查更新结果', (tester) async {
    final response = Completer<MSXAppVersionModel?>();
    await mount(tester, _Page(sequence: '16894', response: response.future));
    await tester.pumpWidget(const SizedBox());
    response.complete(MSXAppVersionModel(build: 2000000000));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('关于页品牌区仅保留图标的点击入口', (tester) async {
    await mount(tester, _Page(sequence: '', response: Future.value(null)));

    final tapHandlers = find.byWidgetPredicate(
      (widget) =>
          (widget is InkWell && widget.onTap != null) ||
          (widget is GestureDetector && widget.onTap != null),
    );
    expect(
      find.ancestor(of: find.text('MSX'), matching: tapHandlers),
      findsNothing,
    );
    expect(
      find.ancestor(
        of: find.image(const AssetImage('assets/images/logo/app_icon.png')),
        matching: tapHandlers,
      ),
      findsOneWidget,
    );
  });
}

class _Page extends MSXAboutJCPage {
  const _Page({required this.sequence, required this.response});
  final String sequence;
  final Future<MSXAppVersionModel?> response;
  @override
  _State createState() => _State();
}

// 保留真实 initState、异步版本更新和完整布局；仅隔离检查更新请求与编译参数。
class _State extends MSXAboutJCPageState {
  @override
  String get displayBuildSequence => (widget as _Page).sequence;
  @override
  Future<MSXAppVersionModel?> requestAppVersion() => (widget as _Page).response;
}
