import 'dart:async';

import 'package:flutter/services.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/msx_request/msx_error_feedback.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_untils/msx_push_device_service.dart';
import 'package:msx/msx_user_center/msx_utils/msx_user_center_util.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_user_center/msx_data/msx_user_center_prefs.dart';
import 'package:msx/msx_user_center/msx_repository/msx_user_center_repository.dart';

class MSXPersonalDataTabPage extends StatefulWidget {
  const MSXPersonalDataTabPage(
      {super.key, this.showLoginOutBtn = true, this.userInfoModel});

  final bool showLoginOutBtn;

  final MSXUserInfoModel? userInfoModel;

  @override
  State<MSXPersonalDataTabPage> createState() => MSX_PersonalDataTabPageState();
}

class MSX_PersonalDataTabPageState extends State<MSXPersonalDataTabPage>
    with AutomaticKeepAliveClientMixin {

  final _userCenterRepository = MSXUserCenterRepository();

  bool _userNameVisible = false;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return SafeArea(child: _getBody());
  }

  Widget _getBody() {
    return SingleChildScrollView(
      child: Column(
        children: [
          _identityTipWidget(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: MSXCommonDividerLine(color: context.cvColors().borderSubtle),
          ),
          // 个人信息列表
          _buildPersonalInfoList(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: MSXCommonDividerLine(color: context.cvColors().borderSubtle),
          ),
          // 退出登录按钮
          if (widget.showLoginOutBtn) ...[
            _itemLayout(
                title: context.l10n().logout,
                rightIcon: MsximageAsset.assetSvgMsxUserArrowRight,
                titleColor: context.cvColors().textError,
                itemClickCallBack: () {
                  _showLogoutDialog();
                }),
          ],
        ],
      ),
    );
  }

  Widget _buildPersonalInfoList() {
    String userName = MSXUserCenterUtil.getHideVisibleName(
        widget.userInfoModel?.userName,
        countryCode: widget.userInfoModel?.countryCode,
        visible: _userNameVisible);
    return Column(
      children: [
        // 身份认证布局
        if (!(widget.userInfoModel?.isSubAccount() ?? true) || true)
          _itemLayout(
            title: context.l10n().identity,
            titleValue: widget.userInfoModel?.isNotAuth() == true
                ? context.l10n().user_center_no_verify
                : context.l10n().center_certified,
            titleValueColor: widget.userInfoModel?.isNotAuth() == true
                ? context.cvColors().textSecond
                : context.cvColors().textSuccess,
            rightIcon: MsximageAsset.assetSvgMsxUserArrowRight,
            itemClickCallBack: _goToVerification,
          ),
        // UID布局（可复制）
        _itemLayout(
          title: "UID",
          titleValue: widget.userInfoModel?.getUID() ?? '',
          rightIcon: MsximageAsset.assetSvgMsxUserCopyIcon,
          childClickCallBack: _copyUID,
        ),
        // 注册账户
        _itemLayout(
          title: context.l10n().user_center_register_account,
          titleValue: userName,
          rightIcon: _userNameVisible
              ? MsximageAsset.assetSvgMsxHomeBalanceDisplay
              : MsximageAsset.assetSvgMsxHomeBalanceHiden,
          childClickCallBack: _toggleUserNameVisibility,
        ),
      ],
    );
  }

  /// 身份认证 tip
  Widget _identityTipWidget() {
    return Visibility(
      visible: widget.userInfoModel?.isNotAuth() == true,
      child: InkWell(
        onTap: _goToVerification,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          margin: const EdgeInsets.only(top: 8, bottom: 12, left: 16, right: 16),
          decoration: BoxDecoration(
            // color: context.cvColors().bgSecond,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: context.cvColors().borderSubtle,
                width: 0.5)
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(context.l10n().user_center_identity_verification,
                          style: context.cvColors().textFirst.s15W400),
                      const SizedBox(width: 4),
                      SvgPicture.asset(
                        context.assetNoDark(MsximageAsset.assetSvgMsxUserArrowRight),
                        width: 16,
                        height: 16,
                        colorFilter:
                        ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcATop),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(context.l10n().user_center_identity_tip,
                      style: context.cvColors().textSecond.s12W400)
                ],
              )),
              const SizedBox(width: 25),
              Image.asset(context.asset(MsximageAsset.assetPngMsxUserIdentityVerify),
                  width: 70, height: 70),
            ],
          ),
        ),
      ),
    );
  }

  void _toggleUserNameVisibility() {
    setState(() {
      _userNameVisible = !_userNameVisible;
    });
    MSXUserCenterPrefs.setUserNameVisible(isVisible: _userNameVisible);
  }

  void _copyUID() {
    widget.userInfoModel?.getUID()?.let((self) {
      Clipboard.setData(ClipboardData(text: self));
      XCMToast.success(context.l10n().copy_success);
    });
  }

  void _goToVerification() {
    pushToVerification(context);
  }

  void _showLogoutDialog() {
    showBasicDialog(
      context: context,
      title: context.l10n().hint,
      content: context.l10n().mine_login_out_title,
      showIconWidget: true,
      negativeText: context.l10n().cancel,
      positiveText: context.l10n().jc_sure,
      positiveOnPressed: _performLogout,
    );
  }

  /// 先在登录态 Token 有效期内解绑推送设备，再执行退出登录与本地清理。
  @visibleForTesting
  static Future<void> executeLogoutSequence({
    required Future<bool> Function() unbindDevice,
    required Future<dynamic> Function() doLoginOut,
    required Future<void> Function() clearLocalSession,
    Future<bool> Function()? rebindDevice,
  }) async {
    var unbound = false;
    try {
      unbound = await unbindDevice().timeout(const Duration(seconds: 3));
    } on TimeoutException {
      logger.w('Push device unbind timed out during logout');
    } catch (error) {
      // 解绑失败或超时不阻塞用户主动退出登录。
      logger.w(
        'Push device unbind failed during logout: type=${error.runtimeType}',
      );
    }
    try {
      await doLoginOut();
    } catch (error) {
      if (unbound && rebindDevice != null) {
        try {
          await rebindDevice();
        } catch (rebindError) {
          logger.w(
            'Push device rebind compensation failed: type=${rebindError.runtimeType}',
          );
        }
      }
      rethrow;
    }
    await clearLocalSession();
  }

  Future<void> _performLogout() async {
    MSXLoading.show(showBackground: true);
    try {
      final logoutToken = MSXUserInfoManager().getUserInfo()?.token ??
          MSXUserInfoManager().getCachedUserInfo()?.token;
      await executeLogoutSequence(
        unbindDevice: () => MSXPushDeviceService.instance
            .unbindDevice(authorizationToken: logoutToken),
        doLoginOut: _userCenterRepository.doLoginOut,
        rebindDevice: () => MSXPushDeviceService.instance.syncDevice(force: true),
        clearLocalSession: () async {
          await _userCenterRepository.logoutClearData();
          await MSXUserInfoManager().clearUserInfo(skipPushUnbind: true);
          MSXHomeRepository().setSetCountryPopTime(0);
          eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
          if (mounted) {
            XCMToast.success(context.l10n().user_login_out_toast_ok);
          }
        },
      );
    } catch (error) {
      // 保持退出接口异常时不清理本地登录态的原有行为。
      logger.w('Logout request failed: type=${error.runtimeType}');
      if (mounted && !MSXErrorFeedback.wasHandled(error)) {
        XCMToast.message(context.l10n().auth_request_failed);
      }
    } finally {
      MSXLoading.dismiss();
      if (mounted) {
        context.pop();
      }
    }
  }

  Widget _itemLayout({
    required String title,
    required String rightIcon,
    String? titleValue,
    Widget? valueWidget,
    Color? titleColor,
    Color? titleValueColor,
    VoidCallback? childClickCallBack,
    VoidCallback? itemClickCallBack,
  }) {
    return InkWell(
      onTap: itemClickCallBack,
      child: Container(
        padding: const EdgeInsets.all(16),
        height: 55,
        child: Row(
          children: [
            Text(
              title,
              style:
                  titleColor?.s15W400 ?? context.cvColors().textFirst.s15W400,
            ),
            const Spacer(),
            InkWell(
              onTap: childClickCallBack,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  (valueWidget ?? Text(
                          titleValue ?? '',
                          style: titleValueColor?.s14W400.copyWith(height: 1.2) ??
                              context.cvColors().textSecond.s14W400.copyWith(height: 1.2),
                        )),
                  Container(
                    padding: const EdgeInsets.only(left: 4,top: 2,bottom: 2),
                    child: SvgPicture.asset(
                      context.assetNoDark(rightIcon),
                      width: 16,
                      height: 16,
                      colorFilter: ColorFilter.mode(
                        context.cvColors().textThird,
                        BlendMode.srcATop,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          ],
        ),
      ),
    );
  }

  void getUserNameVisible() {
    MSXUserCenterPrefs.getUserNameVisible().then((value) {
      setState(() {
        _userNameVisible = value;
      });
    });
  }
}
