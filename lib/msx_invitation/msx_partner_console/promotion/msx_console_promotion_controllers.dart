import 'package:get/get.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_error.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/msx_console_data_sources.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_models.dart';

/// 写操作的结果，页面据此提示成功、失败或邀请码重复。
enum MSXConsoleSubmitResult { success, failed, ignored, duplicated }

/// 推广工具三个页面共用的读写逻辑：首次加载状态 + 防重复提交。
abstract class _PromotionController extends GetxController {
  _PromotionController(this.dataSource);

  final MSXConsolePromotionDataSource dataSource;
  final Rx<MSXConsoleLoadStatus> status = MSXConsoleLoadStatus.loading.obs;
  final RxBool submitting = false.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load();

  /// 执行一次写操作：提交中重复触发直接忽略，失败只记录类型不记录内容。
  ///
  /// 接口返回 [duplicateCode] 对应的业务码时返回 duplicated，页面提示重复而不是通用失败。
  Future<MSXConsoleSubmitResult> submit(
    String action,
    Future<void> Function() task, {
    String? duplicateCode,
  }) async {
    if (submitting.value) {
      return MSXConsoleSubmitResult.ignored;
    }
    submitting.value = true;
    try {
      await task();
      return MSXConsoleSubmitResult.success;
    } catch (error) {
      final code = MSXConsoleErrorCode.of(error);
      logger.e('partner console $action failed: '
          'errorType=${error.runtimeType}, code=$code');
      return duplicateCode != null && code == duplicateCode
          ? MSXConsoleSubmitResult.duplicated
          : MSXConsoleSubmitResult.failed;
    } finally {
      if (!isClosed) {
        submitting.value = false;
      }
    }
  }

  /// 首次加载：失败展示错误状态。
  Future<void> guardLoad(String action, Future<int> Function() task) async {
    status.value = MSXConsoleLoadStatus.loading;
    try {
      final count = await task();
      if (!isClosed) {
        status.value = MSXConsoleLoadStatus.fromCount(count);
      }
    } catch (error) {
      logger
          .e('partner console $action failed: errorType=${error.runtimeType}');
      if (!isClosed) {
        status.value = MSXConsoleLoadStatus.error;
      }
    }
  }
}

/// 邀请码列表：加载列表和我当前的返佣比例，创建邀请码、修改备注。
class MSXConsoleInviteCodeController extends _PromotionController {
  MSXConsoleInviteCodeController({MSXConsolePromotionDataSource? dataSource})
      : super(dataSource ?? MSXConsoleDataSources.promotion());

  final RxList<MSXInviteCodeItem> codes = <MSXInviteCodeItem>[].obs;
  final Rxn<MSXRebateAllowance> allowance = Rxn<MSXRebateAllowance>();

  @override
  Future<void> load() => guardLoad('invite code load', () async {
        final results = await Future.wait([
          dataSource.fetchInviteCodes(),
          dataSource.fetchRebateAllowance(),
        ]);
        codes.assignAll(results[0] as List<MSXInviteCodeItem>);
        allowance.value = results[1] as MSXRebateAllowance;
        return codes.length;
      });

  /// 创建邀请码后重新拉取列表；邀请码不合法或上限未就绪（没有可分配返佣）时不发起请求。
  /// 我的占比允许为 0，与 Web 一致。
  Future<MSXConsoleSubmitResult> createInviteCode({
    required String code,
    required String remark,
    required MSXInviteCodeSplit split,
  }) {
    if (!split.contract.available ||
        !split.spot.available ||
        !MSXPromotionRules.isValidCode(code)) {
      return Future.value(MSXConsoleSubmitResult.ignored);
    }
    return submit(
      'create invite code',
      () async {
        await dataSource.createInviteCode(
          code: code.trim().toUpperCase(),
          remark: remark.trim(),
          split: split,
        );
        final latest = await dataSource.fetchInviteCodes();
        if (!isClosed) {
          codes.assignAll(latest);
          status.value = MSXConsoleLoadStatus.fromCount(latest.length);
        }
      },
      duplicateCode: MSXConsoleErrorCode.inviteCodeExists,
    );
  }

  /// 设为默认后重新拉取列表，默认标记以服务端为准
  Future<MSXConsoleSubmitResult> setDefault(String id) {
    return submit('set default invite code', () async {
      await dataSource.setDefaultInviteCode(id);
      await _reload();
    });
  }

  Future<MSXConsoleSubmitResult> delete(String id) {
    return submit('delete invite code', () async {
      await dataSource.deleteInviteCode(id);
      await _reload();
    });
  }

  Future<void> _reload() async {
    final latest = await dataSource.fetchInviteCodes();
    if (!isClosed) {
      codes.assignAll(latest);
      status.value = MSXConsoleLoadStatus.fromCount(latest.length);
    }
  }

  Future<MSXConsoleSubmitResult> saveRemark(String id, String remark) {
    return submit('update remark', () async {
      await dataSource.updateRemark(id, remark.trim());
      final index = codes.indexWhere((item) => item.id == id);
      if (index >= 0) {
        codes[index] = codes[index].copyWith(remark: remark.trim());
      }
    });
  }
}
