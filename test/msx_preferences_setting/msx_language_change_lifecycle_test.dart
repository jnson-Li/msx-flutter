import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_preferences_setting/msx_ui/msx_lan_change_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  const analyticsChannel = MethodChannel('sensors_analytics_flutter_plugin');
  setUp(() async {
    await Lokalise.initMock();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(analyticsChannel, (_) async => null);
    EasyLoading.instance.animationDuration = Duration.zero;
  });

  // 连日志中的 FlutterError 也必须检查，防止通过 catch 掩盖销毁后 setState。
  // 保留原日志输出，不依赖测试专用的日志包或静默吞掉真实业务异常。
  void lifecycleTest(String name, Future<void> Function(WidgetTester) run) {
    testWidgets(name, (tester) async {
      final lifecycleErrors = <String>[];
      await runZoned(
        () => run(tester),
        zoneSpecification: ZoneSpecification(
          print: (self, parent, zone, message) {
            if (message.contains('FlutterError')) lifecycleErrors.add(message);
            parent.print(zone, message);
          },
        ),
      );
      expect(lifecycleErrors, isEmpty);
    });
  }

  // 使用真实页面和 loading；只替换 MMKV、网络及全局语言更新，避免依赖登录或原生服务。
  Future<ValueNotifier<Widget>> showPage(
    WidgetTester tester,
    MSXLanChangePage page,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final currentPage = ValueNotifier<Widget>(page);
    addTearDown(currentPage.dispose);
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        builder: EasyLoading.init(),
        home: ValueListenableBuilder<Widget>(
          valueListenable: currentPage,
          builder: (_, child, __) => child,
        ),
      ),
    ));
    await tester.pumpAndSettle();
    return currentPage;
  }

  lifecycleTest('读取语言完成前退出，不更新已销毁 State', (tester) async {
    final language = Completer<String>();
    final page = await showPage(
      tester,
      MSXLanChangePage(loadCurrentLanguage: () => language.future),
    );
    page.value = const SizedBox.shrink();
    await tester.pump();
    language.complete('zh_CN');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  lifecycleTest('刷新配置期间退出，迟到结果不再切换语言', (tester) async {
    final refresh = Completer<void>();
    var changes = 0;
    final page = await showPage(
      tester,
      MSXLanChangePage(
        loadCurrentLanguage: () async => 'en',
        refreshCurrencyConfig: () => refresh.future,
        applyLanguage: (_) async {
          changes++;
          return true;
        },
      ),
    );
    await tester.tap(find.text('简体中文'));
    await tester.pump();
    page.value = const SizedBox.shrink();
    await tester.pump();
    refresh.complete();
    await tester.pumpAndSettle();
    expect(changes, 0);
    expect(EasyLoading.isShow, isFalse);
    expect(tester.takeException(), isNull);
  });

  lifecycleTest('全局语言重建页面后，旧任务不再使用旧 context 返回', (tester) async {
    final change = Completer<bool>();
    var changes = 0;
    final page = await showPage(
      tester,
      MSXLanChangePage(
        key: const ValueKey('old-language-page'),
        loadCurrentLanguage: () async => 'en',
        refreshCurrencyConfig: () async {},
        applyLanguage: (_) {
          changes++;
          return change.future;
        },
      ),
    );
    await tester.tap(find.text('简体中文'));
    await tester.pump();
    page.value = MSXLanChangePage(
      key: const ValueKey('rebuilt-language-page'),
      loadCurrentLanguage: () async => 'zh_CN',
    );
    await tester.pump();
    change.complete(true);
    await tester.pumpAndSettle();
    expect(changes, 1);
    expect(find.byKey(const ValueKey('rebuilt-language-page')), findsOneWidget);
    expect(EasyLoading.isShow, isFalse);
    expect(tester.takeException(), isNull);
  });

  lifecycleTest('连续点击只执行一次，并保留新的语言选择', (tester) async {
    final refresh = Completer<void>();
    var refreshes = 0;
    final selected = <String>[];
    final key = GlobalKey<MSXLanChangePageState>();
    await showPage(
      tester,
      MSXLanChangePage(
        key: key,
        loadCurrentLanguage: () async => 'en',
        refreshCurrencyConfig: () {
          refreshes++;
          return refresh.future;
        },
        applyLanguage: (language) async {
          selected.add(language.keyValue);
          return true;
        },
      ),
    );
    await tester.tap(find.text('简体中文'));
    await tester.pump();
    await tester.tap(find.text('日本語'));
    await tester.pump();
    refresh.complete();
    await tester.pumpAndSettle();
    expect(refreshes, 1);
    expect(selected, ['zh_CN']);
    expect(key.currentState!.currentLanKeyValue, 'zh_CN');
    expect(EasyLoading.isShow, isFalse);
    expect(tester.takeException(), isNull);
  });

  lifecycleTest('退出后刷新失败，不出现旧页面错误或遗留 loading', (tester) async {
    final refresh = Completer<void>();
    final page = await showPage(
      tester,
      MSXLanChangePage(
        loadCurrentLanguage: () async => 'en',
        refreshCurrencyConfig: () => refresh.future,
        applyLanguage: (_) async => true,
      ),
    );
    await tester.tap(find.text('简体中文'));
    await tester.pump();
    page.value = const SizedBox.shrink();
    await tester.pump();
    refresh.completeError(StateError('fixture refresh failure'));
    await tester.pumpAndSettle();
    expect(EasyLoading.isShow, isFalse);
    expect(tester.takeException(), isNull);
  });

  lifecycleTest('初始化的 cn 别名正常勾选中文，点击当前语言不发起请求', (tester) async {
    var refreshes = 0;
    final key = GlobalKey<MSXLanChangePageState>();
    await showPage(
      tester,
      MSXLanChangePage(
        key: key,
        loadCurrentLanguage: () async => 'cn',
        refreshCurrencyConfig: () async => refreshes++,
      ),
    );
    expect(key.currentState!.currentLanKeyValue, 'zh_CN');
    await tester.tap(find.text('简体中文'));
    await tester.pumpAndSettle();
    expect(refreshes, 0);
    expect(EasyLoading.isShow, isFalse);
    expect(tester.takeException(), isNull);
  });

  lifecycleTest('迟到的初始化结果不覆盖已经切换成功的语言', (tester) async {
    final initialLanguage = Completer<String>();
    final key = GlobalKey<MSXLanChangePageState>();
    await showPage(
      tester,
      MSXLanChangePage(
        key: key,
        loadCurrentLanguage: () => initialLanguage.future,
        refreshCurrencyConfig: () async {},
        applyLanguage: (_) async => true,
      ),
    );
    await tester.tap(find.text('简体中文'));
    await tester.pumpAndSettle();
    expect(key.currentState!.currentLanKeyValue, 'zh_CN');
    initialLanguage.complete('en');
    await tester.pumpAndSettle();
    expect(key.currentState!.currentLanKeyValue, 'zh_CN');
    expect(tester.takeException(), isNull);
  });

  lifecycleTest('刷新失败后释放 loading 和切换锁，允许再次选择', (tester) async {
    var refreshes = 0;
    var changes = 0;
    final key = GlobalKey<MSXLanChangePageState>();
    await showPage(
      tester,
      MSXLanChangePage(
        key: key,
        loadCurrentLanguage: () async => 'en',
        refreshCurrencyConfig: () async {
          if (++refreshes == 1) throw StateError('fixture refresh failure');
        },
        applyLanguage: (_) async {
          changes++;
          return true;
        },
      ),
    );
    await tester.tap(find.text('简体中文'));
    await tester.pumpAndSettle();
    expect(key.currentState!.currentLanKeyValue, 'en');
    expect(EasyLoading.isShow, isFalse);
    await tester.tap(find.text('简体中文'));
    await tester.pumpAndSettle();
    expect(refreshes, 2);
    expect(changes, 1);
    expect(key.currentState!.currentLanKeyValue, 'zh_CN');
    expect(EasyLoading.isShow, isFalse);
    expect(tester.takeException(), isNull);
  });

  // 历史接口代码和标准 Locale 必须指向同一选择，重复点击不得再次刷新配置。
  for (final entry in {'hk': 'zh_TW', 'in': 'id', 'id': 'id'}.entries) {
    lifecycleTest('${entry.key} 缓存匹配标准语言，重复选择不刷新', (tester) async {
      var refreshes = 0;
      final key = GlobalKey<MSXLanChangePageState>();
      await showPage(tester, MSXLanChangePage(
        key: key,
        loadCurrentLanguage: () async => entry.key,
        refreshCurrencyConfig: () async => refreshes++,
      ));
      expect(key.currentState!.currentLanKeyValue, entry.value);
      final language = MSXLanModel.getAllLan()
          .firstWhere((item) => item.keyValue == entry.value);
      await tester.ensureVisible(find.text(language.content));
      await tester.tap(find.text(language.content));
      await tester.pumpAndSettle();
      expect(refreshes, 0);
      expect(EasyLoading.isShow, isFalse);
      expect(tester.takeException(), isNull);
    });
  }

}
