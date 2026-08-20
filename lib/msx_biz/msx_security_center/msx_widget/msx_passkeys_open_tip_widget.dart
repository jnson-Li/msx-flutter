import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:msx/msx_biz/msx_security_center/msx_util/msx_security_const.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_widgets/msx_button.dart';

import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/generated/jc_assets.dart';

Future showPasskeysOpenTipWidget(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    barrierColor: context.cvColors().toastBackground,
    isScrollControlled: true,
    builder: (context) {
      return SizedBox(
        height: MediaQuery.of(context).size.height,
        child: const MSXPasskeysOpenTipWidget(),
      );
    },
  );
}

class MSXPasskeysOpenTipWidget extends StatefulWidget {
  const MSXPasskeysOpenTipWidget({super.key});

  @override
  State<MSXPasskeysOpenTipWidget> createState() => MSX_PasskeysOpenTipWidgetState();
}

class MSX_PasskeysOpenTipWidgetState extends State<MSXPasskeysOpenTipWidget> {
  final _hostRepository = MSXHostAppRepository();
  final _repository = MSXSecurityCenterRepository();

  String? _requestId;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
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
              children: [
                InkWell(
                  onTap: () {
                    context.popHybrid();
                  },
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
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 6),
                  Text(
                    context.l10n().passkey_fido_title,
                    style: context.font21(),
                  ),
                  const SizedBox(height: 30),
                  Image.asset(
                    context
                        .asset(MsximageAsset.assetPngMsxSecurityPasskeysDescIco),
                    width: 255,
                    height: 204,
                  ),
                  const SizedBox(height: 20),
                  _tipItemWidget(
                    context,
                    logo: MsximageAsset.assetSvgMsxSecurityPasskeysTipLogo1,
                    title: context.l10n().passkey_create_title_1,
                    desc: context.l10n().passkey_create_desc_1,
                  ),
                  _tipItemWidget(
                    context,
                    logo: MsximageAsset.assetSvgMsxSecurityPasskeysTipLogo2,
                    title: context.l10n().passkey_create_title_2,
                    desc: context.l10n().passkey_create_desc_2,
                  ),
                  _tipItemWidget(
                    context,
                    logo: MsximageAsset.assetSvgMsxSecurityPasskeysTipLogo3,
                    title: context.l10n().passkey_create_title_3,
                    desc: context.l10n().passkey_create_desc_3,
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: MSXRoundedButton(
              context.l10n().enable,
              onPressed: () {
                getFaCheckItem(
                        faBizType: MSXFaBizType.createPasskeys.value,
                        faCheckId: null,
                        userName: null)
                    .then((value) {
                  if (value?.faLastEnable == true ||
                      value?.faItems?.isEmpty == true) {
                    _beginRegisterPasskeys();
                  } else {
                    MSXSecurityAuthenticationRouters()
                        .flutterPushToAuth(context,
                            faBizType: MSXFaBizType.createPasskeys,
                            model: value,
                            puzzleValidateString: "")
                        .then((faResultId) {
                      if (faResultId != null && faResultId.isNotNullOrBlank) {
                        _beginRegisterPasskeys();
                      }
                    });
                  }
                });
              },
              height: 48,
              borderRadius: 24,
              backgroundColor: context.cvColors().main,
              textColor: context.cvColors().textFirstWhiteBlack,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tipItemWidget(BuildContext context,
      {required String logo, required String title, required String desc}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SvgPicture.asset(
            context.asset(logo),
            width: 28,
            height: 28,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: context.h2(),
                ),
                Text(
                  desc,
                  style: context.h3().copyWith(
                      color: context.cvColors().textDisable),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 开始注册通行密钥
  void _beginRegisterPasskeys() {
    MSXLoading.show();
    _repository.passkeysRegistrationBegin().then((value) {
      MSXLoading.dismiss();
      final authOptions = value?.authOptions;
      if (authOptions != null) {
        _requestId = value?.requestId;
        _hostRepository.hostAppInfoApi
            .passkeysRegister(authOptions)
            .then((value) {
          _registerPasskeysFinish(credential: value);
        });
      }
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(error.toString());
    });
  }

  /// 完成注册通行密钥
  void _registerPasskeysFinish({required String credential}) {
    final requestId = _requestId;
    if (requestId == null) return;
    final data = MSXPasskeysRegistrationFinishDTO(
        requestId: requestId, credential: credential);
    MSXLoading.show();
    _repository.passkeysRegistrationFinish(data: data).then((value) {
      MSXLoading.dismiss();
      XCMToast.success(context.l10n().create_passkeys_success);
      context.popHybrid();
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(error.toString());
    });
  }
}

Future showPasskeysWithdrawOpenTipWidget(BuildContext context) {
  return showBasicDialog(
    title: context.l10n().enable_passkey,
    context: context,
    customContent: const MSXPasskeysWithdrawOpenTipWidget(),
  );
}

class MSXPasskeysWithdrawOpenTipWidget extends StatefulWidget {
  const MSXPasskeysWithdrawOpenTipWidget({super.key});

  @override
  State<MSXPasskeysWithdrawOpenTipWidget> createState() =>
      MSX_PasskeysWithdrawOpenTipWidgetState();
}

class MSX_PasskeysWithdrawOpenTipWidgetState
    extends State<MSXPasskeysWithdrawOpenTipWidget> {
  final _hostRepository = MSXHostAppRepository();
  final _repository = MSXSecurityCenterRepository();

  String? _requestId;

  bool noTipsAgain = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  changeTipStatue(bool status)  {

    MSXMMKVUtil.setBool(withdrawNotTips, status);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 30),
        Image.asset(
          context.asset(MsximageAsset.assetPngMsxSecurityPasskeysDescIco),
          width: 255,
          height: 204,
        ),
        const SizedBox(height: 28),
        Text(
          context.l10n().enable_passkey_desc,
          style: context.h3(),
        ),
        const SizedBox(
          height: 20,
        ),
        MSXCheckboxView(
          value: noTipsAgain,
          title: context.l10n().jc_cancel_tips,
          onChanged: (value) {
            setState(() {
              noTipsAgain = value ?? false;
            });
            changeTipStatue(noTipsAgain);
          },
        ),
        const SizedBox(
          height: 6,
        ),
        Row(
          children: [
            Expanded(
              child: MSXRoundedButton(
                context.l10n().not_enable_passkey,
                onPressed: () {
                  context.popHybrid();
                },
                height: 40,
                backgroundColor: context.cvColors().blackWhiteA8,
                textColor: context.cvColors().textIconStaticButtonText,
              ),
            ),
            const SizedBox(
              width: 14,
            ),
            Expanded(
              child: MSXRoundedButton(
                context.l10n().enbale_passkey_immediately,
                onPressed: () {
                  EasyThrottle.throttle(
                      "_begainAction", const Duration(seconds: 1), () {
                    begainAction();
                  });
                },
                height: 40,
                backgroundColor: context.cvColors().main,
                textColor: context.cvColors().textIconStaticButtonText,
              ),
            ),
          ],
        ),
      ],
    );
  }

  begainAction() {
    getFaCheckItem(
            faBizType: MSXFaBizType.createPasskeys.value,
            faCheckId: null,
            userName: null)
        .then((value) {
      MSXSecurityAuthenticationRouters()
          .flutterPushToAuth(context,
              faBizType: MSXFaBizType.createPasskeys,
              model: value,
              puzzleValidateString: "")
          .then((faResultId) {
        if (faResultId != null && faResultId.isNotNullOrBlank) {
          _beginRegisterPasskeys();
        }
      });
    });
  }

  /// 开始注册通行密钥
  void _beginRegisterPasskeys() {
    MSXLoading.show();
    _repository.passkeysRegistrationBegin().then((value) {
      MSXLoading.dismiss();
      final authOptions = value?.authOptions;
      if (authOptions != null) {
        _requestId = value?.requestId;
        _hostRepository.hostAppInfoApi
            .passkeysRegister(authOptions)
            .then((value) {
          _registerPasskeysFinish(credential: value);
        });
      }
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(error.toString());
    });
  }

  /// 完成注册通行密钥
  void _registerPasskeysFinish({required String credential}) {
    final requestId = _requestId;
    if (requestId == null) return;
    final data = MSXPasskeysRegistrationFinishDTO(
        requestId: requestId, credential: credential);
    MSXLoading.show();
    _repository.passkeysRegistrationFinish(data: data).then((value) {
      MSXLoading.dismiss();
      XCMToast.success(context.l10n().create_passkeys_success);
      context.popHybrid();
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(error.toString());
    });
  }
}
