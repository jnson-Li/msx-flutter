import 'package:get/get.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_error.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/msx_console_data_sources.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_models.dart';

/// 写操作的结果，页面据此提示成功或失败；[duplicated] 为邀请码或短链接重复。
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

/// 短链接列表：加载列表、可选域名和邀请码，创建短链接。
class MSXConsoleShortLinkController extends _PromotionController {
  MSXConsoleShortLinkController({MSXConsolePromotionDataSource? dataSource})
      : super(dataSource ?? MSXConsoleDataSources.promotion());

  final RxList<MSXShortLinkItem> links = <MSXShortLinkItem>[].obs;
  final RxList<String> domains = <String>[].obs;
  final RxList<String> inviteCodes = <String>[].obs;

  @override
  Future<void> load() => guardLoad('short link load', () async {
        final results = await Future.wait([
          dataSource.fetchShortLinks(),
          dataSource.fetchShortLinkDomains(),
          dataSource.fetchInviteCodes(),
        ]);
        links.assignAll(results[0] as List<MSXShortLinkItem>);
        domains.assignAll(results[1] as List<String>);
        inviteCodes.assignAll(
          (results[2] as List<MSXInviteCodeItem>).map((item) => item.code),
        );
        return links.length;
      });

  /// 创建短链接后重新拉取列表；必填项缺失、后缀或目标链接不合法时不发起请求。
  Future<MSXConsoleSubmitResult> createShortLink(MSXShortLinkDraft draft) {
    if (!MSXPromotionRules.isDraftComplete(draft) ||
        !MSXPromotionRules.isValidCode(draft.suffix) ||
        !MSXPromotionRules.isAllowedTargetUrl(draft.targetUrl, draft.domain)) {
      return Future.value(MSXConsoleSubmitResult.ignored);
    }
    return submit(
      'create short link',
      () async {
        await dataSource.createShortLink(draft);
        final latest = await dataSource.fetchShortLinks();
        if (!isClosed) {
          links.assignAll(latest);
          status.value = MSXConsoleLoadStatus.fromCount(latest.length);
        }
      },
      duplicateCode: MSXConsoleErrorCode.shortLinkExists,
    );
  }

  /// 编辑短链接名称和备注；名称不能为空
  Future<MSXConsoleSubmitResult> updateLink(
    MSXShortLinkItem item, {
    required String name,
    required String remark,
  }) {
    if (name.trim().isEmpty) {
      return Future.value(MSXConsoleSubmitResult.ignored);
    }
    return submit('update short link', () async {
      await dataSource.updateShortLink(item, name: name, remark: remark);
      await _reload();
    });
  }

  Future<MSXConsoleSubmitResult> delete(String id) {
    return submit('delete short link', () async {
      await dataSource.deleteShortLink(id);
      await _reload();
    });
  }

  Future<void> _reload() async {
    final latest = await dataSource.fetchShortLinks();
    if (!isClosed) {
      links.assignAll(latest);
      status.value = MSXConsoleLoadStatus.fromCount(latest.length);
    }
  }
}

/// 我的注册页：编辑档案名称、语言、各语言的个人介绍与福利描述，保存或提交。
///
/// 编辑只修改本地草稿 [profile]，点「提交注册页」时才整体提交。
class MSXConsoleRegisterPageController extends _PromotionController {
  MSXConsoleRegisterPageController({MSXConsolePromotionDataSource? dataSource})
      : super(dataSource ?? MSXConsoleDataSources.promotion());

  final Rx<MSXRegisterProfile> profile = const MSXRegisterProfile().obs;

  /// 预览时预填的默认邀请码（第一个邀请码）
  final RxString inviteCode = ''.obs;

  @override
  Future<void> load() => guardLoad('register page load', () async {
        final results = await Future.wait([
          dataSource.fetchRegisterProfile(),
          dataSource.fetchInviteCodes(),
        ]);
        profile.value = results[0] as MSXRegisterProfile;
        final codes = results[1] as List<MSXInviteCodeItem>;
        inviteCode.value = codes.isEmpty ? '' : codes.first.code;
        // 注册页总有可编辑内容，不展示空状态
        return 1;
      });

  void updateName(String name) {
    profile.value = profile.value.copyWith(name: name.trim());
  }

  /// 勾选或取消语言；至少保留一种语言，返回 false 表示因只剩一种而未取消。
  bool toggleLanguage(MSXRegisterLanguage language) {
    final languages = List.of(profile.value.languages);
    if (languages.contains(language)) {
      if (languages.length == 1) {
        return false;
      }
      languages.remove(language);
    } else {
      languages.add(language);
    }
    profile.value = profile.value.copyWith(languages: languages);
    return true;
  }

  void updateIntro(MSXRegisterLanguage language, String intro) {
    _updateProfile(
        language, (current) => current.copyWith(intro: intro.trim()));
  }

  /// 添加一条福利描述；空内容或已达上限时返回 false。
  bool addWelfare(MSXRegisterLanguage language, String text) {
    final value = text.trim();
    final current = profile.value.profileOf(language);
    if (value.isEmpty ||
        current.welfare.length >= MSXPromotionRules.maxWelfareItems) {
      return false;
    }
    _updateProfile(
      language,
      (p) => p.copyWith(welfare: [...p.welfare, value]),
    );
    return true;
  }

  void removeWelfare(MSXRegisterLanguage language, int index) {
    _updateProfile(language, (p) {
      if (index < 0 || index >= p.welfare.length) {
        return p;
      }
      return p.copyWith(welfare: List.of(p.welfare)..removeAt(index));
    });
  }

  void _updateProfile(
    MSXRegisterLanguage language,
    MSXRegisterLanguageProfile Function(MSXRegisterLanguageProfile) update,
  ) {
    final profiles = Map.of(profile.value.profiles);
    profiles[language] = update(profile.value.profileOf(language));
    profile.value = profile.value.copyWith(profiles: profiles);
  }

  Future<MSXConsoleSubmitResult> save() => submit('save register page',
      () => dataSource.saveRegisterProfile(profile.value));

  Future<MSXConsoleSubmitResult> submitForReview() => submit(
        'submit register page',
        () => dataSource.submitRegisterProfile(profile.value),
      );
}
