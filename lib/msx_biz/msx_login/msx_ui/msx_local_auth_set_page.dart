import 'dart:io';

import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_local_auth/msx_local_auth_manger.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:lifecycle/lifecycle.dart';

import 'package:msx/msx_common/msx_constants/msx_str_constants.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_biz/msx_login/msx_repository/msx_login_repository.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';

///本地认证设置页面，包括指纹，面容
class MSXLocalAuthSetPage extends StatefulWidget {
  const MSXLocalAuthSetPage({super.key, this.authType, this.loginRepository});

  //0:未知 1:指纹 2:面容
  final int? authType;
  final MSXLoginRepository? loginRepository;

  @override
  State<MSXLocalAuthSetPage> createState() => MSX_LocalAuthSetPageState();
}

class MSX_LocalAuthSetPageState extends State<MSXLocalAuthSetPage>
    with LifecycleAware, LifecycleMixin {
  // final _hostRepository = MSXHostAppRepository();


  MSXLoginRepository get _repository =>
      widget.loginRepository ?? MSXLoginRepository();

  bool _isChecked = false;

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        if (_isChecked) {
          _repository.setPromptForLocalAuth(select: _isChecked);
        }
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  // 完成、跳过或关闭本地生物识别设置时，清理登录流程全部历史栈并返回主界面，避免倒退回登录页
  void _onFinish() {
    if (_isChecked) {
      _repository.setPromptForLocalAuth(select: _isChecked);
    }
    loginPop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.cvColors().bgFirst,
      padding: EdgeInsets.only(
          top: kJCScreenUtil.statusBarHeight,
          bottom: kJCScreenUtil.bottomBarHeight),
      child: Column(
        children: [
          Container(
            height: Platform.isAndroid ? 50 : 44,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                InkWell(
                  onTap: _onFinish,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: SvgPicture.asset(                  
                      context.assetNoDark(MsximageAsset.assetSvgMsxIconsClose),
                      width: 24,
                      height: 24,
                      colorFilter: ColorFilter.mode(
                          context.cvColors().iconFillColor, BlendMode.srcIn),
                    ),
                  ),
                ),
                InkWell(
                  onTap: _onFinish,
                  child: Text(context.l10n().skip,
                      style: context
                          .h2()
                          .copyWith(fontWeight: MSXFontWeightXT.medium2)),
                )
              ],
            ),
          ),
          Expanded(
              child: Column(
            children: [
              const SizedBox(
                height: 34,
              ),
              Text(context.l10n().login_welcome_login,
                  style: context
                      .display2()
                      .copyWith(fontWeight: MSXFontWeightXT.medium)),
              const SizedBox(
                height: 8,
              ),
              Text(
                MSXUserInfoManager().getUserInfo()?.userName?.faSecuredAccount ??
                    '',
                style: context.h2().copyWith(
                    color: context.cvColors().textDisable,
                    fontWeight: MSXFontWeightXT.medium),
              ),
              Expanded(flex: 1, child: Container()),
              InkWell(
                onTap: () {
                  authenticate().then((value) {
                    if (!context.mounted) return;
                    if (value == true) {
                      //防止二次弹出生物识别
                      MSXLocalAuthManager().hasShow = true;

                      MSXMMKVUtil.setBool(MSXMmkvKeyConstants.kLocalAuthOpenKey, true);
                      final key = Platform.isAndroid
                          ? MSXMmkvKeyConstants.kAndroidLocalAuthOpenKey
                          : MSXMmkvKeyConstants.kIOSLocalAuthOpenKey;
                      MSXMMKVUtil.setBool(key, true);
                      _onFinish();
                    } else {
                      XCMToast.warning(context.l10n().verify_failure);
                    }
                  });
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 面容ID设置图标与使用面容解锁页面保持一致（使用 assetSvgMsx2faImgFidoAuth，尺寸 63x63）
                    SvgPicture.asset(
                      widget.authType == 1
                          ? MsximageAsset.assetSvgMsxLoginFinger
                          : context.asset(MsximageAsset.assetSvgMsx2faImgFidoAuth),
                      width: 63,
                      height: 63,
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst, BlendMode.srcIn),
                    ),
                    const SizedBox(
                      height: 8,
                    ),
                    Text(
                      widget.authType == 1
                          ? context.l10n().click_set_touch_id
                          : context.l10n().click_set_face_id,style: context.cvColors().textSecond.s14W400,
                    )
                  ],
                ),
              ),
              Expanded(flex: 2, child: Container()),
            ],
          )),
          Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.only(bottom: 68),
            child: MSXCheckboxView(
              title: context.l10n().jc_cancel_tips,
              textStyle: context
                  .h3()
                  .copyWith(color: context.cvColors().textDisable),
              value: _isChecked,
              isCenter: true,
              onChanged: (value) {
                value?.let((self) {
                  setState(() {
                    _isChecked = self;
                  });
                });
              },
            ),
          )
        ],
      ),
    );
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
}
