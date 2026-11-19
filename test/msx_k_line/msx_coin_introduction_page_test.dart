import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_k_line/msx_coin_introduction_page.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

/// 记录三个接口被调用的币种，并按需返回固定数据，隔离真实网络。
class _FakeSource {
  _FakeSource({
    this.supported,
    this.supportedError = false,
    this.overview,
    this.info,
  });

  final bool? supported;
  final bool supportedError;
  final MSXCurrencyOverview? overview;
  final MSXCurrencyInfo? info;

  final supportedCalls = <String>[];
  final overviewCalls = <String>[];
  final infoCalls = <String>[];

  MSXCoinIntroductionDataSource get dataSource => MSXCoinIntroductionDataSource(
        supported: (currency) async {
          supportedCalls.add(currency);
          if (supportedError) throw StateError('supported failed');
          return supported;
        },
        overview: (currency) async {
          overviewCalls.add(currency);
          return overview;
        },
        info: (currency) async {
          infoCalls.add(currency);
          return info;
        },
        // 不读取全局币种配置，避免缓存缺失时触发真实网络刷新。
        currencyConfig: (_) => null,
        convertUsd: (_) => null,
      );
}

MSXCurrencyOverview _overview({String? desc}) => MSXCurrencyOverview.fromJson({
      'currencyName': 'btc',
      'marketRank': 1,
      'marketCap': '1000',
      'desc': desc,
    });

MSXCurrencyInfo _info({String? introduction}) => MSXCurrencyInfo(
      currency: 'btc',
      introduction: introduction,
    );

