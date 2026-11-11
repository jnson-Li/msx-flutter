import 'package:get/get.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_keyword_filter.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_list_controller.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/msx_console_data_sources.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_export_task.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_performance_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_performance_models.dart';

MSXConsolePerformanceDataSource _defaultSource() =>
    MSXConsoleDataSources.performance();

String? _currentUid() => MSXUserInfoManager().userId;

/// 我的表现各列表共用的操作：查看余额、返佣上限、升级 / 修改合伙人、修改备注。
///
/// 写操作提交中重复触发直接忽略；失败只记录错误类型，由页面提示。
class MSXConsolePerformanceOps {
  MSXConsolePerformanceOps(this._dataSource, this._currentUid);

  final MSXConsolePerformanceDataSource _dataSource;
  final String? Function() _currentUid;
  final RxBool submitting = false.obs;

  /// 是否为当前登录用户自己：自己不展示查看余额，也不能升级，与 Web 一致
  bool isSelf(String uid) {
    final current = _currentUid();
    return current != null && current.isNotEmpty && current == uid;
  }

  Future<MSXUserBalance> balance(String uid) =>
      _dataSource.fetchUserBalance(uid);

  Future<MSXCommissionLimit> commissionLimit() =>
      _dataSource.fetchCommissionLimit();

  Future<bool> upgrade(MSXPartnerRateDraft draft) =>
      _submit('upgrade partner', () => _dataSource.upgradeToPartner(draft));

  Future<bool> updatePartner(MSXPartnerRateDraft draft) =>
      _submit('update partner', () => _dataSource.updatePartner(draft));

  Future<bool> saveRemark(String uid, String remark) =>
      _submit('update remark', () => _dataSource.updateRemark(uid, remark));

  Future<bool> _submit(String action, Future<void> Function() task) async {
    if (submitting.value) {
      return false;
    }
    submitting.value = true;
    try {
      await task();
      return true;
    } catch (error) {
      logger.e('partner console $action failed: '
          'errorType=${error.runtimeType}');
      return false;
    } finally {
      submitting.value = false;
    }
  }
}

/// 我的表现 · 直属直客：UID + 时间筛选、分页、导出，以及升级、查看余额和备注。
class MSXConsoleDirectClientController extends MSXConsoleListController<
    MSXDirectClientRow, MSXConsoleKeywordFilter> {
  MSXConsoleDirectClientController({
    MSXConsolePerformanceDataSource? dataSource,
    String? Function()? currentUid,
    bool autoLoad = true,
  })  : _dataSource = dataSource ?? _defaultSource(),
        super(
            defaultFilter: const MSXConsoleKeywordFilter(),
            autoLoad: autoLoad) {
    ops = MSXConsolePerformanceOps(_dataSource, currentUid ?? _currentUid);
  }

  final MSXConsolePerformanceDataSource _dataSource;
  late final MSXConsolePerformanceOps ops;

  /// 直客数据导出任务
  late final MSXConsoleExportTasks exportTasks =
      MSXConsoleExportTasks(_dataSource, MSXConsoleExportBiz.director);

  @override
  Future<MSXConsolePage<MSXDirectClientRow>> fetchPage(
    MSXConsoleKeywordFilter filter,
    MSXConsolePageRequest request,
  ) =>
      _dataSource.fetchDirectClients(filter, request);

  /// 直客且不是自己时才能升级为合伙人
  bool canUpgrade(MSXDirectClientRow row) =>
      row.canUpgrade && !ops.isSelf(row.uid);

  /// 写操作成功后重新加载列表，与 Web 一致以服务端数据为准
  Future<bool> upgrade(MSXPartnerRateDraft draft) =>
      _thenRefresh(ops.upgrade(draft));

  Future<bool> saveRemark(String uid, String remark) =>
      _thenRefresh(ops.saveRemark(uid, remark));

  Future<bool> _thenRefresh(Future<bool> task) async {
    final ok = await task;
    if (ok && !isClosed) {
      await refreshList();
    }
    return ok;
  }
}

