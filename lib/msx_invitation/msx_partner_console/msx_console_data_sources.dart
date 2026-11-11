import 'package:flutter/foundation.dart';
import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_commission_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_commission_remote_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/msx_console_dashboard_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/msx_console_dashboard_remote_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_performance_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_performance_remote_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_remote_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/query/msx_console_query_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/query/msx_console_query_remote_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/risk_rule/msx_console_risk_rule_view.dart';

/// 各模块 Controller 未显式传入数据源时使用的默认实现。
///
/// 线上默认请求真实接口；单测调用 [useMock] 切换为示例数据，避免挂载页面时请求网络，
/// 结束后调用 [useRemote] 恢复。
class MSXConsoleDataSources {
  MSXConsoleDataSources._();

  static bool _mock = false;

  @visibleForTesting
  static void useMock() => _mock = true;

  @visibleForTesting
  static void useRemote() => _mock = false;

  static MSXConsoleDashboardDataSource dashboard() => _mock
      ? MSXConsoleDashboardMockDataSource()
      : MSXConsoleDashboardRemoteDataSource();

  static MSXConsoleRiskRuleDataSource riskRule() => _mock
      ? MSXConsoleRiskRuleMockDataSource()
      : MSXConsoleRiskRuleRemoteDataSource();

  static MSXConsoleCommissionDataSource commission() => _mock
      ? MSXConsoleCommissionMockDataSource()
      : MSXConsoleCommissionRemoteDataSource();

  static MSXConsolePerformanceDataSource performance() => _mock
      ? MSXConsolePerformanceMockDataSource()
      : MSXConsolePerformanceRemoteDataSource();

  static MSXConsolePromotionDataSource promotion() => _mock
      ? MSXConsolePromotionMockDataSource()
      : MSXConsolePromotionRemoteDataSource();

  static MSXConsoleQueryDataSource query() => _mock
      ? MSXConsoleQueryMockDataSource()
      : MSXConsoleQueryRemoteDataSource();
}
