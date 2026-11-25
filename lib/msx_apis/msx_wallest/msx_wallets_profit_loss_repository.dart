import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_enum/msx_wallet_type_enum.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_analysis_profit_loss_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_profit_loss_analysis_model.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

class MSXWalletsProfitLossRepository {
  final MSXAnalysisAccountType type;

  MSXWalletsProfitLossRepository(this.type);

  String get _profitLossPath => '/ex/asset/profit-loss/${type.value}';

  /// 资产盈亏分析统计接口
  String get _stats => '$_profitLossPath/stats';
  /// 新资产盈亏分析统计接口
  String get _analysis => '/ex/spot/asset/asset/analysis';

  /// 盈亏分析图表查询接口
  String get _analysisChart => '$_profitLossPath/analysis/chart';

  /// 盈亏分析列表查询接口
  String get _analysisList => '$_profitLossPath/analysis/list';

  /// 资产分布查询接口
  String get _distribute => '$_profitLossPath/distribute';

  /// 合约资产盈亏统计查询接口
  String get _futureData => '$_profitLossPath/future-cata';
}

extension MSXWalletsProfitLossRepositoryExtension on MSXWalletsProfitLossRepository {
  /**
   * 资产盈亏分析统计
   *
   */
  Future<MSXProfitLossStats?> stats(String? type) async {
    // final result = await MSXRequest().get(path: _stats,queryParameters: {'type':type});
    // return result != null ? MSXProfitLossStats.fromJson(result) : null;
  }

  /**
   *  资产盈亏分析统计
   * 1：1天，2：7天，3：30天
   */
  Future<MSXProfitLossAnalysisModel?> analysis(String? type) async {
    final result = await MSXRequest().get(path: _analysis,queryParameters: {'type':type});
    return result != null ? MSXProfitLossAnalysisModel.fromJson(result) : null;
  }
  /// 盈亏分析图表查询
  /// [startTime] 开始时间
  /// [endTime] 结束时间
  Future<List<MSXAnalysisChartModel>?> analysisChart(
      {required int startTime, required int endTime}) async {
    final result = await MSXRequest().get(
        path: _analysisChart,
        queryParameters: {'startTime': startTime, 'endTime': endTime},
    );
    if (result is List) {
      return result.map((e) => MSXAnalysisChartModel.fromJson(e)).toList();
    }
    return null;
  }

  /// 盈亏分析列表查询
  /// [startTime] 开始时间
  /// [endTime] 结束时间
  /// [since] 起始id
  /// [pageSize] 每页条数
  /// [direct] 方向 PREV或NEXT
  Future<MSXAnalysisListModel?> analysisList({
    required int startTime,
    required int endTime,
    int? since,
    int? pageSize = 10,
    String? direct = 'NEXT',
  }) async {
    var params = {
      'startTime': startTime,
      'endTime': endTime,
      'since': since,
      'pageSize': pageSize,
      'direct': direct,
    };
    params.removeWhere((key, value) => value == null);
    final result =
        await MSXRequest().get(path: _analysisList, queryParameters: params);
    return result != null ? MSXAnalysisListModel.fromJson(result) : null;
  }

  /// 资产分布查询
  Future<List<MSXAnalysisDistributeModel>?> distribute() async {
    final result = await MSXRequest().get(path: _distribute);
    if (result is List) {
      return result.map((e) => MSXAnalysisDistributeModel.fromJson(e)).toList();
    }
    return null;
  }

  /// 合约资产盈亏统计查询
  /// [startTime] 开始时间
  /// [endTime] 结束时间
  Future<MSXAnalysisFutureDataModel?> futureData(
      {required int startTime, required int endTime}) async {
    final result = await MSXRequest().get(
        path: _futureData,
        queryParameters: {'startTime': startTime, 'endTime': endTime});
    return result != null ? MSXAnalysisFutureDataModel.fromJson(result) : null;
  }
}
