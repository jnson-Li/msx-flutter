import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_fa_item_check_page.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_google_authenticator/msx_google_authenticator_bound_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_google_authenticator/msx_google_authenticator_download_page.dart';

/// 安全验证项管理页
class MSXSecurityFaItemManagementPage extends ConsumerStatefulWidget {
  const MSXSecurityFaItemManagementPage(
      {super.key, required this.faType, this.configs, this.request});

  /// 验证项类型
  final MSXSecurityFaType faType;

  /// 用户验证配置
  final MSXUserFaConfigs? configs;

  /// 可注入的请求替身，仅用于单元测试模拟 getFaCheckItem 等接口，生产为空
  final MSXRequest? request;

  @override
  ConsumerState<MSXSecurityFaItemManagementPage> createState() =>
      MSX_SecurityFAItemManagementPageState();
}

class MSX_SecurityFAItemManagementPageState
    extends ConsumerState<MSXSecurityFaItemManagementPage>
    with LifecycleAware, LifecycleMixin {
  // 请求实例延迟初始化，以便单元测试可通过构造参数注入请求替身
  late final _repository = MSXSecurityCenterRepository(request: widget.request);

  MSXUserFaConfigs? _configs;
  MSXUserInfoModel? _userInfo;

  @override
  void initState() {
    super.initState();
    _configs = widget.configs;
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        _loadData();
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
    // 谷歌验证器使用独立页面
    final googleAuthPage = _buildGoogleAuthenticatorPage();
    if (googleAuthPage != null) return googleAuthPage;

    // 邮箱已绑定使用独立页面
    final emailBoundPage = _buildEmailBoundPage();
    if (emailBoundPage != null) return emailBoundPage;

    // 通用管理页面
    return _buildDefaultManagementPage();
  }

  // ==================== 页面构建 ====================

  /// 谷歌验证器页面（未绑定/已绑定）
  Widget? _buildGoogleAuthenticatorPage() {
    if (widget.faType != MSXSecurityFaType.ga) return null;

    final status = _configs?.getConfig(widget.faType).status;
    switch (status) {
      case MSXSecurityFaStatus.notConnected:
      case MSXSecurityFaStatus.unknown:
        return const MSXGoogleAuthenticatorDownloadPage();
      case MSXSecurityFaStatus.enabled:
        return MSXGoogleAuthenticatorBoundPage(
          onUnbind: _onUnbind,
          onChange: _onChange,
        );
      case null:
        return null;
    }
  }

  /// 邮箱已绑定独立页面
  Widget? _buildEmailBoundPage() {
    if (widget.faType != MSXSecurityFaType.email ||
        _configs?.email.status != MSXSecurityFaStatus.enabled) {
      return null;
    }
    return Scaffold(
      appBar: const MSXJCAppBar(title: ' '),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: _buildEmailBoundContent()),
            _buildEmailChangeButton(),
          ],
        ),
      ),
    );
  }

  /// 通用管理页面
  Widget _buildDefaultManagementPage() {
    return Scaffold(
      appBar: MSXJCAppBar(title: widget.faType.title(context)),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildHeadWidget(),
            MSXCommonDividerLine(color: context.cvColors().borderSubtle),
            const SizedBox(height: 12),
            _buildItemsWidget(),
          ],
        ),
      ),
    );
  }

  // ==================== 邮箱已绑定页面子组件 ====================

  /// 邮箱已绑定内容
  Widget _buildEmailBoundContent() {
    final email = _maskEmail(_userInfo?.email ?? '');
    return Column(
      children: [
        const SizedBox(height: 108),
        Image.asset(context.asset(MsximageAsset.assetPngMsxSecurityEmailBound),
                              width:132, height: 132),
        const SizedBox(height: 28),
        RichText(
          text: TextSpan(
            style: context.cvColors().textFirst.s16W400,
            children: [
              TextSpan(
                text: context.l10n().had_bind_email,
                style: context.cvColors().textThird.s16W400,
              ),
              if (email.isNotEmpty) TextSpan(text: ' $email'),
            ],
          ),
        ),
      ],
    );
  }

  /// 邮箱更改按钮
  Widget _buildEmailChangeButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: MSXCommonButton(
        context.l10n().USER_BEHAVIOR_047,
        height: 48,
        borderRadius: 24,
        btnStyle: MSXCommonButtonStyle.black,
        onTap: _onChange,
      ),
    );
  }

  // ==================== 通用管理页面子组件 ====================

  /// 头部状态展示
  Widget _buildHeadWidget() {
    final config = _configs?.getConfig(widget.faType);
    final messageWidgets = _buildHeadStatusWidgets(config);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 32),
      alignment: Alignment.center,
      child: Column(
        children: [
          // 验证项图标
          widget.faType == MSXSecurityFaType.ga
              ? SvgPicture.asset(context.assetNoDark(widget.faType.assetPath))
              : SvgPicture.asset(
                  context.asset(widget.faType.assetPath),
                  width: 56,
                  height: 56,
                ),
          const SizedBox(height: 16),
          ...messageWidgets,
        ],
      ),
    );
  }

  /// 头部状态文案列表
  List<Widget> _buildHeadStatusWidgets(MSXFaUserConfig? config) {
    switch (config?.status) {
      case MSXSecurityFaStatus.notConnected:
      case MSXSecurityFaStatus.unknown:
        return [
          Text(
            widget.faType.notBoundText(context),
            style: context.cvColors().textSecond.s14W400,
          ),
        ];
      case MSXSecurityFaStatus.enabled:
        return _buildBoundStatusWidgets(config);
      case null:
        return [];
    }
  }

  /// 已绑定状态文案列表
  List<Widget> _buildBoundStatusWidgets(MSXFaUserConfig? config) {
    final widgets = <Widget>[
      Text(
        widget.faType.boundText(context),
        style: context.cvColors().textSecond.s14W400,
      ),
    ];

    // 邮箱显示完整地址
    if (widget.faType == MSXSecurityFaType.email) {
      widgets.addAll([
        const SizedBox(height: 8),
        Text(
          _userInfo?.email ?? '',
          style: context.cvColors().textFirst.s14W600,
        ),
      ]);
    }

    // 启用状态标签
    widgets.addAll([
      const SizedBox(height: 8),
      _buildStatusTag(config),
    ]);

    return widgets;
  }

  /// 启用状态标签
  Widget _buildStatusTag(MSXFaUserConfig? config) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: context.cvColors().bgSecond,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            config?.enable == 1
                ? context.l10n().permission_allowed
                : context.l10n().permission_rejected,
            style: config?.enable == 1
                ? context.cvColors().green.s10W400
                : context.cvColors().textThird.s10W400,
          ),
        ),
      ],
    );
  }

  /// 操作项列表
  Widget _buildItemsWidget() {
    final userConfigs = _configs;
    if (userConfigs == null) return const SizedBox();

    final config = userConfigs.getConfig(widget.faType);
    final items = _buildActionItems(userConfigs, config);

    return Column(children: items);
  }

  /// 构建操作项列表
  List<Widget> _buildActionItems(
      MSXUserFaConfigs userConfigs, MSXFaUserConfig config) {
    switch (config.status) {
      case MSXSecurityFaStatus.notConnected:
      case MSXSecurityFaStatus.unknown:
        return _buildUnboundItems();
      case MSXSecurityFaStatus.enabled:
        return _buildBoundItems(userConfigs);
      default:
        return [];
    }
  }

  /// 未绑定状态操作项
  List<Widget> _buildUnboundItems() {
    // 谷歌验证器未绑定时不显示操作项（使用独立页面）
    if (widget.faType == MSXSecurityFaType.ga) return [];

    return [
      _buildActionCell(
        title: widget.faType.bindText(context),
        onTap: _onBind,
      ),
    ];
  }

  /// 已绑定状态操作项
  List<Widget> _buildBoundItems(MSXUserFaConfigs userConfigs) {
    final items = <Widget>[];

    // 谷歌验证器不显示更改按钮（使用独立页面）
    if (widget.faType != MSXSecurityFaType.ga) {
      items.add(_buildActionCell(
        title: widget.faType.changeText(context),
        onTap: _onChange,
      ));
    }

    // 是否显示解绑按钮
    final showUnbind = _shouldShowUnbind(userConfigs);
    if (showUnbind) {
      items.add(_buildActionCell(
        title: widget.faType.unbindText(context),
        titleColor: widget.faType == MSXSecurityFaType.ga
            ? context.cvColors().textError
            : null,
        onTap: _onUnbind,
      ));
    }

    return items;
  }

  /// 是否显示解绑按钮
  bool _shouldShowUnbind(MSXUserFaConfigs userConfigs) {
    // 谷歌验证器子账户不显示解绑
    if (widget.faType == MSXSecurityFaType.ga &&
        MSXUserInfoManager().isSubAccount()) {
      return false;
    }
    // 谷歌验证器已绑定时显示解绑
    return widget.faType == MSXSecurityFaType.ga;
  }

  /// 操作项 cell
  Widget _buildActionCell({
    required String title,
    Color? titleColor,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_20),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: MSXUIConstants.px_15),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: titleColor?.s14W500 ??
                      context.cvColors().textFirst.s14W500,
                ),
              ),
              SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight,
                    noDark: true),
                width: 16,
                height: 16,
                colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst, BlendMode.srcATop),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== 数据操作 ====================

  /// 加载数据
  void _loadData() {
    _repository.getUserFa().then((value) {
      if (value != null) {
        setState(() {
          _configs = MSXUserFaConfigs.fromList(value);
        });
      }
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
    _repository.getUserInfo().then((value) {
      setState(() {
        _userInfo = value;
      });
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  /// 绑定
  void _onBind() {
    MSXLoading.show();
    switch (widget.faType) {
      case MSXSecurityFaType.ga:
        MSXSecurityFaItemCheckHelper.getCheckItem(context,
            faBizType: MSXUserInfoManager().isSubAccount()
                ? MSXFaBizType.bindSubAccountGa
                : MSXFaBizType.bindGa);
        break;
      case MSXSecurityFaType.email:
        MSXSecurityFaItemCheckHelper.getCheckItem(context,
            faBizType: MSXFaBizType.bindEmail);
        break;
      case MSXSecurityFaType.passkey:
        break;
    }
  }

  /// 更改
  void _onChange() {
    showConfirmChoiceBottomSheetDialog(
      context,
      title: context.l10n().jc_reminder,
      content: context.l10n().tfa_google_update_tips,
      cancelText: context.l10n().cancel,
      confirmText: context.l10n().jc_sure,
      showCheckbox: true,
      onConfirm: () {
        _startChangeFlow();
      },
    );
  }

  /// 开始更改流程
  void _startChangeFlow() {
    switch (widget.faType) {
      case MSXSecurityFaType.ga:
        MSXSecurityFaItemCheckHelper.getCheckItem(context,
            faBizType: MSXUserInfoManager().isSubAccount()
                ? MSXFaBizType.changeSubAccountGa
                : MSXFaBizType.resetGa);
        break;
      case MSXSecurityFaType.email:
        MSXSecurityFaItemCheckHelper.getCheckItem(context,
            faBizType: MSXFaBizType.changeEmail);
        break;
      case MSXSecurityFaType.passkey:
        break;
    }
  }

  /// 解绑
  void _onUnbind() {
    final userConfigs = _configs;
    if (userConfigs == null) return;

    // 检查前置条件：谷歌和邮箱必须都已绑定
    if (userConfigs.ga.status != MSXSecurityFaStatus.enabled) {
      _showBindPrompt(type: MSXSecurityFaType.ga);
    } else if (userConfigs.email.status != MSXSecurityFaStatus.enabled) {
      _showBindPrompt(type: MSXSecurityFaType.email);
    } else {
      _showUnbindConfirmDialog();
    }
  }

  /// 显示解绑确认弹窗
  void _showUnbindConfirmDialog() {
    showConfirmChoiceBottomSheetDialog(
      context,
      title: context.l10n().jc_reminder,
      content: context.l10n().tfa_google_update_tips,
      cancelText: context.l10n().cancel,
      confirmText: context.l10n().jc_sure,
      showCheckbox: true,
      onConfirm: () {
        //context.popHybrid();
        // 弹窗组件确认按钮内部（msx_confirm_choice_bottom_sheet）会自行
        // Navigator.pop 关闭弹窗；这里不能再额外 popHybrid，否则会连续 pop
        // 两次把当前 FA 管理页一并 pop 掉，导致 2FA 验证页无法进入
        _startUnbindFlow();
      },
    );
  }

  /// 开始解绑流程
  void _startUnbindFlow() {
    final faBizType = widget.faType == MSXSecurityFaType.ga
        ? MSXFaBizType.unbindGa
        : MSXFaBizType.unBindMobile;

    // 走 repository（可注入测试替身）获取该业务可用的 2FA 验证项
    _repository
        .getFaCheckItem(
      faBizType: faBizType.value,
      faCheckId: null,
      userName: null,
    )
        .then((value) {
      // 请求成功后基于当前（仍然挂载的）页面 context 进入 2FA 验证页
      if (!mounted) return;
      MSXSecurityAuthenticationRouters()
          .flutterPushToAuth(context,
              faBizType: faBizType, model: value, puzzleValidateString: "")
          .then((faResultId) {
        if (faResultId != null && faResultId.isNotNullOrBlank) {
          _doUnbind(faResultId);
        }
      });
    }).onError((error, stackTrace) {
      // getFaCheckItem 失败时记录上下文日志，避免未捕获异常导致流程中断且无痕
      logger.e('unbind getFaCheckItem failed: ${error.toString()}');
    });
  }

  /// 执行解绑请求
  void _doUnbind(String faResultId) {
    if (widget.faType == MSXSecurityFaType.ga) {
      _repository.unBindGoogleAuth(faResultId: faResultId).then((value) {
        _loadData();
        XCMToast.success(context.l10n().unbind_success);
      }).onError((error, stackTrace) {
        logger.e(error.toString());
      });
    }
  }

  /// 提示用户先绑定
  void _showBindPrompt({required MSXSecurityFaType type}) {
    showBasicDialog(
      context: context,
      title: context.l10n().jc_reminder,
      content: type.enableTips(context),
      negativeText: context.l10n().cancel,
      positiveText: context.l10n().to_enable,
      positiveOnPressed: () {
        context.popHybrid();
        MSXSecurityCenterRouters.goFaItemManagementPage(context,
            isReplace: true, faType: type, configs: _configs);
      },
    );
  }

  /// 邮箱脱敏：仅保留前3位和域名
  String _maskEmail(String email) {
    if (email.isEmpty || !email.contains('@')) return email;
    final parts = email.split('@');
    final localPart = parts.first;
    final domain = parts.skip(1).join('@');
    if (localPart.length <= 3) return '****@$domain';
    return '${localPart.substring(0, 3)}****@$domain';
  }
}
