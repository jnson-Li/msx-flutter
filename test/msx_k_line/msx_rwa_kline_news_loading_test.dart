import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_content.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_kline_content_detail_page.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_kline_content_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:skeletonizer/skeletonizer.dart';

void main() {
  for (final futures in [false, true]) {
    testWidgets('RWA ${futures ? '合约' : '现货'}新闻加载时顶部展示骨架，不居中转圈',
        (tester) async {
      final source = _HoldSource();
      await _mount(
        tester,
        MSXRwaKlineNewsPage(
          symbol: 'aapl_usdt',
          isFutures: futures,
          source: source,
        ),
      );
      await tester.pump();

      expect(source.calls, 1);
      expect(
        source.markets.single,
        futures ? MSXRwaContentMarket.futures : MSXRwaContentMarket.spot,
      );
      expect(source.kinds.single, MSXRwaContentKind.news);
      expect(find.byType(MSXRwaKlineNewsLoadingSkeleton), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(
        tester.getTopLeft(find.byType(MSXRwaNewsSkeletonBar).first).dy,
        MSXRwaNewsRowMetrics.listPadding + MSXRwaNewsRowMetrics.verticalPadding,
      );
    });
  }

  testWidgets('新闻返回后骨架换成标题', (tester) async {
    final source = _HoldSource();
    await _mount(
      tester,
      MSXRwaKlineNewsPage(
        symbol: 'aapl_usdt',
        isFutures: false,
        source: source,
      ),
    );
    await tester.pump();
    expect(find.byType(MSXRwaKlineNewsLoadingSkeleton), findsOneWidget);

    source.gate.complete(_page(title: '苹果新闻标题'));
    // 请求完成后先刷新状态，再画一帧才能看到标题。
    await tester.pump();
    await tester.pump();

    expect(find.text('苹果新闻标题'), findsOneWidget);
    expect(find.byType(MSXRwaKlineNewsLoadingSkeleton), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  for (final futures in [false, true]) {
    testWidgets('RWA ${futures ? '合约' : '现货'}研报加载时使用和新闻相同的骨架', (tester) async {
      final source = _HoldSource();
      await _mount(
        tester,
        MSXRwaKlineResearchPage(
          symbol: 'aapl_usdt',
          isFutures: futures,
          source: source,
        ),
      );
      await tester.pump();

      expect(source.calls, 1);
      expect(
        source.markets.single,
        futures ? MSXRwaContentMarket.futures : MSXRwaContentMarket.spot,
      );
      expect(source.kinds.single, MSXRwaContentKind.research);
      expect(find.byType(MSXRwaKlineNewsLoadingSkeleton), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(MSXRwaNewsSkeletonBar), findsAtLeastNWidgets(3));
    });
  }

  testWidgets('骨架行高度与两行标题的新闻行一致，短条稍长', (tester) async {
    const width = 400.0;
    await _mount(
      tester,
      const SizedBox(
        width: width,
        height: 800,
        child: Column(
          children: [
            _NewsRowProbe(),
            Expanded(child: MSXRwaKlineNewsLoadingSkeleton()),
          ],
        ),
      ),
    );

    final bars = find.byType(MSXRwaNewsSkeletonBar);
    expect(bars, findsAtLeastNWidgets(3));

    final titleBar = bars.at(0);
    final wrapBar = bars.at(1);
    final timeBar = bars.at(2);
    final titleSize = tester.getSize(titleBar);
    final wrapSize = tester.getSize(wrapBar);
    final timeSize = tester.getSize(timeBar);
    expect(titleSize.height, MSXRwaKlineNewsLoadingSkeleton.barHeight);
    expect(wrapSize.height, MSXRwaKlineNewsLoadingSkeleton.barHeight);
    expect(timeSize.height, MSXRwaKlineNewsLoadingSkeleton.barHeight);
    expect(
      titleSize.width,
      width - MSXRwaNewsRowMetrics.horizontalPadding * 2,
    );
    expect(
      wrapSize.width,
      closeTo(
        titleSize.width * MSXRwaKlineNewsLoadingSkeleton.titleWrapWidthFactor,
        0.5,
      ),
    );
    expect(wrapSize.width, closeTo(titleSize.width / 3, 0.5));
    expect(
      timeSize.width,
      closeTo(
        titleSize.width * MSXRwaKlineNewsLoadingSkeleton.shortBarWidthFactor,
        0.5,
      ),
    );
    expect(timeSize.width, greaterThan(titleSize.width * 216 / 595));
    expect(
      tester.getTopLeft(titleBar).dx,
      MSXRwaNewsRowMetrics.horizontalPadding,
    );
    expect(tester.getTopLeft(wrapBar).dx, tester.getTopLeft(titleBar).dx);

    final colors = MSXColors.light();
    final titleLine = MSXRwaNewsRowMetrics.textBlockHeight(
      colors.textFirst.s15W500,
      1,
    );
    final summaryLine = MSXRwaNewsRowMetrics.textBlockHeight(
      colors.textSecond.s13W400,
      1,
    );
    expect(
      tester.getTopLeft(wrapBar).dy - tester.getBottomLeft(titleBar).dy,
      titleLine - MSXRwaKlineNewsLoadingSkeleton.barHeight,
    );
    expect(
      tester.getTopLeft(wrapBar).dy,
      lessThan(tester.getTopLeft(timeBar).dy),
    );
    expect(
      tester.getTopLeft(timeBar).dy - tester.getBottomLeft(wrapBar).dy,
      titleLine * (MSXRwaNewsRowMetrics.titleLines - 1) -
          MSXRwaKlineNewsLoadingSkeleton.barHeight +
          MSXRwaNewsRowMetrics.blockGap * 2 +
          summaryLine,
    );
    final rowHeight = tester.getSize(find.byType(_NewsRowProbe)).height;
    expect(
      tester.getSize(find.byType(MSXRwaNewsSkeletonItem).first).height,
      rowHeight,
    );
    expect(
      rowHeight,
      MSXRwaNewsRowMetrics.rowHeight(
        titleStyle: colors.textFirst.s15W500,
        summaryStyle: colors.textSecond.s13W400,
        timeStyle: colors.textThird.s12W400,
      ),
    );

    final decoration = tester
        .widget<Container>(
          find.descendant(of: titleBar, matching: find.byType(Container)),
        )
        .decoration! as BoxDecoration;
    expect(decoration.color, const Color(0xFFF7F8FA));
    expect(decoration.color, MSXColors.light().layerCard);
    expect(
      decoration.borderRadius,
      BorderRadius.circular(MSXRwaKlineNewsLoadingSkeleton.barRadius),
    );
    final effect = tester
        .widget<Skeletonizer>(
          find.byWidgetPredicate((widget) => widget is Skeletonizer),
        )
        .effect! as ShimmerEffect;
    expect(effect.duration, const Duration(milliseconds: 1200));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('深色主题骨架使用深色卡片底', (tester) async {
    await _mount(
      tester,
      const MSXRwaKlineNewsLoadingSkeleton(),
      dark: true,
    );
    final decoration = tester
        .widget<Container>(find.byType(Container).first)
        .decoration! as BoxDecoration;
    expect(decoration.color, MSXColors.dark().layerCard);
    expect(decoration.color, const Color(0xFF222429));
  });

  testWidgets('新闻详情加载正文时用骨架替换转圈', (tester) async {
    final source = _DetailHold();
    await _mount(
      tester,
      MSXRwaKlineContentDetailPage(
        market: MSXRwaContentMarket.futures,
        item: _detailItem(summary: '列表摘要'),
        source: source,
      ),
    );
    await tester.pump();

    expect(source.detailCalls, 1);
    expect(source.detailMarket, MSXRwaContentMarket.futures);
    expect(find.text('期权大单追踪'), findsOneWidget);
    expect(find.text('--'), findsOneWidget);
    expect(find.text('列表摘要'), findsNothing);
    expect(find.byType(MSXRwaNewsDetailBodySkeleton), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    final bars = find.descendant(
      of: find.byType(MSXRwaNewsDetailBodySkeleton),
      matching: find.byType(MSXRwaNewsSkeletonBar),
    );
    expect(
      bars,
      findsNWidgets(MSXRwaNewsDetailBodySkeleton.lineWidthFactors.length),
    );
    expect(
      tester.getTopLeft(bars.at(1)).dy - tester.getBottomLeft(bars.at(0)).dy,
      MSXRwaNewsDetailBodySkeleton.lineGap,
    );
    expect(
      tester.getTopLeft(bars.at(4)).dy - tester.getBottomLeft(bars.at(3)).dy,
      MSXRwaNewsDetailBodySkeleton.paragraphGap,
    );
    expect(
      tester.getSize(bars.last).width,
      closeTo(tester.getSize(bars.first).width * 0.48, 0.5),
    );
    expect(
      tester
          .widget<Skeletonizer>(
            find.descendant(
              of: find.byType(MSXRwaNewsDetailBodySkeleton),
              matching:
                  find.byWidgetPredicate((widget) => widget is Skeletonizer),
            ),
          )
          .effect!
          .duration,
      const Duration(milliseconds: 1200),
    );

    source.gate.complete(
      MSXRwaContentDetail(
        item: _detailItem(),
        body: '详情正文',
        symbols: const [],
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('详情正文'), findsOneWidget);
    expect(find.text('列表摘要'), findsNothing);
    expect(find.byType(MSXRwaNewsDetailBodySkeleton), findsNothing);
  });

  for (final futures in [false, true]) {
    testWidgets('RWA ${futures ? '合约' : '现货'}研报详情加载正文时使用和新闻相同的骨架',
        (tester) async {
      final source = _DetailHold();
      await _mount(
        tester,
        MSXRwaKlineContentDetailPage(
          market:
              futures ? MSXRwaContentMarket.futures : MSXRwaContentMarket.spot,
          item: _detailItem(
            summary: '研报摘要',
            contentType: 'RESEARCH',
            title: '苹果研报',
          ),
          source: source,
        ),
      );
      await tester.pump();

      expect(source.detailCalls, 1);
      expect(
        source.detailMarket,
        futures ? MSXRwaContentMarket.futures : MSXRwaContentMarket.spot,
      );
      expect(find.text('苹果研报'), findsOneWidget);
      expect(find.text('研报摘要'), findsNothing);
      expect(find.byType(MSXRwaNewsDetailBodySkeleton), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      source.gate.complete(
        MSXRwaContentDetail(
          item: _detailItem(contentType: 'RESEARCH', title: '苹果研报'),
          body: '研报正文',
          symbols: const [],
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('研报正文'), findsOneWidget);
      expect(find.byType(MSXRwaNewsDetailBodySkeleton), findsNothing);
    });
  }

  testWidgets('新闻详情失败时展示重试，不留骨架', (tester) async {
    await Lokalise.initMock();
    final source = _DetailHold(fail: true);
    await _mount(
      tester,
      MSXRwaKlineContentDetailPage(
        market: MSXRwaContentMarket.spot,
        item: _detailItem(),
        source: source,
      ),
      localized: true,
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('网络不佳，请调整网络重新尝试'), findsOneWidget);
    expect(find.byType(MSXRwaNewsDetailBodySkeleton), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}

Future<void> _mount(
  WidgetTester tester,
  Widget child, {
  bool dark = false,
  bool localized = false,
}) {
  final theme = dark ? MSXAppThemeData.dark() : MSXAppThemeData.light();
  return tester.pumpWidget(MSXAppTheme(
    theme: theme,
    child: MaterialApp(
      theme: dark ? MSXJCThemeData.dark : MSXJCThemeData.light,
      locale: localized ? const Locale('zh', 'CN') : null,
      localizationsDelegates: localized ? Lt.localizationsDelegates : null,
      supportedLocales:
          localized ? Lt.supportedLocales : const <Locale>[Locale('en')],
      home: Scaffold(body: child),
    ),
  ));
}

MSXRwaContentPage _page({required String title}) {
  return MSXRwaContentPage(
    total: 1,
    page: 1,
    size: 10,
    returnedCount: 1,
    list: [
      MSXRwaContentItem(
        id: 1,
        contentType: 'NEWS',
        title: title,
        summary: '摘要',
        source: '',
        author: '',
        publisher: '',
        sourceUrl: '',
        imageUri: '',
        publishedAt: 0,
      ),
    ],
  );
}

class _NewsRowProbe extends StatelessWidget {
  const _NewsRowProbe();

  /// 和新闻单元格相同的两行标题、空摘要和时间，用来核对骨架行高。
  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: MSXRwaNewsRowMetrics.horizontalPadding,
        vertical: MSXRwaNewsRowMetrics.verticalPadding,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('标题第一行\n标题第二行', style: colors.textFirst.s15W500),
          const SizedBox(height: MSXRwaNewsRowMetrics.blockGap),
          Text('', maxLines: 2, style: colors.textSecond.s13W400),
          const SizedBox(height: MSXRwaNewsRowMetrics.blockGap),
          Text('2026-10-30 07:02', style: colors.textThird.s12W400),
        ],
      ),
    );
  }
}

MSXRwaContentItem _detailItem({
  String summary = '',
  String contentType = 'NEWS',
  String title = '期权大单追踪',
}) {
  return MSXRwaContentItem(
    id: 7,
    contentType: contentType,
    title: title,
    summary: summary,
    source: '',
    author: '',
    publisher: '',
    sourceUrl: '',
    imageUri: '',
    publishedAt: 0,
  );
}

class _DetailHold implements MSXRwaContentSource {
  _DetailHold({this.fail = false});

  final bool fail;
  final Completer<MSXRwaContentDetail> gate = Completer<MSXRwaContentDetail>();
  int detailCalls = 0;
  MSXRwaContentMarket? detailMarket;

  @override
  Future<MSXRwaContentPage> fetchPage({
    required MSXRwaContentMarket market,
    required String symbol,
    required MSXRwaContentKind kind,
    required int page,
    int size = msxRwaContentPageSize,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<MSXRwaContentDetail> fetchDetail({
    required MSXRwaContentMarket market,
    required int id,
  }) {
    detailCalls++;
    detailMarket = market;
    if (fail) {
      throw StateError('down');
    }
    return gate.future;
  }
}

class _HoldSource implements MSXRwaContentSource {
  final Completer<MSXRwaContentPage> gate = Completer<MSXRwaContentPage>();
  final markets = <MSXRwaContentMarket>[];
  final kinds = <MSXRwaContentKind>[];
  int calls = 0;

  @override
  Future<MSXRwaContentPage> fetchPage({
    required MSXRwaContentMarket market,
    required String symbol,
    required MSXRwaContentKind kind,
    required int page,
    int size = msxRwaContentPageSize,
  }) {
    calls++;
    markets.add(market);
    kinds.add(kind);
    return gate.future;
  }

  @override
  Future<MSXRwaContentDetail> fetchDetail({
    required MSXRwaContentMarket market,
    required int id,
  }) {
    throw UnimplementedError();
  }
}
