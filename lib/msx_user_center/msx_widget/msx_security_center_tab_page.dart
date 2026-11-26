import 'dart:async';
import 'dart:io';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_fa_item_check_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_biz/msx_security_center/msx_util/msx_security_center_utils.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_local_auth/msx_local_auth_manger.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:grouped_list/grouped_list.dart';

import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_common/msx_constants/msx_str_constants.dart';
import 'package:msx/msx_local_auth/msx_widget/msx_local_auth.dart';
import 'package:msx/msx_untils/msx_deep_link_util.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_level_widget.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

// const kIOSLocalAuthOpenKey = 'kLocalAuthIsOpen';

// const kAndroidLocalAuthOpenKey = 'hasFinger';

// const kAndroidGesturePasswordValueKey = 'gesturesInfo';

/// 面容/指纹解锁 key
// const kLocalAuthOpenKey = 'kLocalAuthOpenKey';

/// 手势密码 key
// const kGesturePasswordValueKey = 'kGesturePasswordValueKey';

class MSXSecurityCenterTabPage extends StatefulWidget {
  const MSXSecurityCenterTabPage({
    super.key,
    this.request,
    this.onRequest2Fa,
  });

  /// 可注入请求替身，仅用于单元测试隔离网络
  final MSXRequest? request;

  /// 可注入 2FA 跳转回调，仅用于单元测试隔离 2FA 路由
  final Future<String?> Function(
    BuildContext context,
    MSXFaBizType bizType,
    MSXFaAuthItemsModel model,
  )? onRequest2Fa;

  @override
  State<MSXSecurityCenterTabPage> createState() =>
      MSX_SecurityCenterTabPageState();
}

