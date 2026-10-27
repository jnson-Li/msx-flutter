import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_share_bottom_action_old_widget.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:screenshot/screenshot.dart';

import 'package:msx/msx_apis/msx_invitation/msx_invitation_repository.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/generated/jc_assets.dart';

Future showLaunchpadShareWidget(BuildContext context, {int? id}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    isDismissible: true,
    barrierColor: context.cvColors().toastBackground,
    backgroundColor: Colors.transparent,
    builder: (context) {
      return MSXLaunchpadShareWidget(id: id);
    },
  );
}

class MSXLaunchpadShareWidget extends StatefulWidget {
  const MSXLaunchpadShareWidget({super.key, this.id});

  final int? id;

  @override
  State<MSXLaunchpadShareWidget> createState() => MSX_LaunchpadShareWidgetState();
}

class MSX_LaunchpadShareWidgetState extends State<MSXLaunchpadShareWidget> {
  final ScreenshotController _screenshotController = ScreenshotController();

  MSXProfileInfo? _profileInfo;
  final _invitationRepository = MSXInvitationRepository();

  //接口获取当前用户返佣信息
  void getProfileInfo() {
    //是否已登录
    if (MSXUserInfoManager().isLogin()) {
      _invitationRepository.getProfileInfo().then((value) {
        setState(() {
          _profileInfo = value;
        });
      }).onError((error, stackTrace) {});
    }
  }

  @override
  void initState() {
    super.initState();
    getProfileInfo();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(child: _mainBody(context)),
        _bottomActionWidget(context),
      ],
    );
  }

  Widget _mainBody(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 30),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Screenshot(
            controller: _screenshotController,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: const BoxDecoration(
                    borderRadius: BorderRadius.only(topLeft: Radius.circular(8), topRight: Radius.circular(8)),
                    color: Color(0xFF161617),
                  ),
                  clipBehavior: Clip.hardEdge,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(
                        height: 36.0,
                      ),
                      Image.asset(
                        context.asset(MsximageAsset.assetPngMsxLogoAndAppname, noDark: true),
                        width: 146,
                        height: 40,
                      ),
                      const SizedBox(height: 28),
                      Text(
                        context.l10n().launchpad_join_title,
                        style: context
                            .font24()
                            .copyWith(fontWeight: MSXUIConstants.fontWeight700, color: context.cvColors().main),
                      ),
                      const SizedBox(
                        height: 4.0,
                      ),
                      Text(
                        context.l10n().launchpad_join_subtitle,
                        style: context.font14().copyWith(color: context.cvColors().textWhite),
                      ),
                      const SizedBox(
                        height: 12.0,
                      ),
                      Align(
                        alignment: Alignment.center,
                        child: Image.asset(MsximageAsset.assetPngMsxLaunchpadShareDetail, width: 240, height: 200),
                      ),
                    ],
                  ),
                ),
                _bottomLayout()
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomLayout() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
          borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(8), bottomRight: Radius.circular(8)),
          color: context.cvColors().bgInvitationCode),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${context.l10n().jc_invitation_code}: ${_profileInfo?.inviteCode == null ? '' : _profileInfo?.inviteCode}',
                  style: context.h1().copyWith(fontSize: 14, height: 1, color: context.cvColors().white),
                ),
                const SizedBox(height: 8),
                Text(
                  context.l10n().share_invitation_code_img_hint,
                  style: context
                      .font15()
                      .copyWith(fontSize: 12, height: 1, color: context.cvColors().textInvovationScanDesText),
                ),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(color: context.cvColors().red),
            margin: const EdgeInsets.only(left: 16),
            width: 54,
            height: 54,
            child: QrImageView(
              data: _launchpadShareUrl(),
              padding: const EdgeInsets.all(2),
              backgroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomActionWidget(BuildContext context) {
    // 底部分享动作：复制文案 / 保存图片
    return MSXShareBottomActionOldWidget(
      onShare: _onShare,
      onSave: _onSave,
    );
  }

  // 分享链接
  String _launchpadShareUrl() {
    final appInfoManager = MSXAppInfoManager();
    // String host = 'jc.com';
    // switch (appInfoManager.appInfo?.envMode) {
    //   case 'test':
    //     host = 'jc-qa.com';
    //     break;
    //   default:
    //     host = appInfoManager.languageIsSimpleChinese()
    //         ? MSXAppInfoManager().chineseWWWHost()
    //         : 'jc.com';
    // }
    var url =
        '${appInfoManager.getScheme()}://${MSXLineSwitchManager().h5Host}/${appInfoManager.getWebLang()}/launchpad';
    if (widget.id != null) {
      url += '/${widget.id}';
    }

    url += '?ref=${_profileInfo?.inviteCode}';
    return url;
  }

  /// 下载
  void _onSave() {
    _screenshotController.capture().then((value) {
      if (value != null) {
        MSXHostAppRepository().hostAppInfoApi.downloadImg(uint8ListTob64(value)).then((value) {
          // 保存成功且弹层仍在展示时才关闭，避免跨异步使用失效 context
          if (value && mounted) {
            context.popHybrid();
          }
        });
      }
    }).onError((error, stackTrace) {
    });
  }

  void _onShare() {
    _screenshotController.capture().then((value) {
      if (value != null) {
        MSXHostAppRepository().hostAppInfoApi.shareSocial(2, null, uint8ListTob64(value), 2).then((success) {
          if (success) {
            XCMToast.message(context.l10n().share_share_success);
          }
        });
        Navigator.of(context).pop();
      }
    }).onError((error, stackTrace) {
    });
  }
}
