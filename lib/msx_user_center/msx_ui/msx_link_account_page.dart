import 'dart:async';
import 'dart:io';

import 'package:msx/msx_biz/msx_login/msx_model/msx_login_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_fa_item_check_page.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_user_center/msx_controller/msx_link_account_controller.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_user_center/msx_model/msx_link_account_event_model.dart';

/// 三方账号关联、绑定三方账号
class MSXLinkAccountPage extends StatefulWidget {
  const MSXLinkAccountPage({super.key});

  @override
  State<MSXLinkAccountPage> createState() => MSX_LinkAccountPageState();
}

class MSX_LinkAccountPageState extends State<MSXLinkAccountPage> {
  late MSXLinkAccountController controller;
  String thirdType = '';
  final String _tag = 'MSXLinkAccountPage';

  DateTime? _lastExecutionTime;
  StreamSubscription? _linkAccountEventSubscription;

  @override
  void initState() {
    super.initState();
    controller = Get.put(MSXLinkAccountController());
    _linkAccountEventSubscription = eventBus.on<MSXLinkAccountEventModel>().listen((linkAccountEventModel) async {

      final now = DateTime.now();
      if (_lastExecutionTime != null && now.difference(_lastExecutionTime!).inSeconds < 3) {
        /// 反正重复进入，3秒内只处理一次
        return;
      }
      _lastExecutionTime = now;

      if (linkAccountEventModel.faBizType == MSXFaBizType.bindThirdAccount &&
          linkAccountEventModel.faResultId?.isNotEmpty == true) {
        bindAccountBiz(linkAccountEventModel.faResultId ?? '');
      } else if (linkAccountEventModel.faBizType ==
              MSXFaBizType.unbindThirdAccount &&
          linkAccountEventModel.faResultId?.isNotEmpty == true) {
        unbindAccountBiz(linkAccountEventModel.faResultId ?? '');
      }
    },
    );
  }

  Future<void> bindAccountBiz(String faResultId) async {
    try {
      MSXLoading.show();
      MSXThirdAuthDTO? thirdAuthDTO;

      if (thirdType == MSXThirdLoginManager.authTypeGoogle) {
        final credential = await MSXThirdLoginManager().googleLogin();

        if (credential == null) {
          MSXLoading.dismiss();
          XCMToast.error(context
              .l10n()
              .account_linke_auth_err);
          return;
        }

        final GoogleSignInAuthentication auth = await credential.authentication;
        thirdAuthDTO = MSXThirdAuthDTO(
          authType: MSXThirdLoginManager.authTypeGoogle,
          idToken: auth.idToken,
        );
      } else if (thirdType == MSXThirdLoginManager.authTypeApple) {
        final credential = await SignInWithApple.getAppleIDCredential(
          scopes: [
            AppleIDAuthorizationScopes.email,
            AppleIDAuthorizationScopes.fullName,
          ],
        );

        if (credential.identityToken == null) {
          MSXLoading.dismiss();
          XCMToast.error(context
              .l10n()
              .account_linke_auth_err);
          return;
        }

        thirdAuthDTO = MSXThirdAuthDTO(
          authType: MSXThirdLoginManager.authTypeApple,
          idToken: credential.identityToken,
        );
      } else {
        MSXLoading.dismiss();
        XCMToast.error(context.l10n().account_linke_auth_err);
        return;
      }

      controller
          .bindThirdAuth(faResultId: faResultId, thirdAuthDTO: thirdAuthDTO)
          .then((value) {
        controller.getThirdAuthBindList();
      });
    } catch (err){
      XCMToast.error('报错 : ${err.toString()}');
      MSXLoading.dismiss();
    } finally {
      MSXLoading.dismiss();
    }
  }

  Future<void> unbindAccountBiz(String faResultId) async {
    try {
      MSXLoading.show();

      int? id;
      if (thirdType == MSXThirdLoginManager.authTypeGoogle) {
        id = controller.thirdAuthBindList
            ?.where(
                (element) => element.authType == MSXThirdLoginManager.authTypeGoogle)
            .first
            .id;
      } else if (thirdType == MSXThirdLoginManager.authTypeApple) {
        id = controller.thirdAuthBindList
            ?.where(
                (element) => element.authType == MSXThirdLoginManager.authTypeApple)
            .first
            .id;
      }

      if (id == null) {
        XCMToast.error(context
            .l10n()
            .account_linke_auth_err);
        return;
      }
      controller.unbindThirdAuth(
        id: id,
        faResultId: faResultId,
      ).then((value) {
        controller.getThirdAuthBindList();
      });
    } catch (err){
      XCMToast.error(err.toString());
      MSXLoading.dismiss();
    } finally {
      MSXLoading.dismiss();
    }
  }

