import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:screenshot/screenshot.dart';

import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/msx_invitation/msx_invitation_repository.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_utils.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_share_bottom_action_widget.dart';

import '../../msx_upgrade/msx_app_info_utils.dart';

void showJcAppShareWidget(BuildContext context, {String? code}) {
  showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return MSXAppShareWidget(otherCode:code);
      });
}

class MSXAppShareWidget extends StatefulWidget {
   MSXAppShareWidget({super.key,this.otherCode});
   final String? otherCode;

  @override
  State<MSXAppShareWidget> createState() => MSXAppShareWidgetState();
}

class MSXAppShareWidgetState extends State<MSXAppShareWidget> {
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
        Expanded(
          child: _mainBody(),
        ),
        _bottomActionWidget(context),
      ],
    );
  }

  /// 下载
  void _onSave() {
    _screenshotController.capture().then((value) {
      if (value != null) {
        MSXHostAppRepository().hostAppInfoApi.downloadImg(uint8ListTob64(value)).then((value){
          if(value)
            Navigator.of(context).pop();
        });
      }
    }).onError((error, stackTrace) {
    });
  }

  /// 分享
  void _onShare() {
    _screenshotController.capture().then((value) {
      if (value != null) {
        MSXHostAppRepository().hostAppInfoApi.shareSocial(2, null, uint8ListTob64(value), 2).then((success) {
          if (success) {
            XCMToast.message(context.l10n().share_share_success);
          }
        });
        Navigator.of(context).pop();
        ;
      }
    }).onError((error, stackTrace) {
    });
  }

  Widget _mainBody() {
    String shareImagePath = "";
      if (MSXAppInfoManager().languageIsSimpleChinese()) {
        shareImagePath = MsximageAsset.assetPngMsxInvitationShareBg;
      } else {
        shareImagePath = MsximageAsset.assetPngMsxInvitationShareBgEn;
      }
    // }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 30),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Screenshot(
            controller: _screenshotController,
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.only(topLeft: Radius.circular(8), topRight: Radius.circular(8)),
                  ),
                  clipBehavior: Clip.hardEdge,
                  child: Stack(
                    children: [
                      Image(
                        image: AssetImage(context.asset(shareImagePath,noDark: true)),
                        height: (kJCScreenUtil.screenWidth - 60) * 340 / 316,
                        width: double.infinity,
                        fit: BoxFit.fill,
                      ),
                    ],
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _bottomLayout()
                  ],
                )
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
                  '${context.l10n().jc_invitation_code}: ${ widget.otherCode == null ? (_profileInfo?.inviteCode == null ? '' : _profileInfo?.inviteCode) : widget.otherCode??""}',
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
              data: MSXInvitationUtils.getInvitationUrl(widget.otherCode == null ?  _profileInfo?.inviteCode : widget.otherCode),
              padding: const EdgeInsets.all(0),
              backgroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomActionWidget(BuildContext context) {
    return MSXShareBottomActionWidget(onSave: _onSave, onShare: _onShare);
  }
}
