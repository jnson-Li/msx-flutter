import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_api_detail.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_api_record.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_cash_flow.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_halt_status.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_item.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_summary.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_filter_sheet.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_company_name.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';

/// C-1 列表的 Tab：进行中（含待派息）/ 已结束。
enum MSXCorporateActionTab {
  ongoing('ONGOING'),
  finished('FINISHED');

  const MSXCorporateActionTab(this.value);

  /// 接口 `tab` 参数值
  final String value;
}

/// C-1 列表一页的结果。
class MSXCorporateActionPageResult {
  const MSXCorporateActionPageResult({
    required this.items,
    required this.total,
    required this.page,
    required this.size,
  });

  final List<MSXCorporateActionItem> items;

  /// 服务端总条数
  final int total;
  final int page;
  final int size;

  /// 是否还有下一页：按服务端总数判断，不按本页条数猜测。
  bool get hasMore => page * size < total;
}

/// 按交易对名（如 `aapl_usdt`）查公司名，查不到返回空串。
typedef MSXCorporateActionCompanyNameResolver = String Function(String symbol);

/// 筛选时间范围换算出的接口日期参数（`yyyy-MM-dd`，美东自然日），为空表示不限制。
class MSXCorporateActionDateRange {
  const MSXCorporateActionDateRange({this.startDate, this.endDate});

  /// 起始日期：N-1 天前（含当天）的美东日期
  final String? startDate;

  /// 结束日期：当天的美东日期
  final String? endDate;
}

/// 公司行动接口仓库。接口需要登录态，由网关注入用户，不传 user/account 参数。
class MSXCorporateActionRepository {
  MSXCorporateActionRepository({
    MSXRequest? request,
    MSXCorporateActionCompanyNameResolver? companyNameResolver,
  })  : _request = request,
        _companyNameResolver =
            companyNameResolver ?? defaultCompanyNameResolver;

  /// 测试可注入内存 Dio 的请求客户端
  final MSXRequest? _request;
  final MSXCorporateActionCompanyNameResolver _companyNameResolver;

  /// 服务端 size 上限为 50
  static const maxPageSize = 50;

  static const recordsPath = '/ex/spot/order/rwa/corporate-actions/records';

  static const cashFlowsPath =
      '/ex/spot/order/rwa/corporate-actions/cash-flows';

  /// C-3 入口角标摘要，需要登录态
  static const summaryPath = '/ex/spot/order/rwa/corporate-actions/summary';

  /// C-4 公开接口，不需要登录态
  static const statusPath =
      '/ex/spot/market/public/rwa/corporate-actions/status';

  /// 默认公司名解析：只读已加载的 RWA 现货配置缓存，不触发网络请求；
  /// 中文、繁体取中文名，其他语言取英文名，缓存缺失时返回空串。
  static String defaultCompanyNameResolver(String symbol) {
    final config = MSXSpotMarketConfigRepository.forProduct(MSXSpotProduct.rwa)
        .peekSpotMarketConfig(symbol: symbol);
    if (config == null) return '';
    return msxRwaLocalizedCompanyName(
          chinese: MSXAppInfoManager().languageIsChinese(),
          companyNameZh: config.companyNameZh,
          companyNameEn: config.companyNameEn,
        ) ??
        '';
  }

  /// 事件类型筛选 → 接口 `type`
  static String typeParam(MSXCorporateActionEventFilter event) {
    switch (event) {
      case MSXCorporateActionEventFilter.all:
        return 'ALL';
      case MSXCorporateActionEventFilter.split:
        return 'SPLIT';
      case MSXCorporateActionEventFilter.reverseSplit:
        return 'REVERSE_SPLIT';
      case MSXCorporateActionEventFilter.dividend:
        return 'DIVIDEND';
    }
  }