void main() {
  setUp(() async {
    await Lokalise.initMock();
  });

  Future<void> mount(
    WidgetTester tester,
    MSXCoinIntroductionDataSource dataSource, {
    String coin = 'btc',
    MSXCoinIntroductionController? controller,
    Locale locale = const Locale('zh', 'CN'),
  }) async {
    await tester.pumpWidget(ProviderScope(
      child: MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: SizedBox(
              height: 1200,
              child: MSXCoinIntroductionPage(
                coin: coin,
                controller: controller,
                dataSource: dataSource,
              ),
            ),
          ),
        ),
      ),
    ));
    // 骨架屏动画不会静止，只推进有限帧让异步结果落地。
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  const description = ValueKey('coin_description_empty');
  const introduction = ValueKey('coin_introduction_empty');

  group('三个接口始终都请求', () {
    for (final supported in <bool?>[true, false, null]) {
      testWidgets('supported=$supported 时概览和自配信息都会请求', (tester) async {
        final fake = _FakeSource(supported: supported);
        await mount(tester, fake.dataSource);

        expect(fake.supportedCalls, ['btc']);
        expect(fake.overviewCalls, ['btc']);
        expect(fake.infoCalls, ['btc']);
      });
    }

    testWidgets('supported 请求失败时仍请求两个接口并显示自配版', (tester) async {
      final fake = _FakeSource(supportedError: true, info: _info());
      await mount(tester, fake.dataSource);

      expect(fake.overviewCalls, ['btc']);
      expect(fake.infoCalls, ['btc']);
      // 失败时沿用默认的自配版：展示发行时间等自配字段，而不是市值排名。
      expect(find.text('发行时间'), findsOneWidget);
      expect(find.text('市值排名'), findsNothing);
    });
  });

  group('Coingecko 版「关于」常驻', () {
    testWidgets('desc 为空时标题常驻且内容显示 --', (tester) async {
      final fake = _FakeSource(supported: true, overview: _overview());
      await mount(tester, fake.dataSource);

      expect(find.text('市值排名'), findsOneWidget);
      expect(find.text('关于 BTC'), findsOneWidget);
      expect(find.byKey(description), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(description)).data, '--');
    });

    testWidgets('desc 为空字符串或空白时同样显示 --', (tester) async {
      final fake =
          _FakeSource(supported: true, overview: _overview(desc: '  '));
      await mount(tester, fake.dataSource);

      expect(find.text('关于 BTC'), findsOneWidget);
      expect(find.byKey(description), findsOneWidget);
    });

    testWidgets('接口无数据（返回 null）时也显示 --', (tester) async {
      final fake = _FakeSource(supported: true);
      await mount(tester, fake.dataSource);

      expect(find.text('关于 BTC'), findsOneWidget);
      expect(find.byKey(description), findsOneWidget);
    });

    testWidgets('desc 有内容时展示内容，不再显示 --', (tester) async {
      final fake = _FakeSource(
          supported: true, overview: _overview(desc: '<p>比特币简介</p>'));
      await mount(tester, fake.dataSource);

      expect(find.text('关于 BTC'), findsOneWidget);
      expect(find.byKey(description), findsNothing);
      expect(find.textContaining('比特币简介', findRichText: true), findsOneWidget);
    });
  });

  group('自配版「关于」常驻', () {
    testWidgets('introduction 为空时标题常驻且内容显示 --', (tester) async {
      final fake = _FakeSource(supported: false, info: _info());
      await mount(tester, fake.dataSource);

      expect(find.text('发行时间'), findsOneWidget);
      expect(find.text('关于 BTC'), findsOneWidget);
      expect(find.byKey(introduction), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(introduction)).data, '--');
    });

    testWidgets('接口无数据（返回 null）时也显示 --', (tester) async {
      final fake = _FakeSource(supported: false);
      await mount(tester, fake.dataSource);

      expect(find.text('关于 BTC'), findsOneWidget);
      expect(find.byKey(introduction), findsOneWidget);
    });

    testWidgets('introduction 有内容时展示内容，不再显示 --', (tester) async {
      final fake = _FakeSource(
          supported: false, info: _info(introduction: '<p>平台自配简介</p>'));
      await mount(tester, fake.dataSource);

      expect(find.text('关于 BTC'), findsOneWidget);
      expect(find.byKey(introduction), findsNothing);
      expect(find.textContaining('平台自配简介', findRichText: true), findsOneWidget);
    });
  });

  group('「关于」内容来源优先级', () {
    // supported=true：desc 优先，其次 introduction，都没有显示 --。
    testWidgets('supported=true：desc 与 introduction 都有时取 desc', (tester) async {
      final fake = _FakeSource(
        supported: true,
        overview: _overview(desc: '<p>概览描述</p>'),
        info: _info(introduction: '<p>自配简介</p>'),
      );
      await mount(tester, fake.dataSource);

      expect(find.textContaining('概览描述', findRichText: true), findsOneWidget);
      expect(find.textContaining('自配简介', findRichText: true), findsNothing);
    });

    testWidgets('supported=true：desc 为空时回退 introduction', (tester) async {
      final fake = _FakeSource(
        supported: true,
        overview: _overview(desc: '  '),
        info: _info(introduction: '<p>自配简介</p>'),
      );
      await mount(tester, fake.dataSource);

      expect(find.textContaining('自配简介', findRichText: true), findsOneWidget);
      expect(find.byKey(description), findsNothing);
    });

    testWidgets('supported=true：desc 与 introduction 都没有时显示 --', (tester) async {
      final fake = _FakeSource(
        supported: true,
        overview: _overview(),
        info: _info(),
      );
      await mount(tester, fake.dataSource);

      expect(find.text('关于 BTC'), findsOneWidget);
      expect(find.byKey(description), findsOneWidget);
    });

    // supported=false：introduction 优先，其次 desc，都没有显示 --。
    testWidgets('supported=false：introduction 与 desc 都有时取 introduction',
        (tester) async {
      final fake = _FakeSource(
        supported: false,
        overview: _overview(desc: '<p>概览描述</p>'),
        info: _info(introduction: '<p>自配简介</p>'),
      );
      await mount(tester, fake.dataSource);

      expect(find.textContaining('自配简介', findRichText: true), findsOneWidget);
      expect(find.textContaining('概览描述', findRichText: true), findsNothing);
    });

    testWidgets('supported=false：introduction 为空时回退 desc', (tester) async {
      final fake = _FakeSource(
        supported: false,
        overview: _overview(desc: '<p>概览描述</p>'),
        info: _info(introduction: ''),
      );
      await mount(tester, fake.dataSource);

      expect(find.textContaining('概览描述', findRichText: true), findsOneWidget);
      expect(find.byKey(introduction), findsNothing);
    });

    testWidgets('supported=false：introduction 与 desc 都没有时显示 --',
        (tester) async {
      final fake = _FakeSource(
        supported: false,
        overview: _overview(),
        info: _info(),
      );
      await mount(tester, fake.dataSource);

      expect(find.text('关于 BTC'), findsOneWidget);
      expect(find.byKey(introduction), findsOneWidget);
    });

    testWidgets('supported 为 null 或请求失败时按未收录处理，introduction 优先',
        (tester) async {
      for (final fake in [
        _FakeSource(
          supported: null,
          overview: _overview(desc: '<p>概览描述</p>'),
          info: _info(introduction: '<p>自配简介</p>'),
        ),
        _FakeSource(
          supportedError: true,
          overview: _overview(desc: '<p>概览描述</p>'),
          info: _info(introduction: '<p>自配简介</p>'),
        ),
      ]) {
        await mount(tester, fake.dataSource);

        expect(find.textContaining('自配简介', findRichText: true), findsOneWidget);
        expect(find.textContaining('概览描述', findRichText: true), findsNothing);
      }
    });

    testWidgets('某个来源接口失败时回退到另一个来源', (tester) async {
      final dataSource = MSXCoinIntroductionDataSource(
        supported: (_) async => true,
        overview: (_) async => throw StateError('overview failed'),
        info: (_) async => _info(introduction: '<p>自配简介</p>'),
        currencyConfig: (_) => null,
        convertUsd: (_) => null,
      );
      await mount(tester, dataSource);

      expect(find.textContaining('自配简介', findRichText: true), findsOneWidget);
    });
  });

  group('文字样式：text secondary', () {
    // 取页面上下文里的 text secondary 色，避免在测试里写死色值。
    Color secondary(WidgetTester tester) => tester
        .element(find.byType(MSXCoinIntroductionPage))
        .cvColors()
        .textSecond;

    testWidgets('Coingecko 版：行标题为 14 常规 secondary，「关于」内容为 12 常规 secondary',
        (tester) async {
      final fake = _FakeSource(
          supported: true, overview: _overview(desc: '<p>概览描述</p>'));
      await mount(tester, fake.dataSource);

      final title = tester.widget<Text>(find.text('市值排名'));
      expect(title.style?.fontSize, 14);
      expect(title.style?.fontWeight, FontWeight.w400);
      expect(title.style?.color, secondary(tester));

      final body = tester.widget<Html>(find.byType(Html)).style['body']!;
      expect(body.fontSize?.value, 12);
      expect(body.fontWeight, FontWeight.w400);
      expect(body.color, secondary(tester));
    });

    testWidgets('自配版：行标题为 14 常规 secondary，「关于」内容为 12 常规 secondary',
        (tester) async {
      final fake = _FakeSource(
          supported: false, info: _info(introduction: '<p>自配简介</p>'));
      await mount(tester, fake.dataSource);

      final title = tester.widget<Text>(find.text('发行时间'));
      expect(title.style?.fontSize, 14);
      expect(title.style?.fontWeight, FontWeight.w400);
      expect(title.style?.color, secondary(tester));

      final body = tester.widget<Html>(find.byType(Html)).style['body']!;
      expect(body.fontSize?.value, 12);
      expect(body.fontWeight, FontWeight.w400);
      expect(body.color, secondary(tester));
    });

    for (final supported in [true, false]) {
      testWidgets('supported=$supported：「关于」为空显示 -- 时同样使用 12 常规 secondary',
          (tester) async {
        final fake = _FakeSource(
            supported: supported, overview: _overview(), info: _info());
        await mount(tester, fake.dataSource);

        final empty = tester
            .widget<Text>(find.byKey(supported ? description : introduction));
        expect(empty.style?.fontSize, 12);
        expect(empty.style?.fontWeight, FontWeight.w400);
        expect(empty.style?.color, secondary(tester));
      });
    }
  });

  group('「关于」标题：16 中等 text primary，距上方 32', () {
    // 取页面上下文里的 text primary 色，避免在测试里写死色值。
    Color primary(WidgetTester tester) => tester
        .element(find.byType(MSXCoinIntroductionPage))
        .cvColors()
        .textFirst;

    testWidgets('Coingecko 版：标题样式与距上方内容 32', (tester) async {
      final fake = _FakeSource(supported: true, overview: _overview());
      await mount(tester, fake.dataSource);

      final title = tester.widget<Text>(find.text('关于 BTC'));
      expect(title.style?.fontSize, 16);
      expect(title.style?.fontWeight, FontWeight.w500);
      expect(title.style?.color, primary(tester));

      // 上方最后一行是「历史最低价」，标题顶部与它底部的间距应为 32。
      final above = tester.getBottomLeft(find.text('历史最低价')).dy;
      final top = tester.getTopLeft(find.text('关于 BTC')).dy;
      expect(top - above, closeTo(32, 0.5));
    });

    testWidgets('自配版：标题样式与距上方内容 32', (tester) async {
      final fake = _FakeSource(supported: false, info: _info());
      await mount(tester, fake.dataSource);

      final title = tester.widget<Text>(find.text('关于 BTC'));
      expect(title.style?.fontSize, 16);
      expect(title.style?.fontWeight, FontWeight.w500);
      expect(title.style?.color, primary(tester));

      // 上方最后一行是「区块查询」，标题顶部与它底部的间距应为 32。
      final above = tester.getBottomLeft(find.text('区块查询')).dy;
      final top = tester.getTopLeft(find.text('关于 BTC')).dy;
      expect(top - above, closeTo(32, 0.5));
    });

    testWidgets('加载中与加载完成后，标题位置和样式一致，不因骨架屏跳变', (tester) async {
      final supported = Completer<bool?>();
      final overview = Completer<MSXCurrencyOverview?>();
      final info = Completer<MSXCurrencyInfo?>();
      final dataSource = MSXCoinIntroductionDataSource(
        supported: (_) => supported.future,
        overview: (_) => overview.future,
        info: (_) => info.future,
        currencyConfig: (_) => null,
        convertUsd: (_) => null,
      );
      await mount(tester, dataSource);
      // supported 返回前页面处于自配版加载态，先记录此时的「关于」标题位置。
      final loadingTop = tester.getTopLeft(find.text('关于 BTC')).dy;
      expect(find.byKey(const ValueKey('coin_introduction_skeleton')),
          findsOneWidget);

      // 全部返回后（自配版、有内容），标题位置应不变。
      supported.complete(false);
      overview.complete(_overview());
      info.complete(_info(introduction: '<p>自配简介</p>'));
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byKey(const ValueKey('coin_introduction_skeleton')),
          findsNothing);
      expect(
          tester.getTopLeft(find.text('关于 BTC')).dy, closeTo(loadingTop, 0.5));
      final title = tester.widget<Text>(find.text('关于 BTC'));
      expect(title.style?.fontSize, 16);
      expect(title.style?.fontWeight, FontWeight.w500);
    });
  });

  group('免责声明', () {
    const disclaimer = ValueKey('coin_disclaimer');
    const zhText = '数据由第三方专业平台提供，仅供参考且不构成投资建议。本平台不为以上数据的准确性提供任何保证。';

    testWidgets('Coingecko 版：「关于」内容下方 32 处展示免责声明', (tester) async {
      final fake = _FakeSource(
          supported: true, overview: _overview(desc: '<p>概览描述</p>'));
      await mount(tester, fake.dataSource);

      expect(find.text(zhText), findsOneWidget);
      // 「关于」正文（Html）底部到免责声明顶部的间距应为 32。
      final aboveBottom = tester.getBottomLeft(find.byType(Html)).dy;
      final top = tester.getTopLeft(find.byKey(disclaimer)).dy;
      expect(top - aboveBottom, closeTo(32, 0.5));
    });

    testWidgets('Coingecko 版：正文超过 2 段出现「查看更多」时，免责声明在其下 32 处', (tester) async {
      final fake = _FakeSource(
        supported: true,
        overview: _overview(desc: '<p>第一段</p><p>第二段</p><p>第三段</p>'),
      );
      await mount(tester, fake.dataSource);

      expect(find.text('查看更多'), findsOneWidget);
      final aboveBottom = tester.getBottomLeft(find.text('查看更多')).dy;
      final top = tester.getTopLeft(find.byKey(disclaimer)).dy;
      expect(top - aboveBottom, closeTo(32, 0.5));
    });

    testWidgets('自配版：「关于」内容下方 32 处展示免责声明', (tester) async {
      final fake = _FakeSource(
          supported: false, info: _info(introduction: '<p>自配简介</p>'));
      await mount(tester, fake.dataSource);

      expect(find.text(zhText), findsOneWidget);
      final aboveBottom = tester.getBottomLeft(find.byType(Html)).dy;
      final top = tester.getTopLeft(find.byKey(disclaimer)).dy;
      expect(top - aboveBottom, closeTo(32, 0.5));
    });

    for (final supported in [true, false]) {
      testWidgets('supported=$supported：「关于」为空显示 -- 时免责声明仍在其下 32 处',
          (tester) async {
        final fake = _FakeSource(
            supported: supported, overview: _overview(), info: _info());
        await mount(tester, fake.dataSource);

        final emptyKey = supported ? description : introduction;
        expect(find.text(zhText), findsOneWidget);
        final aboveBottom = tester.getBottomLeft(find.byKey(emptyKey)).dy;
        final top = tester.getTopLeft(find.byKey(disclaimer)).dy;
        expect(top - aboveBottom, closeTo(32, 0.5));
      });
    }

    testWidgets('加载中免责声明也常驻显示，不随骨架屏消失', (tester) async {
      final supported = Completer<bool?>();
      final overview = Completer<MSXCurrencyOverview?>();
      final info = Completer<MSXCurrencyInfo?>();
      final dataSource = MSXCoinIntroductionDataSource(
        supported: (_) => supported.future,
        overview: (_) => overview.future,
        info: (_) => info.future,
        currencyConfig: (_) => null,
        convertUsd: (_) => null,
      );
      await mount(tester, dataSource);

      expect(find.byKey(const ValueKey('coin_introduction_skeleton')),
          findsOneWidget);
      expect(find.text(zhText), findsOneWidget);
    });

    testWidgets('样式为 12 常规 text secondary', (tester) async {
      final fake = _FakeSource(supported: true, overview: _overview());
      await mount(tester, fake.dataSource);

      final text = tester.widget<Text>(find.byKey(disclaimer));
      final secondary = tester
          .element(find.byType(MSXCoinIntroductionPage))
          .cvColors()
          .textSecond;
      expect(text.style?.fontSize, 12);
      expect(text.style?.fontWeight, FontWeight.w400);
      expect(text.style?.color, secondary);
    });

    // 每个已开放语言都必须显示本地资源中的文案，不能硬编码中文。
    for (final locale in Lt.supportedLocales) {
      testWidgets('$locale 使用对应语言的本地化文案', (tester) async {
        final fake = _FakeSource(supported: true, overview: _overview());
        await mount(tester, fake.dataSource, locale: locale);

        final shown = tester.widget<Text>(find.byKey(disclaimer)).data;
        final expected =
            (await Lt.delegate.load(locale)).k_line_introduction_tips;
        expect(shown, expected);
        expect(shown, isNotEmpty);
        // 非中文语言不应显示中文文案。
        if (locale.languageCode != 'zh') {
          expect(shown, isNot(zhText));
        }
      });
    }
  });

  group('切换币种', () {
    testWidgets('切换后重新请求三个接口，旧币种的迟到结果被丢弃', (tester) async {
      final firstSupported = Completer<bool?>();
      final supportedCalls = <String>[];
      final dataSource = MSXCoinIntroductionDataSource(
        supported: (currency) {
          supportedCalls.add(currency);
          // 首个币种的 supported 迟迟不返回；切换后的币种立即返回 false。
          return currency == 'btc'
              ? firstSupported.future
              : Future.value(false);
        },
        overview: (currency) async => _overview(desc: '<p>$currency 概览</p>'),
        info: (currency) async => _info(introduction: '<p>$currency 简介</p>'),
        currencyConfig: (_) => null,
        convertUsd: (_) => null,
      );
      final controller = MSXCoinIntroductionController();
      await mount(tester, dataSource, controller: controller);

      controller.updateCurrency(currency: 'eth');
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      // 旧币种的 supported=true 此时才返回，不能把页面切回 Coingecko 版。
      firstSupported.complete(true);
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }

      expect(supportedCalls, ['btc', 'eth']);
      expect(find.text('关于 ETH'), findsOneWidget);
      expect(find.text('发行时间'), findsOneWidget);
      expect(find.textContaining('eth 简介', findRichText: true), findsOneWidget);
    });
  });

  group('「关于」加载中显示骨架屏', () {
    const descriptionSkeleton = ValueKey('coin_description_skeleton');
    const introductionSkeleton = ValueKey('coin_introduction_skeleton');

    // 让 supported / overview / info 都由用例手动完成，模拟请求尚未返回。
    MSXCoinIntroductionDataSource pending(
      Completer<bool?> supported,
      Completer<MSXCurrencyOverview?> overview,
      Completer<MSXCurrencyInfo?> info,
    ) =>
        MSXCoinIntroductionDataSource(
          supported: (_) => supported.future,
          overview: (_) => overview.future,
          info: (_) => info.future,
          currencyConfig: (_) => null,
          convertUsd: (_) => null,
        );

    testWidgets('Coingecko 版：概览未返回时显示骨架屏，返回后替换为内容', (tester) async {
      final supported = Completer<bool?>();
      final overview = Completer<MSXCurrencyOverview?>();
      final info = Completer<MSXCurrencyInfo?>();
      await mount(tester, pending(supported, overview, info));
      supported.complete(true);
      await tester.pump();

      expect(find.byKey(descriptionSkeleton), findsOneWidget);
      expect(find.byKey(description), findsNothing);

      overview.complete(_overview(desc: '<p>比特币简介</p>'));
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byKey(descriptionSkeleton), findsNothing);
      expect(find.textContaining('比特币简介', findRichText: true), findsOneWidget);
    });

    testWidgets('Coingecko 版：概览返回空数据后结束骨架屏并显示 --', (tester) async {
      final supported = Completer<bool?>();
      final overview = Completer<MSXCurrencyOverview?>();
      final info = Completer<MSXCurrencyInfo?>();
      await mount(tester, pending(supported, overview, info));
      supported.complete(true);
      overview.complete(null);
      // desc 为空时会兜底等待 introduction，两个来源都结束后才显示 --。
      info.complete(null);
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byKey(descriptionSkeleton), findsNothing);
      expect(find.byKey(description), findsOneWidget);
    });

    testWidgets('Coingecko 版：概览请求失败后结束骨架屏并显示 --', (tester) async {
      final supported = Completer<bool?>();
      final overview = Completer<MSXCurrencyOverview?>();
      final info = Completer<MSXCurrencyInfo?>();
      await mount(tester, pending(supported, overview, info));
      supported.complete(true);
      overview.completeError(StateError('overview failed'));
      info.complete(null);
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byKey(descriptionSkeleton), findsNothing);
      expect(find.byKey(description), findsOneWidget);
    });

    testWidgets('自配版：自配信息未返回时显示骨架屏，返回后替换为内容', (tester) async {
      final supported = Completer<bool?>();
      final overview = Completer<MSXCurrencyOverview?>();
      final info = Completer<MSXCurrencyInfo?>();
      await mount(tester, pending(supported, overview, info));
      supported.complete(false);
      await tester.pump();

      expect(find.byKey(introductionSkeleton), findsOneWidget);
      expect(find.byKey(introduction), findsNothing);

      info.complete(_info(introduction: '<p>平台自配简介</p>'));
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byKey(introductionSkeleton), findsNothing);
      expect(find.textContaining('平台自配简介', findRichText: true), findsOneWidget);
    });

    testWidgets('自配版：自配信息返回空数据或失败后结束骨架屏并显示 --', (tester) async {
      final supported = Completer<bool?>();
      final overview = Completer<MSXCurrencyOverview?>();
      final info = Completer<MSXCurrencyInfo?>();
      await mount(tester, pending(supported, overview, info));
      supported.complete(false);
      info.completeError(StateError('info failed'));
      overview.complete(null);
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byKey(introductionSkeleton), findsNothing);
      expect(find.byKey(introduction), findsOneWidget);
    });

    testWidgets('Coingecko 版：主来源 desc 未返回时，即使 introduction 已返回也保持骨架屏',
        (tester) async {
      final supported = Completer<bool?>();
      final overview = Completer<MSXCurrencyOverview?>();
      final info = Completer<MSXCurrencyInfo?>();
      await mount(tester, pending(supported, overview, info));
      supported.complete(true);
      info.complete(_info(introduction: '<p>平台自配简介</p>'));
      await tester.pump(const Duration(milliseconds: 50));

      // 优先级是 desc 先于 introduction，不能先显示兜底内容再被 desc 替换而跳变。
      expect(find.byKey(descriptionSkeleton), findsOneWidget);
      expect(find.textContaining('平台自配简介', findRichText: true), findsNothing);
    });

    testWidgets('supported 未返回时「关于」保持骨架屏，不提前显示任何来源', (tester) async {
      final supported = Completer<bool?>();
      final overview = Completer<MSXCurrencyOverview?>();
      final info = Completer<MSXCurrencyInfo?>();
      await mount(tester, pending(supported, overview, info));
      overview.complete(_overview(desc: '<p>概览描述</p>'));
      info.complete(_info(introduction: '<p>平台自配简介</p>'));
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.textContaining('概览描述', findRichText: true), findsNothing);
      expect(find.textContaining('平台自配简介', findRichText: true), findsNothing);
    });

    testWidgets('Coingecko 版：desc 为空时兜底等待 introduction，返回前保持骨架屏',
        (tester) async {
      final supported = Completer<bool?>();
      final overview = Completer<MSXCurrencyOverview?>();
      final info = Completer<MSXCurrencyInfo?>();
      await mount(tester, pending(supported, overview, info));
      supported.complete(true);
      overview.complete(_overview());
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byKey(descriptionSkeleton), findsOneWidget);

      info.complete(_info(introduction: '<p>兜底简介</p>'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byKey(descriptionSkeleton), findsNothing);
      expect(find.textContaining('兜底简介', findRichText: true), findsOneWidget);
    });

    testWidgets('切换币种后「关于」重新进入骨架屏', (tester) async {
      var round = 0;
      final overviews = <Completer<MSXCurrencyOverview?>>[];
      final dataSource = MSXCoinIntroductionDataSource(
        supported: (_) async => true,
        overview: (_) {
          round++;
          final c = Completer<MSXCurrencyOverview?>();
          overviews.add(c);
          return c.future;
        },
        info: (_) async => _info(),
        currencyConfig: (_) => null,
        convertUsd: (_) => null,
      );
      final controller = MSXCoinIntroductionController();
      await mount(tester, dataSource, controller: controller);
      overviews.first.complete(_overview(desc: '<p>btc 概览</p>'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byKey(descriptionSkeleton), findsNothing);

      controller.updateCurrency(currency: 'eth');
      await tester.pump(const Duration(milliseconds: 50));

      expect(round, 2);
      expect(find.byKey(descriptionSkeleton), findsOneWidget);
      expect(find.textContaining('btc 概览', findRichText: true), findsNothing);
    });
  });
}
