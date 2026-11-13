import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:k_chart/flutter_k_chart.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show appInfoProvider;
import 'package:msx/msx_k_line/msx_widget/msx_kline_chart_widget.dart';
import 'package:msx/msx_widgets/msx_app_info_widget.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

void main() {
  Future<void> pumpChart(WidgetTester tester, {required bool isLoading}) async {
    await Lokalise.initMock();
    appInfoProvider = StateNotifierProvider((ref) => MSXAppInfoState(null));
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 300,
            child: MSXKlineChartWidget(
              isLoading: isLoading,
              pricePrecision: 2,
              secondaryCharts: const [],
              klineDatas: const [],
            ),
          ),
        ),
      ),
    ));
    // Logo loading 为无限循环动画，不能 pumpAndSettle，仅推进少量帧。
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('K 线加载中展示 Logo loading，不再使用系统圆形进度条', (tester) async {
    await pumpChart(tester, isLoading: true);

    expect(find.byType(KChartWidget), findsOneWidget);
    expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    // 无底框：不应出现带底框的 loading 容器
    expect(find.byType(MSXLogoLoadingBox), findsNothing);
  });

  testWidgets('K 线加载完成后不再展示 loading', (tester) async {
    await pumpChart(tester, isLoading: false);

    expect(find.byType(MSXLogoLoadingIndicator), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