/// 我的表现 · 合伙人：名称 / UID / 代理级别 / 时间筛选、分页、导出，
/// 以及修改、查看详情、逐级查看下级、查看余额和备注。
class MSXConsolePartnerController
    extends MSXConsoleListController<MSXPartnerRow, MSXPartnerFilter> {
  MSXConsolePartnerController({
    MSXConsolePerformanceDataSource? dataSource,
    String? Function()? currentUid,
    bool autoLoad = true,
  })  : _dataSource = dataSource ?? _defaultSource(),
        super(defaultFilter: const MSXPartnerFilter(), autoLoad: autoLoad) {
    ops = MSXConsolePerformanceOps(_dataSource, currentUid ?? _currentUid);
  }

  final MSXConsolePerformanceDataSource _dataSource;
  late final MSXConsolePerformanceOps ops;

  /// 合伙人数据导出任务
  late final MSXConsoleExportTasks exportTasks =
      MSXConsoleExportTasks(_dataSource, MSXConsoleExportBiz.partner);

  /// 逐级查看下级时经过的上级 UID，最后一个为当前层级的上一级
  final RxList<String> superiors = <String>[].obs;

  @override
  Future<MSXConsolePage<MSXPartnerRow>> fetchPage(
    MSXPartnerFilter filter,
    MSXConsolePageRequest request,
  ) =>
      _dataSource.fetchPartners(filter, request);

  /// 查看某个合伙人的下级：与 Web 一致以该合伙人 UID 作为 uid 查询，并记住当前层级
  Future<void> viewLower(String uid) {
    superiors.add(filter.value.uid);
    return applyFilter(filter.value.copyWith(uid: uid));
  }

  /// 返回上一层级
  Future<void> backToSuperior() {
    if (superiors.isEmpty) {
      return Future.value();
    }
    final previous = superiors.removeLast();
    return applyFilter(filter.value.copyWith(uid: previous));
  }

  /// 重置筛选同时回到第一层
  @override
  Future<void> resetFilter() {
    superiors.clear();
    return super.resetFilter();
  }

  Future<bool> updatePartner(MSXPartnerRateDraft draft) =>
      _thenRefresh(ops.updatePartner(draft));

  Future<bool> saveRemark(String uid, String remark) =>
      _thenRefresh(ops.saveRemark(uid, remark));

  Future<bool> _thenRefresh(Future<bool> task) async {
    final ok = await task;
    if (ok && !isClosed) {
      await refreshList();
    }
    return ok;
  }
}

/// 我的表现 · 合伙人直客：直客 UID / 所属合伙人 / 时间筛选、分页、导出。
class MSXConsolePartnerClientController extends MSXConsoleListController<
    MSXPartnerClientRow, MSXPartnerClientFilter> {
  MSXConsolePartnerClientController({
    MSXConsolePerformanceDataSource? dataSource,
    String? Function()? currentUid,
    bool autoLoad = true,
  })  : _dataSource = dataSource ?? _defaultSource(),
        super(
            defaultFilter: const MSXPartnerClientFilter(), autoLoad: autoLoad) {
    ops = MSXConsolePerformanceOps(_dataSource, currentUid ?? _currentUid);
  }

  final MSXConsolePerformanceDataSource _dataSource;
  late final MSXConsolePerformanceOps ops;

  /// 合伙人直客数据导出任务
  late final MSXConsoleExportTasks exportTasks =
      MSXConsoleExportTasks(_dataSource, MSXConsoleExportBiz.partnerClient);

  /// 合伙人选择浮层的选项：按名称展示，选中后按 UID 筛选；加载失败时只提供「全部」。
  Future<List<MSXPartnerOption>> partnerOptions() async {
    try {
      return await _dataSource.fetchPartnerOptions();
    } catch (error) {
      logger.e('partner console partner options failed: '
          'errorType=${error.runtimeType}');
      return const [];
    }
  }

  @override
  Future<MSXConsolePage<MSXPartnerClientRow>> fetchPage(
    MSXPartnerClientFilter filter,
    MSXConsolePageRequest request,
  ) =>
      _dataSource.fetchPartnerClients(filter, request);
}

/// 我的表现某一类数据的导出任务：创建任务和查询任务列表，供导出浮层使用。
class MSXConsoleExportTasks {
  MSXConsoleExportTasks(this._dataSource, this.biz);

  final MSXConsolePerformanceDataSource _dataSource;
  final MSXConsoleExportBiz biz;

  Future<MSXConsoleExportCreateResult> create(MSXConsoleDateRange range) =>
      _dataSource.createExportTask(biz, range);

  Future<List<MSXConsoleExportTask>> fetch() =>
      _dataSource.fetchExportTasks(biz);
}

/// 推广表现的数据来源：邀请码或短链接。
enum MSXPromotionPerformanceKind { inviteCode, shortLink }

/// 我的表现 · 邀请码 / 短链接：无筛选的分页表现列表。
class MSXConsolePromotionPerformanceController
    extends MSXConsoleListController<MSXPromotionPerformanceRow, int> {
  MSXConsolePromotionPerformanceController({
    required this.kind,
    MSXConsolePerformanceDataSource? dataSource,
    bool autoLoad = true,
  })  : _dataSource = dataSource ?? _defaultSource(),
        super(defaultFilter: 0, autoLoad: autoLoad);

  final MSXPromotionPerformanceKind kind;
  final MSXConsolePerformanceDataSource _dataSource;

  @override
  Future<MSXConsolePage<MSXPromotionPerformanceRow>> fetchPage(
    int filter,
    MSXConsolePageRequest request,
  ) {
    return kind == MSXPromotionPerformanceKind.inviteCode
        ? _dataSource.fetchInviteCodePerformance(request)
        : _dataSource.fetchShortLinkPerformance(request);
  }
}
