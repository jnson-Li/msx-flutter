import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_content.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_financial.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_kline_content_page.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_kline_financial_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

void main() {
  setUpAll(() async {
    await Lokalise.initMock();
  });

  testWidgets('财务首次加载展示 36 尺寸的 Logo loading，不使用系统转圈', (tester) async {
    final source = _FinancialHold();
    await _mount(
      tester,
      MSXRwaKlineFinancialPage(
        symbol: 'aapl_usdt',
        isFutures: false,
        source: source,
      ),
    );
    // 首帧后才发起请求，再推进一帧进入 loading 展示。
    await tester.pump();
    await tester.pump();

    expect(source.calls, 1);
    expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(
      tester.getSize(find.byType(MSXLogoLoadingIndicator)),
      const Size(MSXLogoLoadingIndicator.defaultSize,
          MSXLogoLoadingIndicator.defaultSize),
    );
  });

  testWidgets('财务加载失败后不再展示 Logo loading', (tester) async {
    final source = _FinancialHold(fail: true);
    await _mount(
      tester,
      MSXRwaKlineFinancialPage(
        symbol: 'aapl_usdt',
        isFutures: true,
        source: source,
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump();

    expect(find.byType(MSXLogoLoadingIndicator), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  for (final futures in [false, true]) {
    testWidgets('RWA ${futures ? '合约' : '现货'}新闻加载更多时底部展示 36 尺寸 Logo loading',
        (tester) async {
      final source = _PagedHold();
      await _mount(
        tester,
        MSXRwaKlineNewsPage(
          symbol: 'aapl_usdt',
          isFutures: futures,
          source: source,
        ),
      );
      await tester.pump();
      await tester.pump();
      // 首页满页且 total 更大：滚动到底部触发下一页请求（第二页挂起，保持加载更多状态）。
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
      await tester.pump();
      await tester.pump();
      expect(source.pages, contains(2));

      expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(
        tester.getSize(find.byType(MSXLogoLoadingIndicator)),
        const Size(MSXLogoLoadingIndicator.defaultSize,
            MSXLogoLoadingIndicator.defaultSize),
      );

      // 下一页返回后 loading 消失
      source.second.complete(_contentPage(total: 20, page: 2));
      await tester.pump();
      await tester.pump();
      expect(find.byType(MSXLogoLoadingIndicator), findsNothing);
    });
  }
}

Future<void> _mount(WidgetTester tester, Widget child) {
  return tester.pumpWidget(MSXAppTheme(
    theme: MSXAppThemeData.light(),
    child: MaterialApp(
      theme: MSXJCThemeData.light,
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(body: child),
    ),
  ));
}

/// 构造一页内容：满页（10 条）且 total 更大时，控制器才认为还有下一页。
MSXRwaContentPage _contentPage({required int total, required int page}) {
  return MSXRwaContentPage(
    total: total,
    page: page,
    size: msxRwaContentPageSize,
    returnedCount: msxRwaContentPageSize,
    list: [
      for (var i = 0; i < msxRwaContentPageSize; i++)
        MSXRwaContentItem(
          id: page * 100 + i,
          contentType: 'NEWS',
          title: '标题${page * 100 + i}',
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

/// 财务数据源：成功前一直挂起，或直接失败。
class _FinancialHold implements MSXRwaFinancialSource {
  _FinancialHold({this.fail = false});

  final bool fail;
  final Completer<MSXRwaFinancialLatest> gate =
      Completer<MSXRwaFinancialLatest>();
  int calls = 0;

  @override
  Future<MSXRwaFinancialLatest> fetchLatest({
    required MSXRwaContentMarket market,
    required String symbol,
  }) {
    calls++;
    if (fail) {
      return Future<MSXRwaFinancialLatest>.error(StateError('down'));
    }
    return gate.future;
  }
}

/// 内容数据源：第一页立即返回（还有更多），第二页挂起，用于观察加载更多状态。
class _PagedHold implements MSXRwaContentSource {
  final Completer<MSXRwaContentPage> second = Completer<MSXRwaContentPage>();
  final pages = <int>[];

  @override
  Future<MSXRwaContentPage> fetchPage({
    required MSXRwaContentMarket market,
    required String symbol,
    required MSXRwaContentKind kind,
    required int page,
    int size = msxRwaContentPageSize,
  }) {
    pages.add(page);
    if (page == 1) {
      return Future.value(_contentPage(total: 20, page: 1));
    }
    return second.future;
  }

  @override
  Future<MSXRwaContentDetail> fetchDetail({
    required MSXRwaContentMarket market,
    required int id,
  }) {
    throw UnimplementedError();
  }
}
