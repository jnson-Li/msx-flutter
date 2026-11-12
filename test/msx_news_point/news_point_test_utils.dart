import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_quote_model.dart';
import 'package:msx/msx_news_point/controllers/msx_news_point_quote_controller.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

/// 麦点 Widget 测试统一包裹：浅色主题 + 本地化代理（默认英文）
Widget wrapNewsPointTestApp(
  Widget child, {
  Locale locale = const Locale('en'),
}) {
  return MSXAppTheme(
    theme: MSXAppThemeData.light(),
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(body: child),
    ),
  );
}

/// 挂载测试应用并多推进一帧，等待本地化代理异步加载完成
Future<void> pumpNewsPointApp(WidgetTester tester, Widget app) async {
  await tester.pumpWidget(app);
  await tester.pump();
}

/// 可控的行情数据源：可设置返回的报价、错误与在途请求，并记录拉取次数和请求标的
class FakeQuoteSource implements MSXNewsPointQuoteSource {
  Completer<List<MSXNewsPointQuote>>? snapshotCompleter;
  List<MSXNewsPointQuote> snapshot = const [];
  Object? snapshotError;

  /// 轮询间隔，默认 null 不轮询；轮询用例显式设置
  @override
  Duration? pollInterval;

  /// 累计拉取次数，用于断言轮询频率
  int fetchCount = 0;

  /// 最近一次请求的标的（代码 + 类型码）
  List<MSXNewsPointCoinRef> lastCoins = const [];

  @override
  Future<List<MSXNewsPointQuote>> fetchQuotes(
      Iterable<MSXNewsPointCoinRef> coins) async {
    fetchCount++;
    lastCoins = coins.toList();
    if (snapshotError != null) throw snapshotError!;
    final completer = snapshotCompleter;
    if (completer != null) return completer.future;
    return snapshot;
  }
}