  /// 时间范围筛选 → 接口 `startDate` / `endDate`（`yyyy-MM-dd`，按除权日过滤）。
  ///
  /// 按美东自然日计算，与接口返回的除权日同一时区：结束日期是美东今天，起始日期是
  /// 「美东今天往前推 N-1 天」，因此「近 7 天」恰好是 7 个自然日（含今天）。
  /// 「全部」不传日期。[now] 只给测试注入。
  static MSXCorporateActionDateRange dateRange(
    MSXCorporateActionTimeFilter time, {
    DateTime? now,
  }) {
    int? days;
    switch (time) {
      case MSXCorporateActionTimeFilter.all:
        days = null;
        break;
      case MSXCorporateActionTimeFilter.last7Days:
        days = 7;
        break;
      case MSXCorporateActionTimeFilter.last30Days:
        days = 30;
        break;
      case MSXCorporateActionTimeFilter.last90Days:
        days = 90;
        break;
    }
    if (days == null) return const MSXCorporateActionDateRange();
    final current = (now ?? DateTime.now()).millisecondsSinceEpoch;
    // 先取美东「今天」的日期，再在日历上往前推 N-1 天，跨月、跨年、闰年由 DateTime 处理；
    // 不能用「减 N×24 小时」，否则夏令时切换那天会差一小时。
    final today = MSXCorporateActionApiRecord.easternDate(current).split('-');
    final base = DateTime.utc(
        int.parse(today[0]), int.parse(today[1]), int.parse(today[2]));
    final start = base.subtract(Duration(days: days - 1));
    String format(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    return MSXCorporateActionDateRange(
      startDate: format(start),
      endDate: format(base),
    );
  }

  /// C-1 我的公司行动列表。
  ///
  /// [type] 传接口枚举（`ALL` / `SPLIT` / `REVERSE_SPLIT` / `DIVIDEND`），
  /// [symbol] 必须是交易对名（如 `aapl_usdt`），为空时不传。
  /// 接口失败会抛出异常，由调用方转为失败状态；返回 null 表示响应体缺失。
  Future<MSXCorporateActionPageResult?> getRecords({
    required MSXCorporateActionTab tab,
    String type = 'ALL',
    String? symbol,
    String? startDate,
    String? endDate,
    int page = 1,
    int size = 20,
  }) async {
    final pageSize = size.clamp(1, maxPageSize);
    final query = <String, dynamic>{
      'tab': tab.value,
      'type': type,
      'page': page,
      'size': pageSize,
      if (symbol != null && symbol.isNotEmpty) 'symbol': symbol,
      if (startDate != null) 'startDate': startDate,
      if (endDate != null) 'endDate': endDate,
    };
    final result = await (_request ?? MSXRequest())
        .get(path: recordsPath, queryParameters: query);
    return parseRecords(
      result,
      page: page,
      size: pageSize,
      companyNameResolver: _companyNameResolver,
    );
  }

  /// C-2 公司行动详情。接口需要登录态，由网关注入用户，不传 user/account 参数。
  ///
  /// [id] 为列表记录 id。接口返回 `CA_001`（记录不存在或不属于当前用户）时会抛出业务异常，
  /// 由调用方统一展示「记录不存在」；响应体缺失或无法识别时返回 null，调用方按失败处理。
  Future<MSXCorporateActionItem?> getRecordDetail(String id) async {
    final recordId = id.trim();
    if (recordId.isEmpty) return null;
    final result = await (_request ?? MSXRequest())
        .get(path: '$recordsPath/${Uri.encodeComponent(recordId)}',
            routeTemplate: '$recordsPath/:recordId');
    final detail = MSXCorporateActionApiDetail.tryParse(result);
    if (detail == null) return null;
    return detail.toItem(
      companyName: _companyNameResolver(detail.record.symbol),
    );
  }

  /// C-3 公司行动入口角标摘要，用于个人中心入口判断是否展示角标。
  ///
  /// 接口需要登录态，由网关注入用户，不传 user/account 参数；调用方只应在已登录时请求，
  /// 未登录时接口返回 0 条、不报错，但客户端不需要发这一次请求。
  /// 接口失败会抛出异常，由调用方决定处理；响应体缺失或异常按没有进行中处理，不误展示角标。
  Future<MSXCorporateActionSummary> getSummary() async {
    final result = await (_request ?? MSXRequest()).get(path: summaryPath);
    return MSXCorporateActionSummary.fromJson(result);
  }

  /// C-4 标的公司行动状态（公开接口，不依赖登录态，不带用户 Token 以外的任何用户参数）。
  ///
  /// 后端只接受一个交易对：[symbol] 为交易对名（如 `aapl_usdt`），会去空白并转小写，
  /// 作为唯一的查询参数 `symbol` 传出，不再拼接多个。为空时不发请求，直接返回空 map。
  /// 返回以交易对名（小写）为 key 的状态，接口没有返回的标的不在 map 里，
  /// 调用方应按未停牌处理。
  /// 接口失败会抛出异常，调用方决定是否忽略；响应体异常按没有公司行动处理，不误禁用交易。
  Future<Map<String, MSXCorporateActionHaltStatus>> getHaltStatus(
    String symbol,
  ) async {
    final target = symbol.trim().toLowerCase();
    if (target.isEmpty) return const {};
    final result = await (_request ?? MSXRequest()).get(
      path: statusPath,
      queryParameters: {'symbol': target},
    );
    return MSXCorporateActionHaltStatus.parseMap(result);
  }

  /// C-5 资金记录「公司行动」现金流水，只列已到账的记录。
  ///
  /// 接口需要登录态，由网关注入用户，不传 user/account 参数；[type] 为空时取全部。
  /// [startTime] / [endTime] 为毫秒时间戳，为空时不传。
  /// 接口失败会抛出异常，由调用方转为失败状态；响应体缺失返回 null。
  Future<MSXCorporateActionCashFlowPage?> getCashFlows({
    MSXCorporateActionCashFlowType type = MSXCorporateActionCashFlowType.all,
    int? startTime,
    int? endTime,
    int page = 1,
    int size = 20,
  }) async {
    final pageSize = size.clamp(1, maxPageSize);
    final query = <String, dynamic>{
      'type': type.value,
      'page': page,
      'size': pageSize,
      if (startTime != null) 'startTime': startTime,
      if (endTime != null) 'endTime': endTime,
    };
    final result = await (_request ?? MSXRequest())
        .get(path: cashFlowsPath, queryParameters: query);
    return MSXCorporateActionCashFlowPage.tryParse(
      result,
      page: page,
      pageSize: pageSize,
    );
  }

  /// 解析 C-1 的 `data`。无法识别的记录（缺关键字段或未知类型、状态）会被丢弃，
  /// 但 `total` 仍保留服务端值，保证分页判断不受影响。
  static MSXCorporateActionPageResult? parseRecords(
    Object? data, {
    required int page,
    required int size,
    MSXCorporateActionCompanyNameResolver? companyNameResolver,
  }) {
    if (data is! Map) return null;
    final json = Map<String, dynamic>.from(data);
    final list = json['list'];
    final items = <MSXCorporateActionItem>[];
    if (list is List) {
      for (final raw in list) {
        if (raw is! Map) continue;
        final record = MSXCorporateActionApiRecord.tryParse(
            Map<String, dynamic>.from(raw));
        if (record == null) continue;
        final item = record.toItem(
          companyName: companyNameResolver?.call(record.symbol) ?? '',
        );
        if (item != null) items.add(item);
      }
    }
    return MSXCorporateActionPageResult(
      items: items,
      total: int.tryParse('${json['total'] ?? ''}') ?? items.length,
      page: int.tryParse('${json['page'] ?? ''}') ?? page,
      size: int.tryParse('${json['size'] ?? ''}') ?? size,
    );
  }
}