class MSX_SecurityCenterTabPageState extends State<MSXSecurityCenterTabPage>
    with AutomaticKeepAliveClientMixin, LifecycleAware, LifecycleMixin {
  @override
  bool get wantKeepAlive => true;
  final _hostRepository = MSXHostAppRepository();

  final passwordSettingsGroup = [
    MSXSecurityCenterMainItem.antiPhishingCode,
  ];
  final withdrawSettingsGroup = [
    MSXSecurityCenterMainItem.quickWithdraw,
  ];
  final accountManagementGroup = [
    MSXSecurityCenterMainItem.closeAccount,
  ];

  late final _repository = MSXSecurityCenterRepository(request: widget.request);

  MSXUserFaConfigs? _configs;

  /// 当前防钓鱼码
  String? _antiPhishingCode;

  /// 是否开启快捷提币
  bool _isOpenWithdrawFast = false;

  /// 通行密钥是否可用
  bool _isEnablePasskeys = false;

  /// iOS 本地认证类型 0:未知 1:Touch Id 2:Face ID
  int? _iOSLocalAuthType;

  /// 安卓是否有指纹验证
  bool? _androidLocalAuthEnable;

  /// 面容/指纹解锁是否开启
  bool? _isLocalAuthOpened;

  /// 手势解锁是否开启
  bool? _isGesturePasswordOpened;

  /// 是否设置过密码
  bool? _isSetPwd;

  @override
  void initState() {
    super.initState();
    _antiPhishingCode = MSXUserInfoManager().getUserInfo()?.antiFishingCode;
    setMethodCallHandler(context);
  }

  //是否支持指纹识别
  Future getAndroidFinger() async {
    var fingerEnable = await MSXLocalAuth().canCheckBiometrics();
    _androidLocalAuthEnable = fingerEnable;
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        _getDeviceInfo();
        //判断指纹是否可用，先去掉
        // getAndroidFinger();
        break;
      case LifecycleEvent.visible:
        _getData();
        _getLocalAuthInfo();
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
    super.build(context);
    bool isSubAccount = MSXUserInfoManager().isSubAccount();
    List<MSXSecurityCenterMainItem> twoFAGroup;
    // 账号关联去掉
    List<MSXSecurityCenterMainItem> passwordAndLoginManagementGroup = [];
    if (isSubAccount) {
      twoFAGroup = [MSXSecurityCenterMainItem.google];
    } else {
      twoFAGroup = [
        MSXSecurityCenterMainItem.google,
        MSXSecurityCenterMainItem.email,
      ];
      // 通行密钥设置入口：当前暂不启用通行密钥功能，隐藏安全中心内的通行密钥配置项
      if (kEnablePasskeysFeature && _isEnablePasskeys) {
        twoFAGroup.add(MSXSecurityCenterMainItem.passkeys);
      }

      passwordAndLoginManagementGroup
          .add(MSXSecurityCenterMainItem.loginPassword);
    }
    if (Platform.isAndroid) {
      //这是原来的逻辑（要开始指纹识别，打开这里）
      // if (_androidLocalAuthEnable == true) {
      //   passwordAndLoginManagementGroup.add(MSXSecurityCenterMainItem.touchID);
      // }
      // passwordAndLoginManagementGroup.add(MSXSecurityCenterMainItem.gesture);

      //只是图文识别
      passwordAndLoginManagementGroup.add(MSXSecurityCenterMainItem.gesture);
    } else {
      //这是原来的逻辑
      // if (_iOSLocalAuthType == 1) {
      //   passwordAndLoginManagementGroup.add(MSXSecurityCenterMainItem.touchID);
      // } else if (_iOSLocalAuthType == 2) {
      //   passwordAndLoginManagementGroup.add(MSXSecurityCenterMainItem.faceID);
      // }

      if (_iOSLocalAuthType == 2) {
        passwordAndLoginManagementGroup.add(MSXSecurityCenterMainItem.faceID);
      }
    }

    return GroupedListView<MSXSecurityCenterMainItem,
        MSXSecurityCenterMainGroup>(
      elements: isSubAccount
          ? [
              ...twoFAGroup,
              ...passwordAndLoginManagementGroup,
            ]
          : [
              ...twoFAGroup,
              ...passwordSettingsGroup,
              ...passwordAndLoginManagementGroup,
              ...withdrawSettingsGroup,
              ...accountManagementGroup,
            ],
      groupBy: (element) => element.group,
      useStickyGroupSeparators: false,
      stickyHeaderBackgroundColor: Colors.transparent,
      groupSeparatorBuilder: _groupSeparatorBuilder,
      itemBuilder: _itemBuilder,
    );
  }

  /// 加载配置数据
  void _getData() {
    MSXLoading.show();
    _repository.getUserFa().then((value) {
      MSXLoading.dismiss();
      if (value != null) {
        setState(() {
          _configs = MSXUserFaConfigs.fromList(value);
        });
      }
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(error.toString());
    });
    _repository.getFastWithdrawStatus().then((value) {
      if (!mounted) return;
      setState(() {
        _isOpenWithdrawFast = value;
      });
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
    _repository.getUserInfo().then((value) {
      if (!mounted || value == null) return;
      setState(() {
        _antiPhishingCode = value.antiFishingCode;
      });
    }).onError((error, stackTrace) {
      logger.e('Security center getUserInfo failed: ${error.runtimeType}');
    });

    _getCheckPwd();
  }

  /// 检查是否创建过密码
  void _getCheckPwd() {
    final userInfo = MSXUserInfoManager().getUserInfo();
    final userName = userInfo?.userName;
    final countryCode = userInfo?.countryCode;

    _repository
        .getCheckPwd(userName: userName ?? '', countryCode: countryCode)
        .then((value) {
      setState(() {
        _isSetPwd = value;
      });
    });
  }

  /// 获取设备信息
  void _getDeviceInfo() async {
    passkeysEnable().then((value) {
      setState(() {
        _isEnablePasskeys = value;
      });
    });

    /// 验证类型
    _hostRepository.hostAppInfoApi.getLocalAuthType().then((value) {
      if (Platform.isIOS) {
        _iOSLocalAuthType = value;
      } else if (Platform.isAndroid) {
        _androidLocalAuthEnable = value == 1;
      }
      setState(() {});
    });
  }

  /// 开始本地验证
  Future<bool?> authenticate() async {
    try {
      return await MSXLocalAuthManager().authenticate(context);
    } catch (e) {
      XCMToast.warning(context.l10n().verify_failure);
      return false;
    }
  }

  void _getLocalAuthInfo() {
    final key = Platform.isAndroid
        ? MSXMmkvKeyConstants.kAndroidLocalAuthOpenKey
        : MSXMmkvKeyConstants.kIOSLocalAuthOpenKey;
    final originalValue = MSXMMKVUtil.getBool(key, defaultValue: false)!;
    bool isOpen;
    if (!originalValue) {
      isOpen = false;
    } else {
      isOpen = originalValue;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _isLocalAuthOpened = isOpen;
        });
      }
    });
    final value = MSXMMKVUtil.getBool(MSXMmkvKeyConstants.kLocalAuthOpenKey,
        defaultValue: false);
    if (value != isOpen) {
      MSXMMKVUtil.setBool(MSXMmkvKeyConstants.kLocalAuthOpenKey, isOpen);
    }

    if (Platform.isAndroid) {
      final originalValue = MSXMMKVUtil.getString(
          MSXMmkvKeyConstants.kGesturePasswordValueKey,
          defaultValue: "")!;

      setState(() {
        _isGesturePasswordOpened = originalValue.isNotEmpty;
      });
      if (originalValue.isEmpty) {
        MSXMMKVUtil.remove(MSXMmkvKeyConstants.kGesturePasswordValueKey);
      }
    }
  }

  /// 分组头 widget
  Widget _groupSeparatorBuilder(MSXSecurityCenterMainGroup group) {
    Widget topWidget;
    if (group == MSXSecurityCenterMainGroup.twoFA) {
      topWidget = const Padding(
        padding: EdgeInsets.only(left: 16, right: 16, top: 8),
        child: MSXAccountSecurityLevelWidget(),
      );
    } else {
      topWidget = const SizedBox();
    }
    return Container(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Visibility(
              visible: group == MSXSecurityCenterMainGroup.twoFA,
              child: topWidget),
          group != MSXSecurityCenterMainGroup.twoFA ? Visibility(
              visible: true,
              child:
                  MSXCommonDividerLine(color: context.cvColors().borderSubtle)
                      .marginSymmetric(
                          horizontal: MSXUIConstants.px_16,
                          vertical: MSXUIConstants.px_8)):const SizedBox(height: MSXUIConstants.px_20),

          const SizedBox(height: MSXUIConstants.px_10),

          Container(
            padding: const EdgeInsets.only(
                left: MSXUIConstants.px_16,
                right: MSXUIConstants.px_16),
                height: 30,
            child: AutoSizeText(
              group.title(context),
              style: context.cvColors().textSecond.s14W400,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  /// 设置项 widget
  Widget _itemBuilder(BuildContext context, MSXSecurityCenterMainItem item) {
    Widget rightWidget;
    TextStyle style = context.cvColors().textFirst.s15W400;
    switch (item) {
      case MSXSecurityCenterMainItem.email:
        rightWidget = _arrowWidget(context,
            enable: _configs?.email.status == MSXSecurityFaStatus.enabled);
        break;
      case MSXSecurityCenterMainItem.mobile:
        // rightWidget =
        //     _arrowWidget(context, enable: _configs?.mobile.status == MSXSecurityFaStatus.enabled);
        rightWidget = const SizedBox();
        break;
      case MSXSecurityCenterMainItem.google:
        rightWidget = _arrowWidget(context,
            enable: _configs?.ga.status == MSXSecurityFaStatus.enabled);
        break;
      case MSXSecurityCenterMainItem.passkeys:
        rightWidget = _arrowWidget(context,
            enable: _configs?.passkey.status == MSXSecurityFaStatus.enabled);
        break;
      case MSXSecurityCenterMainItem.linkedAccount:
        rightWidget = _arrowWidget(context);
        break;
      case MSXSecurityCenterMainItem.loginPassword:
        rightWidget = _arrowWidget(context, enable: _isSetPwd);
        break;
      case MSXSecurityCenterMainItem.antiPhishingCode:
        final hasAntiPhishing = (_antiPhishingCode ?? '').trim().isNotEmpty;
        rightWidget = _arrowWidget(
          context,
          statusText: hasAntiPhishing
              ? context.l10n().anti_phishing_status_view
              : context.l10n().anti_phishing_status_unset,
        );
        break;
      case MSXSecurityCenterMainItem.faceID:
      case MSXSecurityCenterMainItem.touchID:
        rightWidget = Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              MSXJCSwitch(
                onToggle: (isOpen) {
                  authenticate().then((value) {
                    if (value == true) {
                      //防止二次弹出生物识别
                      MSXLocalAuthManager().hasShow = true;
                      // FIXME: 原生存储与flutter存储需要统一
                      // _dataStore
                      //     .setBool(kLocalAuthOpenKey, isOpen)
                      //     .then((value) {
                      //   _getLocalAuthInfo();
                      // });

                      MSXMMKVUtil.setBool(
                          MSXMmkvKeyConstants.kLocalAuthOpenKey, isOpen);
                      _getLocalAuthInfo();

                      final key = Platform.isAndroid
                          ? MSXMmkvKeyConstants.kAndroidLocalAuthOpenKey
                          : MSXMmkvKeyConstants.kIOSLocalAuthOpenKey;
                      MSXMMKVUtil.setBool(key, isOpen);
                    } else {
                      XCMToast.warning(context.l10n().verify_failure);
                    }
                  });
                },
                value: _isLocalAuthOpened ?? false,
              ),
            ],
          ),
        );
        break;
      case MSXSecurityCenterMainItem.gesture:
        rightWidget = Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              MSXJCSwitch(
                onToggle: (isOpen) {
                  MSXSecurityCenterRouters.goGesturePasswordPage(context,
                      type: isOpen
                          ? MSXGesturePasswordType.open
                          : MSXGesturePasswordType.close);
                },
                value: _isGesturePasswordOpened ?? false,
              ),
            ],
          ),
        );
        break;
      case MSXSecurityCenterMainItem.quickWithdraw:
        rightWidget = Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              MSXJCSwitch(
                onToggle: (isOpen) {
                  if (isOpen) {
                    showBasicDialog(
                      context: context,
                      title: context.l10n().wallet_quick_withdrawals,
                      content: context.l10n().open_quick_withdrawals_tip,
                      negativeText: context.l10n().cancel,
                      positiveText: context.l10n().confirm,
                      positiveOnPressed: () {
                        context.popHybrid();
                        getFaCheckItem(
                                faBizType: MSXFaBizType.innerFastWithdraw.value,
                                faCheckId: null,
                                userName: null)
                            .then((value) {
                          MSXSecurityAuthenticationRouters()
                              .flutterPushToAuth(context,
                                  faBizType: MSXFaBizType.innerFastWithdraw,
                                  model: value,
                                  puzzleValidateString: "")
                              .then((faResultId) {
                            if (faResultId != null &&
                                faResultId.isNotNullOrBlank) {
                              _changeQuickWithdrawStatus(
                                  status: '1', faResultId: faResultId);
                            }
                          });
                        });
                      },
                    );
                  } else {
                    showBasicDialog(
                      context: context,
                      title: context.l10n().jc_reminder,
                      content:
                          context.l10n().wallet_quick_withdrawals_close_remind,
                      negativeText: context.l10n().cancel,
                      positiveText: context.l10n().confirm,
                      positiveOnPressed: () {
                        context.popHybrid();
                        _changeQuickWithdrawStatus(status: '0');
                      },
                    );
                  }
                },
                value: _isOpenWithdrawFast,
              ),
            ],
          ),
        );
        break;
      case MSXSecurityCenterMainItem.closeAccount:
        style = context.cvColors().textError.s15W400;
        rightWidget = _arrowWidget(context);
        break;
    }

    return InkWell(
      onTap: () {
        _onTapItem(item);
      },
      child: Container(
        height: MSXUIConstants.px_53,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        child: Row(
          children: [
            Text(
              item.title(context),
              style: style,
            ),
            const Spacer(),
            rightWidget,
          ],
        ),
      ),
    );
  }

  /// 改变快捷提币状态
  void _changeQuickWithdrawStatus(
      {required String status, String faResultId = ''}) {
    MSXLoading.show();
    _repository
        .fastWithdrawChangeStatus(
            faResultId: faResultId, fastWithdrawStatus: status)
        .then((value) {
      MSXLoading.dismiss();
      XCMToast.success(context.l10n().jc_operation_successful);
      _getData();
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(error.toString());
    });
  }

  /// 箭头widget
  Widget _arrowWidget(BuildContext context, {bool? enable, String? statusText}) {
    final displayText = statusText ??
        (enable != null
            ? (enable
                ? context.l10n().recharge_change
                : context.l10n().safewallet_status_unbind)
            : null);
    return Expanded(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          displayText != null
              ? Text(
                  displayText,
                  style: context.cvColors().textSecond.s14W400,
                )
              : const SizedBox(),
          const SizedBox(width: MSXUIConstants.px_4),
          SvgPicture.asset(
            context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight,
                noDark: true),
            width: 18,
            height: 18,
            colorFilter: ColorFilter.mode(
                context.cvColors().textThird, BlendMode.srcATop),
          ),
        ],
      ),
    );
  }

  /// 点击设置项
  void _onTapItem(MSXSecurityCenterMainItem item) {
    switch (item) {
      case MSXSecurityCenterMainItem.google:
        MSXSecurityCenterRouters.goFaItemManagementPage(context,
            faType: MSXSecurityFaType.ga, configs: _configs);
        break;
      case MSXSecurityCenterMainItem.email:
        MSXSecurityCenterRouters.goFaItemManagementPage(context,
            faType: MSXSecurityFaType.email, configs: _configs);
        break;
      // case MSXSecurityCenterMainItem.mobile:
      //   MSXSecurityCenterRouters.goFaItemManagementPage(context,
      //       faType: MSXSecurityFaType.mobile, configs: _configs);
      //   break;
      case MSXSecurityCenterMainItem.passkeys:
        final configs = _configs;
        if (configs != null) {
          MSXSecurityCenterRouters.goPasskeysManagerPage(context,
              status: configs.passkey.status);
        }
        break;
      case MSXSecurityCenterMainItem.linkedAccount:
        context.push(MSXSecurityCenterRouters.linkAccount);
        break;
      case MSXSecurityCenterMainItem.loginPassword:
        if (_isSetPwd == null) {
          return;
        }

        /// 创建过密码
        if (_isSetPwd!) {
          showConfirmChoiceBottomSheetDialog(
            context,
            title: context.l10n().jc_reminder,
            content: context.l10n().tfa_google_update_tips,
            cancelText: context.l10n().cancel,
            confirmText: context.l10n().jc_sure,
            showCheckbox: true,
            onConfirm: () {
              MSXSecurityFaItemCheckHelper.getCheckItem(context,
                  faBizType: MSXFaBizType.changePassword);
            },
          );
        } else {
          MSXSecurityCenterRouters.pushToCreatePasswordPage(context);
        }
        break;
      case MSXSecurityCenterMainItem.antiPhishingCode:
        _onTapAntiPhishingCode();
        break;
      case MSXSecurityCenterMainItem.faceID:
      case MSXSecurityCenterMainItem.touchID:
      case MSXSecurityCenterMainItem.gesture:
        break;
      case MSXSecurityCenterMainItem.quickWithdraw:
        context.push(MSXSecurityCenterRouters.fastWithdrawSettings);
        break;
      case MSXSecurityCenterMainItem.closeAccount:
        context.push(MSXSecurityCenterRouters.closeAccount);
        break;
    }
  }

  /// 点击防钓鱼码入口：已设置跳管理页，未设置先完成 2FA 再跳设置页
  void _onTapAntiPhishingCode() {
    final currentCode = (_antiPhishingCode ?? '').trim();
    if (currentCode.isNotEmpty) {
      MSXSecurityCenterRouters.goAntiPhishingManagePage(
        context,
        initialCode: currentCode,
      );
      return;
    }

    MSXLoading.show();
    _repository
        .getFaCheckItem(faBizType: MSXFaBizType.setAntiPhishingCode.value)
        .then((value) {
      MSXLoading.dismiss();
      if (!mounted || value == null) return;
      final requester = widget.onRequest2Fa ?? _defaultRequest2Fa;
      requester(context, MSXFaBizType.setAntiPhishingCode, value)
          .then((faResultId) {
        if (!mounted || faResultId == null || !faResultId.isNotNullOrBlank) {
          return;
        }
        MSXSecurityCenterRouters.goAntiPhishingEditPage(
          context,
          isUpdate: false,
          faCheckId: value.faCheckId ?? '',
          faResultId: faResultId,
        );
      });
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e('anti-phishing getFaCheckItem failed: ${error.runtimeType}');
    });
  }

  Future<String?> _defaultRequest2Fa(
    BuildContext context,
    MSXFaBizType bizType,
    MSXFaAuthItemsModel model,
  ) {
    return MSXSecurityAuthenticationRouters().flutterPushToAuth(
      context,
      faBizType: bizType,
      model: model,
      puzzleValidateString: '',
    );
  }
}
