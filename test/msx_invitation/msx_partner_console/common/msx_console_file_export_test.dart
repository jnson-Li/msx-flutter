import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_commission_controllers.dart';
import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_commission_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_commission_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_commission_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_export.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_file_share.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_form_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_mock.dart';
import 'package:msx/msx_invitation/msx_partner_console/query/msx_console_order_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/query/msx_console_query_controllers.dart';
import 'package:msx/msx_invitation/msx_partner_console/query/msx_console_query_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/query/msx_console_query_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/query/msx_console_query_views.dart';

import '../msx_console_test_app.dart';

/// 记录导出请求的数据查询示例数据源。
class _RecordingQuerySource extends MSXConsoleQueryMockDataSource {
  final List<MSXAssetFilter> assetExports = [];
  final List<MSXOrderFilter> orderExports = [];

  @override
  Future<Uint8List> exportAssets(MSXAssetFilter filter) {
    assetExports.add(filter);
    return super.exportAssets(filter);
  }

  @override
  Future<Uint8List> exportOrders(MSXOrderMarket market, MSXOrderFilter filter) {
    orderExports.add(filter);
    return super.exportOrders(market, filter);
  }
}

/// 一次分享：文件名和内容。
class _Shared {
  _Shared(this.name, this.bytes);

  final String name;
  final List<int> bytes;
}

Future<void> _tapExport(WidgetTester tester) async {
  final button = find.byKey(MSXConsoleExportButton.buttonKey);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  final shared = <_Shared>[];
  late MSXConsoleFileSharer original;

  setUp(() {
    shared.clear();
    original = MSXConsoleFileShare.share;
    MSXConsoleFileShare.share = (context, bytes, name) async {
      shared.add(_Shared(name, bytes));
    };
  });

  tearDown(() {
    MSXConsoleFileShare.share = original;
    Get.reset();
  });

  test('导出文件名为页面名称.xlsx，去掉文件系统不允许的字符', () {
    expect(MSXConsoleFileShare.xlsxName('资产查询'), '资产查询.xlsx');
    expect(MSXConsoleFileShare.xlsxName('a/b:c'), 'a_b_c.xlsx');
  });

  testWidgets('佣金明细导出：下载 xlsx 后分享，文件名区分合约', (tester) async {
    await setUpConsoleTest(tester);
    await pumpConsoleApp(
      tester,
      Scaffold(
        body: MSXConsoleCommissionView(
          market: MSXCommissionMarket.contract,
          create: () => MSXConsoleCommissionController(
            market: MSXCommissionMarket.contract,
            dataSource: MSXConsoleCommissionMockDataSource(),
          ),
        ),
      ),
    );

    await _tapExport(tester);

    expect(shared.single.name, '佣金明细-合约.xlsx');
    expect(shared.single.bytes, MSXConsoleMock.xlsxBytes);
  });

  testWidgets('资产查询导出：与 Web 一致先二次确认，取消不导出，确认后按当前筛选导出', (tester) async {
    await setUpConsoleTest(tester);
    final source = _RecordingQuerySource();
    await pumpConsoleApp(
      tester,
      Scaffold(
        body: MSXConsoleAssetView(
          create: () => MSXConsoleAssetController(dataSource: source),
        ),
      ),
    );
    final l10n = consoleL10n(tester);

    await _tapExport(tester);
    expect(
        find.text(l10n.partner_console_export_asset_confirm), findsOneWidget);
    await tester.tap(find.byKey(MSXConsoleFormSheet.cancelKey));
    await tester.pumpAndSettle();
    expect(source.assetExports, isEmpty);
    expect(shared, isEmpty);

    await _tapExport(tester);
    await tester.tap(find.byKey(MSXConsoleFormSheet.confirmKey));
    await tester.pumpAndSettle();
    expect(source.assetExports.single, const MSXAssetFilter());
    expect(shared.single.name, '资产查询.xlsx');
  });

  testWidgets('订单导出：未指定 UID 不请求，指定 UID 后按当前条件导出', (tester) async {
    await setUpConsoleTest(tester);
    final source = _RecordingQuerySource();
    await pumpConsoleApp(
      tester,
      Scaffold(
        body: MSXConsoleOrderView(
          market: MSXOrderMarket.contract,
          create: (keyword) => MSXConsoleOrderController(
            market: MSXOrderMarket.contract,
            dataSource: source,
            initialKeyword: keyword,
          ),
        ),
      ),
    );

    await _tapExport(tester);
    expect(source.orderExports, isEmpty);
    expect(shared, isEmpty);
    expect(
      tester
          .widget<MSXConsoleExportButton>(find.byType(MSXConsoleExportButton))
          .exporter
          .status
          .value,
      MSXConsoleExportStatus.idle,
    );

    await pumpConsoleApp(tester, const SizedBox.shrink());
    await pumpConsoleApp(
      tester,
      Scaffold(
        body: MSXConsoleOrderView(
          market: MSXOrderMarket.spot,
          create: (_) => MSXConsoleOrderController(
            market: MSXOrderMarket.spot,
            dataSource: source,
            initialKeyword: '329648558131',
          ),
        ),
      ),
    );
    await _tapExport(tester);
    expect(source.orderExports.single.keyword, '329648558131');
    expect(shared.single.name, '现货订单.xlsx');
  });
}
