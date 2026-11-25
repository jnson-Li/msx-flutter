import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_item_card.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_quota/msx_quota_rwa_currency.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_image.dart';

/// 不访问网络的币种目录：数据由测试直接给定，并记录加载次数。
MSXQuotaRwaCurrencyDirectory _directory(
  Map<String, MSXCurrencyConfig> currencies, {
  List<int>? loads,
}) {
  return MSXQuotaRwaCurrencyDirectory(
    fetch: () async {
      loads?.add(1);
      return currencies;
    },
    sharedCurrencies: () => null,
  );
}

MSXCurrencyConfig _config(String logo) => MSXCurrencyConfig(logo: logo);

void main() {
  setUp(() async {
    await Lokalise.initMock();
  });

  Future<void> mountLogo(
    WidgetTester tester,
    String symbol,
    MSXQuotaRwaCurrencyDirectory directory,
  ) async {
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          body: MSXCorporateActionCompanyLogo(
              symbol: symbol, directory: directory),
        ),
      ),
    ));
    await tester.pump();
  }

  const networkKey = ValueKey('corporate_action_company_logo_network');
  const fallbackKey = ValueKey('corporate_action_company_logo_fallback');

  group('公司 logo', () {
    testWidgets('币种配置里有 logo 时展示网络图，尺寸 24', (tester) async {
      final directory =
          _directory({'nvda': _config('https://example.invalid/nvda.png')});
      await mountLogo(tester, 'NVDA', directory);
      await tester.pump();

      expect(find.byKey(networkKey), findsOneWidget);
      expect(find.byType(MSXJCNetWorkImage), findsOneWidget);
      final image =
          tester.widget<MSXJCNetWorkImage>(find.byType(MSXJCNetWorkImage));
      expect(image.imageUrl, 'https://example.invalid/nvda.png');
      expect(image.isCircle, isTrue);
      expect(tester.getSize(find.byKey(networkKey)), const Size(24, 24));
      // 图片还在下载时，网络图内部的占位就是首字母兜底，不会出现空白
      expect(
          find.descendant(
              of: find.byKey(networkKey), matching: find.byKey(fallbackKey)),
          findsOneWidget);
    });

    testWidgets('币种配置里没有该公司时显示灰底首字母', (tester) async {
      final directory =
          _directory({'aapl': _config('https://x.invalid/a.png')});
      await mountLogo(tester, 'NVDA', directory);
      await tester.pump();

      expect(find.byKey(networkKey), findsNothing);
      expect(find.byKey(fallbackKey), findsOneWidget);
      expect(find.text('N'), findsOneWidget);
    });

    testWidgets('logo 为空字符串时按没有 logo 处理', (tester) async {
      final directory = _directory({'nvda': _config('  ')});
      await mountLogo(tester, 'NVDA', directory);
      await tester.pump();

      expect(find.byKey(networkKey), findsNothing);
      expect(find.byKey(fallbackKey), findsOneWidget);
    });

    testWidgets('币种配置还没到达时先显示首字母，到达后换成网络图', (tester) async {
      final directory = MSXQuotaRwaCurrencyDirectory(
        fetch: () async {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          return {'nvda': _config('https://example.invalid/nvda.png')};
        },
        sharedCurrencies: () => null,
      );
      await mountLogo(tester, 'NVDA', directory);
      expect(find.byKey(fallbackKey), findsOneWidget);
      expect(find.byKey(networkKey), findsNothing);

      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(networkKey), findsOneWidget);
      expect(find.byType(MSXJCNetWorkImage), findsOneWidget);
    });

    testWidgets('有内置矢量图标的公司在没有网络 logo 时使用内置图标', (tester) async {
      await mountLogo(tester, 'AAPL', _directory(const {}));
      await tester.pump();

      expect(find.byKey(networkKey), findsNothing);
      expect(find.byKey(fallbackKey), findsNothing);
      expect(MSXCorporateActionItemCard.logoAssetOf('AAPL'), isNotNull);
    });

    testWidgets('网络 logo 优先于内置图标', (tester) async {
      final directory =
          _directory({'aapl': _config('https://example.invalid/aapl.png')});
      await mountLogo(tester, 'AAPL', directory);
      await tester.pump();

      expect(find.byKey(networkKey), findsOneWidget);
    });

    testWidgets('币种配置加载失败时不崩溃，退回首字母', (tester) async {
      final directory = MSXQuotaRwaCurrencyDirectory(
        fetch: () async => throw StateError('模拟币种配置失败'),
        sharedCurrencies: () => null,
      );
      await mountLogo(tester, 'NVDA', directory);
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byKey(fallbackKey), findsOneWidget);
    });

    testWidgets('多张卡片复用同一个目录，只请求一次币种配置', (tester) async {
      final loads = <int>[];
      final directory = _directory({
        'nvda': _config('https://example.invalid/nvda.png'),
        'tsla': _config('https://example.invalid/tsla.png'),
      }, loads: loads);
      await tester.pumpWidget(MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: Column(children: [
              MSXCorporateActionCompanyLogo(
                  symbol: 'NVDA', directory: directory),
              MSXCorporateActionCompanyLogo(
                  symbol: 'TSLA', directory: directory),
            ]),
          ),
        ),
      ));
      await tester.pump();
      await tester.pump();

      expect(loads.length, 1);
      expect(find.byKey(networkKey), findsNWidgets(2));
    });
  });
}
