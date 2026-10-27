import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_reset_warning_banner.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';

/// 重置安全项
class MSX_ResetItem {
  MSXValidateItemType type;
  String? value;
  bool isSelect = false;

  MSX_ResetItem({
    required this.type,
    this.value,
  });
}

class MSXResetFaItemMainPage extends ConsumerStatefulWidget {
  const MSXResetFaItemMainPage({super.key, this.faCheckId});

  final String? faCheckId;

  @override
  ConsumerState<MSXResetFaItemMainPage> createState() =>
      MSX_ResetFaItemMainPageState();
}

/// 重置安全验证方式
class MSX_ResetFaItemMainPageState extends ConsumerState<MSXResetFaItemMainPage>
    with LifecycleAware, LifecycleMixin {
  final _repository = MSXSecurityCenterRepository();

  /// 重置项
  List<MSX_ResetItem>? _resetItems;

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        _getData();
        break;
      case LifecycleEvent.visible:
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final resetItemCount =
        _resetItems?.filter((e) => e.isSelect == true).length;

    return Scaffold(
      appBar: const MSXJCAppBar(title: ' '),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 内容区：大标题+24小时交易限制警告条、可选安全项勾选列表
            SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 大标题：重置安全验证，与警告条间距 12 与设计稿一致
                  _titleWidget(context),
                  // const SizedBox(height: 12),
                  const MSXResetWarningBanner(),
                  const SizedBox(height: 32),
                  // 小节标题：提示用户勾选不可用的安全项
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      context.l10n().tfa_reset_auth_select,
                      style: context.cvColors().textFirst.s16W600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _resetItemWidget(context),
                ],
              ),
            ),

          const SizedBox(height: 38),
          // 底部操作区：至少勾选一项后才可点击“下一步”进入确认流程
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: MSXCommonButton(
              context.l10n().copytrade_next_step,
              btnStyle: MSXCommonButtonStyle.black,
              borderRadius: 24,
              height: 48,
              onTap: _onReset,
              enable: (resetItemCount ?? 0) > 0,
            ),
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom),
        ],
      ),
    );
  }

  /// 大标题“重置安全验证”
  ///
  /// 设计稿该页不再显示基础说明文案，说明统一由警告条承载
  Widget _titleWidget(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Text(
        context.l10n().tfa_reset_auth,
        style: context.cvColors().textFirst.s28W500,
      ),
    );
  }

  /// 重置项
  Widget _resetItemWidget(BuildContext context) {
    final resetItems = _resetItems;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: resetItems != null
          ? resetItems
              .map((e) => _checkItem(context, item: e, onToggle: () {
                    setState(() {
                      e.isSelect = !e.isSelect;
                    });
                  }))
              .toList()
          : [
              // 数据未加载完成前展示占位骨架，高度与单行勾选项一致
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Container(height: 30).intoShimmer(context),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Container(height: 30).intoShimmer(context),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Container(height: 30).intoShimmer(context),
              ),
            ],
    );
  }

  /// 重置项勾选行：方形勾选框 + “xx不可用，申请重置”文案，无边框卡片样式
  Widget _checkItem(BuildContext context,
      {required MSX_ResetItem item, required VoidCallback onToggle}) {
    // 按验证项类型选择对应文案：Ga 无绑定账号占位，Email/Mobile 带脱敏账号
    String tip;
    switch (item.type) {
      case MSXValidateItemType.ga:
        tip = context.l10n().tfa_reset_select_tip1;
        break;
      case MSXValidateItemType.email:
        tip = context.l10n().tfa_reset_select_tip3.format([item.value ?? '']);
        break;
      case MSXValidateItemType.mobile:
        tip = context.l10n().tfa_reset_select_tip2.format([item.value ?? '']);
        break;
      default:
        tip = '';
        break;
    }
    return InkWell(
      onTap: onToggle,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Row(
          children: [
            SvgPicture.asset(
                context.asset(
                    item.isSelect
                        ? MsximageAsset.assetSvgMsxIconsCommonSquareCheckedIcon
                        : MsximageAsset
                            .assetSvgMsxIconsCommonSquareUncheckedIcon,
                    noDark: true),
                width: 16,
                height: 16,
                colorFilter: ColorFilter.mode(
                    item.isSelect?context.cvColors().textFirst:context.cvColors().textSecond, BlendMode.srcIn)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(tip, style: context.cvColors().textFirst.s14W400),
            ),
          ],
        ),
      ),
    );
  }

  /// 加载可重置项
  void _getData() {
    if (MSXUserInfoManager().isLogin()) {
      _repository.getUserInfo().then((value) {
        if (value != null) {
          List<MSX_ResetItem> list = [];
          if (value.googleAuth == 1) {
            list.add(MSX_ResetItem(type: MSXValidateItemType.ga));
          }
          if (value.emailAuth == 1) {
            list.add(MSX_ResetItem(
                type: MSXValidateItemType.email,
                value: value.email?.faSecuredAccount));
          }
          if (value.mobileAuth == 1) {
            list.add(MSX_ResetItem(
                type: MSXValidateItemType.mobile,
                value: value.mobile?.faSecuredAccount));
          }
          setState(() {
            _resetItems = list;
          });
        }
      });
    } else {
      MSXLoading.show();
      _repository
          .getSecurityLevel(faCheckId: widget.faCheckId ?? '')
          .then((value) {
        MSXLoading.dismiss();
        if (value != null) {
          List<MSX_ResetItem> list = [];
          if (value.isAuthGoogle == 1) {
            list.add(MSX_ResetItem(type: MSXValidateItemType.ga));
          }
          if (value.isAuthEmail == 1) {
            list.add(MSX_ResetItem(
                type: MSXValidateItemType.email, value: value.email));
          }
          if (value.isAuthMobile == 1) {
            list.add(MSX_ResetItem(
                type: MSXValidateItemType.mobile, value: value.mobile));
          }
          setState(() {
            _resetItems = list;
          });
        }
      }).onError((error, stackTrace) {
        MSXLoading.dismiss();
        logger.e(error.toString());
      });
    }
  }

  /// 点击"下一步"：弹出确认底部弹窗，用户确认后再进入验证流程
  void _onReset() {
    final resetTypes =
        _resetItems?.mapNotNull((e) => e.isSelect ? e.type : null).toList();
    final faBizType = _getFaBizType(resetTypes);
    if (faBizType == null) return;

    // 弹窗内容复用原确认页文案：标题 + 风险提示（无复选框）
    showConfirmChoiceBottomSheetDialog(
      context,
      title: context.l10n().reset_confim_title,
      content: context.l10n().reset_confirm_tip,
      showCheckbox: true,
      onConfirm: () {
        // 弹窗关闭后再执行异步请求，避免 context 失效
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _doConfirm(faBizType: faBizType);
        });
      },
    );
  }

  /// 确认重置：调用 getFaCheckItem 进入验证/答题/KYC 环节
  ///
  /// 原逻辑来自 MSXResetFaItemConfirmPage._doConfirm，迁移至此处。
  void _doConfirm({required MSXFaBizType faBizType}) {
    MSXLoading.show();
    _repository
        .getFaCheckItem(
            faBizType: faBizType.value, faCheckId: widget.faCheckId)
        .then((value) {
      MSXLoading.dismiss();
      if (value == null) return;
      if (!mounted) return;
      if (value.faAuthItems().isEmpty) {
        // 无需验证项时直接走结果校验
        final faCheckId = value.faCheckId;
        if (faCheckId != null) {
          _checkFa(
            faBizType: faBizType,
            faCheckId: faCheckId,
            isAnswer: value.isAnswer,
          );
        }
      } else {
        // 有验证项时跳转验证页（faBizType 区分业务）
        MSXSecurityCenterRouters.goFaItemCheckPage(
          context,
          faBizType: faBizType,
          model: value,
          isAnswer: value.isAnswer,
          useLargeTitle: 1,
        );
      }
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(error.toString());
    });
  }

  /// 校验安全项结果，根据 faBizType 跳转答题/KYC/重置页
  ///
  /// 原逻辑来自 MSXResetFaItemConfirmPage._checkFa，迁移至此处。
  void _checkFa({
    required MSXFaBizType faBizType,
    required String faCheckId,
    int? isAnswer,
  }) {
    MSXLoading.show();
    _repository
        .getFaResult(faBizType: faBizType.value, faCheckId: faCheckId)
        .then((value) {
      MSXLoading.dismiss();
      if (value == null) return;
      if (!mounted) return;
      switch (faBizType) {
        case MSXFaBizType.resetGa:
        case MSXFaBizType.notLoginResetGa:
          if (isAnswer == 1) {
            // 需要答题
            MSXSecurityCenterRouters.goResetFaItemAnswerPage(
              context,
              faBizType: faBizType,
              faResultId: value,
              faCheckId: faCheckId,
            );
          } else {
            // 不需答题，进入 KYC
            MSXSecurityCenterRouters.goResetFaItemKycPage(
              context,
              faBizType: faBizType,
              faResultId: value,
              faCheckId: faCheckId,
            );
          }
          break;
        default:
          // 其他重置类型直接进入重置设置页
          MSXSecurityCenterRouters.goResetFaItemSetPage(
            context,
            faBizType: faBizType,
            faResultId: value,
            faCheckId: faCheckId,
            isAnswer: isAnswer,
          );
          break;
      }
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(error.toString());
    });
  }



  /// 获取业务类型
  MSXFaBizType? _getFaBizType(List<MSXValidateItemType>? items) {
    if (items == null) return null;
    if (items.contains(MSXValidateItemType.ga) &&
        items.contains(MSXValidateItemType.mobile) &&
        items.contains(MSXValidateItemType.email)) {
      return MSXUserInfoManager().isLogin()
          ? MSXFaBizType.resetGaMobileEmail
          : MSXFaBizType.notLoginResetGaMobileEmail;
    } else if (items.contains(MSXValidateItemType.email) &&
        items.contains(MSXValidateItemType.mobile)) {
      return MSXUserInfoManager().isLogin()
          ? MSXFaBizType.resetEmailMobile
          : MSXFaBizType.notLoginResetEmailMobile;
    } else if (items.contains(MSXValidateItemType.ga) &&
        items.contains(MSXValidateItemType.mobile)) {
      return MSXUserInfoManager().isLogin()
          ? MSXFaBizType.resetGaMobile
          : MSXFaBizType.notLoginResetGaMobile;
    } else if (items.contains(MSXValidateItemType.ga) &&
        items.contains(MSXValidateItemType.email)) {
      return MSXUserInfoManager().isLogin()
          ? MSXFaBizType.resetGaEmail
          : MSXFaBizType.notLoginResetGaEmail;
    } else if (items.contains(MSXValidateItemType.ga)) {
      return MSXUserInfoManager().isLogin()
          ? MSXFaBizType.resetGa
          : MSXFaBizType.notLoginResetGa;
    } else if (items.contains(MSXValidateItemType.email)) {
      return MSXUserInfoManager().isLogin()
          ? MSXFaBizType.resetEmail
          : MSXFaBizType.notLoginResetEmail;
    } else if (items.contains(MSXValidateItemType.mobile)) {
      return MSXUserInfoManager().isLogin()
          ? MSXFaBizType.resetMobile
          : MSXFaBizType.notLoginResetMobile;
    } else {
      return null;
    }
  }
}