  @override
  void dispose() {
    Get.delete<MSXLinkAccountController>();
    _linkAccountEventSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const MSXJCAppBar(
        title: '  ',
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            Text(context.l10n().account_linking,
                style: context.cvColors().textFirst.s26W600),
            const SizedBox(height: 16),
            Text(context.l10n().account_link_third_party_tip,
                style: context.cvColors().textThird.s12W400),
            GetBuilder<MSXLinkAccountController>(
              init: controller,
              builder: (MSXLinkAccountController controller) {
                if (!controller.hasRequestThirdAuthBind) {
                  return const SizedBox.shrink();
                }
                return Column(
                  children: [
                    // 暂时屏蔽 Google 绑定：无法注册 Firebase，恢复时取消注释
                    // thirdAccountWidget(
                    //   isGoogle: true,
                    //   isLinked: controller.isBindGoogle,
                    //   linkedAccount: controller.bindGoogletEmail,
                    //   unableThirdLogin: !controller.isBindGoogle &&
                    //       Platform.isAndroid &&
                    //       controller.isGoogleServicesAvailable != true,
                    // ),
                    thirdAccountWidget(
                      isGoogle: false,
                      isLinked: controller.isBindApple,
                      linkedAccount: controller.bindAppleEmail,
                      unableThirdLogin:
                          !controller.isBindApple && !Platform.isIOS,
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  /// 三方账号关联项 ,
  /// isGoogle 是否是Google账号,只有google 和 apple 两种
  /// unableThirdLogin 是否禁用三方登录;google android 需要有google play，  apple 只有在android设备未绑定apple账号时才禁用
  Widget thirdAccountWidget(
      {required isGoogle,
      required bool isLinked,
      String? linkedAccount,
      bool? unableThirdLogin}) {
    Widget iconWidget = isGoogle
        ? SvgPicture.asset(
            context.assetNoDark(MsximageAsset.assetSvgMsxLoginGoogleIcon),
            width: 24,
            height: 24,
            fit: BoxFit.fill)
        : SvgPicture.asset(
            context.assetNoDark(MsximageAsset.assetSvgMsxLoginAppleIcon),
            width: 24,
            height: 24,
            fit: BoxFit.fill,
            colorFilter: ColorFilter.mode(
                context.cvColors().textFirst, BlendMode.srcATop));
    String title = isGoogle
        ? context.l10n().account_link_of_google
        : context.l10n().account_link_of_apple;
    return Container(
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: context.cvColors().bgInput,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          iconWidget,
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text(title,
                        style: context
                            .cvColors()
                            .textFirst
                            .s16W500
                            .copyWith(height: 1.0)),
                  ),
                  unableThirdLogin == true
                      ? Row(
                          children: [
                            SvgPicture.asset(MsximageAsset.assetSvgMsxThirdPayP2p),
                            const SizedBox(width: 4),
                            Text(context.l10n().account_link_third_party_unable,
                                style: context.cvColors().textThird.s12W400),
                          ],
                        )
                      : Row(
                          children: [
                            Container(
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 4, vertical: 2),
                              decoration: BoxDecoration(
                                color: isLinked
                                    ? const Color(0XFF19BF86).withOpacity(0.08)
                                    : const Color(0XFFBF4E19).withOpacity(0.08),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                  isLinked
                                      ? context.l10n().account_link_already
                                      : context.l10n().account_link_not,
                                  style: context
                                      .cvColors()
                                      .textThird
                                      .s11W400
                                      .copyWith(
                                          color: isLinked
                                              ? context.cvColors().green
                                              : context.cvColors().red)),
                            ),
                            const SizedBox(width: 4),
                            Text(linkedAccount ?? '',
                                style: context.cvColors().textThird.s10W400),
                          ],
                        ),
                ],
              ),
            ),
          ),
          linkButton(
              isGoogle: isGoogle,
              isLinked: isLinked,
              unableApple: unableThirdLogin),
        ],
      ),
    );
  }

  Widget linkButton(
      {required isGoogle, required bool isLinked, bool? unableApple}) {
    Color textColor = unableApple == true
        ? context.cvColors().textDisable
        : isLinked
            ? context.cvColors().textFirst
            : context.cvColors().white;
    return InkWell(
      onTap: () {
        if (unableApple == true) return;
        thirdType = isGoogle
            ? MSXThirdLoginManager.authTypeGoogle
            : MSXThirdLoginManager.authTypeApple;
        if (isLinked) {
          // 解绑
          MSXSecurityFaItemCheckHelper.getCheckItem(
            context,
            faBizType: MSXFaBizType.unbindThirdAccount,
          );
        } else {
          // 绑定
          MSXSecurityFaItemCheckHelper.getCheckItem(
            context,
            faBizType: MSXFaBizType.bindThirdAccount,
          );
        }
      },
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isLinked || unableApple == true
              ? context.cvColors().bgDisable
              : context.cvColors().borderInput,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          isLinked
              ? context.l10n().account_link_disconnect
              : context.l10n().account_link_connect,
          style: textColor.s14W500,
        ),
      ),
    );
  }
}
