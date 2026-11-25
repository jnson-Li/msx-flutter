import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_cash_flow.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_record.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_item.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_summary.dart';
import 'package:msx/msx_corporate_action/msx_repository/msx_corporate_action_repository.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_quota/msx_quota_rwa_currency.dart';

import 'fixtures/msx_corporate_action_list_fixture.dart';
import 'fixtures/msx_corporate_action_record_fixture.dart';

/// 记录一次 C-1 请求的参数，供测试断言。
class MSXCorporateActionFakeCall {
  const MSXCorporateActionFakeCall({
    required this.tab,
    required this.type,
    required this.startDate,
    required this.endDate,
    required this.page,
    required this.size,
  });

  final MSXCorporateActionTab tab;
  final String type;
  final String? startDate;
  final String? endDate;
  final int page;
  final int size;
}

/// 测试用公司行动仓库：不访问网络，按 Tab 返回预置数据，并记录请求参数。
///
/// 默认返回设计稿同款 mock 样本；[failTabs] 中的 Tab 抛出异常模拟接口失败，
/// [pages] 可按 Tab 指定分页数据（每个元素是一页）。
class MSXCorporateActionFakeRepository extends MSXCorporateActionRepository {
  MSXCorporateActionFakeRepository({
    this.ongoing,
    this.finished,
    this.pages,
    this.total,
    this.failTabs = const {},
    this.empty = false,
  });

  final List<MSXCorporateActionItem>? ongoing;
  final List<MSXCorporateActionItem>? finished;

  /// 按 Tab 指定分页数据；有值时优先于 [ongoing] / [finished]
  final Map<MSXCorporateActionTab, List<List<MSXCorporateActionItem>>>? pages;

  /// 服务端总条数；为空时按已提供数据总数计算
  final int? total;
  final Set<MSXCorporateActionTab> failTabs;

  /// 为 true 时两个 Tab 都返回空列表
  final bool empty;

  final calls = <MSXCorporateActionFakeCall>[];

  /// 可修改，让同一个仓库在重试时从失败切换到成功
  late Set<MSXCorporateActionTab> failing = {...failTabs};

  /// 详情请求的记录 id，供测试断言
  final detailCalls = <String>[];

  /// 详情接口的预置结果：key 为记录 id；没有预置时返回 null（按失败处理）
  Map<String, MSXCorporateActionItem> details = {};

  /// 为 true 时详情请求抛出异常，模拟接口失败
  bool detailFailing = false;

  /// 详情请求抛出的指定异常，优先于 [detailFailing]；用来模拟 CA_001 等业务异常
  Object? detailError;

  @override
  Future<MSXCorporateActionItem?> getRecordDetail(String id) async {
    detailCalls.add(id);
    if (detailError != null) throw detailError!;
    if (detailFailing) throw StateError('模拟详情接口失败');
    return details[id];
  }

  @override
  Future<MSXCorporateActionPageResult?> getRecords({
    required MSXCorporateActionTab tab,
    String type = 'ALL',
    String? symbol,
    String? startDate,
    String? endDate,
    int page = 1,
    int size = 20,
  }) async {
    calls.add(MSXCorporateActionFakeCall(
      tab: tab,
      type: type,
      startDate: startDate,
      endDate: endDate,
      page: page,
      size: size,
    ));
    if (failing.contains(tab)) throw StateError('模拟接口失败');
    final tabPages = pages?[tab];
    if (tabPages != null) {
      final all = [for (final p in tabPages) ...p];
      final index = page - 1;
      // 假数据按预置的每页条数分页：size 取首页条数，hasMore 才与 total 自洽
      return MSXCorporateActionPageResult(
        items: index < tabPages.length ? tabPages[index] : const [],
        total: total ?? all.length,
        page: page,
        size: tabPages.first.length,
      );
    }
    final items = empty
        ? const <MSXCorporateActionItem>[]
        : (tab == MSXCorporateActionTab.ongoing
            ? (ongoing ?? MSXCorporateActionListFixture.ongoing())
            : (finished ?? MSXCorporateActionListFixture.ended()));
    return MSXCorporateActionPageResult(
      items: items,
      total: total ?? items.length,
      page: page,
      size: size,
    );
  }
}

/// 隔离公司 logo 的币种配置请求：把全局目录换成不访问网络的实例，
/// 页面测试结束后由 [addTearDown] 还原，避免真实请求留下定时器。
void isolateCompanyLogoDirectory(
  void Function(void Function()) addTearDown, {
  Map<String, MSXCurrencyConfig> currencies = const {},
}) {
  final original = MSXQuotaRwaCurrencyDirectory.instance;
  MSXQuotaRwaCurrencyDirectory.instance = MSXQuotaRwaCurrencyDirectory(
    fetch: () async => currencies,
    sharedCurrencies: () => null,
  );
  addTearDown(() => MSXQuotaRwaCurrencyDirectory.instance = original);
}

/// 记录一次 C-5 请求的参数，供测试断言。
class MSXCorporateActionFakeCashFlowCall {
  const MSXCorporateActionFakeCashFlowCall({
    required this.type,
    required this.startTime,
    required this.endTime,
    required this.page,
    required this.size,
  });

  final MSXCorporateActionCashFlowType type;
  final int? startTime;
  final int? endTime;
  final int page;
  final int size;
}

/// 测试用现金流水仓库：不访问网络，按页返回预置记录，并记录请求参数。
///
/// 默认返回设计稿同款三条记录；[pages] 可按页指定数据，[total] 决定是否还有下一页。
class MSXCorporateActionFakeCashFlowRepository
    extends MSXCorporateActionRepository {
  MSXCorporateActionFakeCashFlowRepository({
    this.pages,
    this.total,
    this.failing = false,
    this.nullBody = false,
  });

  final List<List<MSXCorporateActionRecord>>? pages;
  final int? total;

  /// 为 true 时请求抛出异常，模拟接口失败；可在测试中修改以模拟重试成功
  bool failing;

  /// 为 true 时返回 null，模拟响应体缺失
  bool nullBody;

  final calls = <MSXCorporateActionFakeCashFlowCall>[];

  @override
  Future<MSXCorporateActionCashFlowPage?> getCashFlows({
    MSXCorporateActionCashFlowType type = MSXCorporateActionCashFlowType.all,
    int? startTime,
    int? endTime,
    int page = 1,
    int size = 20,
  }) async {
    calls.add(MSXCorporateActionFakeCashFlowCall(
      type: type,
      startTime: startTime,
      endTime: endTime,
      page: page,
      size: size,
    ));
    if (failing) throw StateError('模拟现金流水接口失败');
    if (nullBody) return null;
    final data = pages ?? [MSXCorporateActionRecordFixture.records()];
    final index = page - 1;
    final all = [for (final p in data) ...p];
    final count = total ?? all.length;
    return MSXCorporateActionCashFlowPage(
      items: index < data.length ? data[index] : const [],
      hasNext: page * data.first.length < count,
      total: count,
    );
  }
}

/// 只处理 C-3 入口角标的测试仓库：不访问网络，默认没有进行中。
///
/// 个人中心页面进入时会请求 C-3，测试里统一注入它，避免请求落到真实接口；
/// 需要展示角标时改 [summary]。
class MSXCorporateActionFakeSummaryRepository
    extends MSXCorporateActionRepository {
  MSXCorporateActionFakeSummaryRepository({
    this.summary = MSXCorporateActionSummary.none,
  });

  MSXCorporateActionSummary summary;

  @override
  Future<MSXCorporateActionSummary> getSummary() async => summary;
}
