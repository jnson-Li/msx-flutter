import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_fa_item_check_page.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_google_authenticator/msx_google_authenticator_download_page.dart';

class MSXSecurityFaItemManagementPage extends ConsumerStatefulWidget {
  const MSXSecurityFaItemManagementPage(
      {super.key, required this.faType, this.configs});

  final MSXSecurityFaType faType;
  final MSXUserFaConfigs? configs;

  @override
  ConsumerState<MSXSecurityFaItemManagementPage> createState() =>
      MSX_SecurityFAItemManagementPageState();
}

class MSX_SecurityFAItemManagementPageState
    extends ConsumerState<MSXSecurityFaItemManagementPage>
    with LifecycleAware, LifecycleMixin {
  final _repository = MSXSecurityCenterRepository();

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
        _getData();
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
    final gaUnbind = widget.faType == MSXSecurityFaType.ga &&
        (_configs?.getConfig(widget.faType).status ==
                MSXSecurityFaStatus.notConnected ||
            _configs?.getConfig(widget.faType).status ==
                MSXSecurityFaStatus.unknown);

    if (gaUnbind) {
      return MSXGoogleAuthenticatorDownloadPage();
    }
    return Scaffold(
      appBar: MSXJCAppBar(title: widget.faType.title(context)),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _headWidget(context),
            MSXCommonDividerLine(color: context.cvColors().borderSubtle),
            SizedBox(height: 12),
            _itemsWidget(context),
          ],
        ),
      ),
    );
  }

  Widget _headWidget(BuildContext context) {
    final config = _configs?.getConfig(widget.faType);

    List<Widget> messageWidgets;
    switch (config?.status) {
      case MSXSecurityFaStatus.notConnected:
      case MSXSecurityFaStatus.unknown:
        messageWidgets = [
          Text(
            widget.faType.notBoundText(context),
            style: context.cvColors().textSecond.s14W400,
          ),
        ];
        break;
      // case MSXSecurityFaStatus.notEnabled:
      case MSXSecurityFaStatus.enabled:
        messageWidgets = [
          Text(
            widget.faType.boundText(context),
            style: context.cvColors().textSecond.s14W400,
          ),
        ];
        if (widget.faType == MSXSecurityFaType.email ||
            widget.faType == MSXSecurityFaType.mobile) {
          final account = widget.faType == MSXSecurityFaType.email
              ? _userInfo?.email
              : _userInfo?.mobile;
          messageWidgets.add(const SizedBox(height: 8));
          messageWidgets.add(Text(
            account?.faSecuredAccount ?? '',
            style: context.cvColors().textFirst.s14W600,
          ));
        }
        messageWidgets.add(const SizedBox(height: 8));
        messageWidgets.add(Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: context.cvColors().bgSecond,
                  borderRadius: BorderRadius.circular(999)),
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
        ));
        break;
      case null:
        messageWidgets = [];
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 32),
      alignment: Alignment.center,
      child: Column(
        children: [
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

  Widget _itemsWidget(BuildContext context) {
    final userConfigs = _configs;
    if (userConfigs == null) {
      return const SizedBox();
    }
    final config = userConfigs.getConfig(widget.faType);

    List<Widget> messageWidgets = [];

    switch (config.status) {
      case MSXSecurityFaStatus.notConnected:
      case MSXSecurityFaStatus.unknown:
        if (widget.faType != MSXSecurityFaType.ga)
          messageWidgets = [
            _tapCellItem(context,
                title: widget.faType.bindText(context), onTap: _onBind),
          ];
        break;
      // case MSXSecurityFaStatus.notEnabled:
      case MSXSecurityFaStatus.enabled:
        // if (userConfigs.level == MSXSecurityFaLevel.low) {
        //   messageWidgets = [
        //     _statusCellItem(context, userConfigs: userConfigs),
        //   ];
        // } else {
        bool showUnBind = false;
        if (widget.faType == MSXSecurityFaType.ga
            // || widget.faType == MSXSecurityFaType.mobile
            ) {
          showUnBind = true;
        }
        if (widget.faType == MSXSecurityFaType.ga &&
            MSXUserInfoManager().isSubAccount()) {
          showUnBind = false;
        }
        if (userConfigs.level == MSXSecurityFaLevel.low &&
            widget.faType == MSXSecurityFaType.mobile) {
          showUnBind = false;
        }
        messageWidgets = [
          if (widget.faType != MSXSecurityFaType.ga)
            _tapCellItem(context,
                title: widget.faType.changeText(context), onTap: _onChange),
          if (showUnBind)
            _tapCellItem(context,
                title: widget.faType.unbindText(context),
                titleColor: widget.faType == MSXSecurityFaType.ga ? context.cvColors().textError : null,
                onTap: _onUnbind)
        ];
        // }
        break;
    }

    return Column(
      children: messageWidgets,
    );
  }

  /// 加载配置数据
  void _getData() {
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

  /// 启用
  void _enableUserFa(String faResultId) {
    _repository
        .enableUserFa(faResultId: faResultId, type: widget.faType.value)
        .then((value) {
      _getData();
      XCMToast.success(context.l10n().set_success);
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  /// 解除绑定
  void _unBindUserFa(String faResultId) {
    if (widget.faType == MSXSecurityFaType.ga) {
      _repository.unBindGoogleAuth(faResultId: faResultId).then((value) {
        _getData();
        XCMToast.success(context.l10n().unbind_success);
      }).onError((error, stackTrace) {
        logger.e(error.toString());
      });
    }
    if (widget.faType == MSXSecurityFaType.mobile) {
      _repository.unBindMobile(faResultId: faResultId).then((value) {
        _getData();
        XCMToast.success(context.l10n().unbind_success);
      }).onError((error, stackTrace) {
        logger.e(error.toString());
      });
    }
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
      case MSXSecurityFaType.mobile:
        MSXSecurityFaItemCheckHelper.getCheckItem(context,
            faBizType: MSXFaBizType.bindMobile);
        break;
      case MSXSecurityFaType.passkey:
        break;
    }
  }

  /// 解除绑定
  void _onUnbind() {
    final userConfigs = _configs;
    if (userConfigs == null) return;
    if (userConfigs.ga.status != MSXSecurityFaStatus.enabled) {
      _bindPrompt(type: MSXSecurityFaType.ga);
    } else if (userConfigs.email.status != MSXSecurityFaStatus.enabled) {
      _bindPrompt(type: MSXSecurityFaType.email);
    } else if (userConfigs.mobile.status != MSXSecurityFaStatus.enabled) {
      _bindPrompt(type: MSXSecurityFaType.mobile);
    } else {
      doUnbindRequest();
    }
  }

  void doUnbindRequest() {
    showBasicDialog(
      context: context,
      title: context.l10n().jc_reminder,
      content: context.l10n().tfa_google_update_tips,
      negativeText: context.l10n().cancel,
      positiveText: context.l10n().jc_sure,
      positiveOnPressed: () {
        context.popHybrid();
        getFaCheckItem(
                faBizType: widget.faType == MSXSecurityFaType.ga
                    ? MSXFaBizType.unbindGa.value
                    : MSXFaBizType.unBindMobile.value,
                faCheckId: null,
                userName: null)
            .then((value) {
          MSXSecurityAuthenticationRouters()
              .flutterPushToAuth(context,
                  faBizType: widget.faType == MSXSecurityFaType.ga
                      ? MSXFaBizType.unbindGa
                      : MSXFaBizType.unBindMobile,
                  model: value,
                  puzzleValidateString: "")
              .then((faResultId) {
            if (faResultId != null && faResultId.isNotNullOrBlank) {
              _unBindUserFa(faResultId);
            }
          });
        });
      },
    );
  }

  /// 更改
  void _onChange() {
    showBasicDialog(
      context: context,
      title: context.l10n().jc_reminder,
      content: context.l10n().tfa_google_update_tips,
      negativeText: context.l10n().cancel,
      positiveText: context.l10n().jc_sure,
      positiveOnPressed: () {
        context.popHybrid();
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
          case MSXSecurityFaType.mobile:
            MSXSecurityFaItemCheckHelper.getCheckItem(context,
                faBizType: MSXFaBizType.changeMobile);
            break;
          case MSXSecurityFaType.passkey:
            break;
        }
      },
    );
  }

  /// 提示
  void _bindPrompt({required MSXSecurityFaType type}) {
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

  // 点击 cell
  Widget _tapCellItem(BuildContext context,
      {required String title, Color? titleColor, VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      child: _cellItem(
        context,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: titleColor?.s14W500 ?? context.cvColors().textFirst.s14W500,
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

  // cell box
  Widget _cellItem(BuildContext context, {Widget? child}) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: MSXUIConstants.px_20),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: MSXUIConstants.px_15),
        // decoration: BoxDecoration(
        //   border: Border(
        //     bottom: BorderSide(
        //       color: context.cvColors().bgStrokePrimaryLine,
        //       width: 1,
        //     ),
        //   ),
        // ),
        child: child,
      ),
    );
  }
}
