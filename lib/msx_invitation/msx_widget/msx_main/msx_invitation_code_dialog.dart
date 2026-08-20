import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:screenshot/screenshot.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_share_bottom_action_widget.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_utils.dart';

//我的邀请二维码
void myVCode(BuildContext context, String? code) {
  showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return MSX_InvitationCodeDialog(code: code);
      });
}

class MSX_InvitationCodeDialog extends StatefulWidget {
  final String? code;

  const MSX_InvitationCodeDialog({required this.code});

  @override
  State<MSX_InvitationCodeDialog> createState() => MSX_InvitationCodeDialogState();
}

class MSX_InvitationCodeDialogState extends State<MSX_InvitationCodeDialog> {
  late int _index;

  final ScreenshotController _screenshotController = ScreenshotController();

  @override
  void initState() {
    super.initState();
    _index = MSXAppInfoManager().languageIsSimpleChinese() ? 1 : 0;
  }

  @override
  // Widget build(BuildContext context) {
  //   // 计算工具条高度
  //   const toolBarHeight = 190.0; // 预估工具条高度
  //   const spacing = 20.0; // 间距
  //
  //   return Stack(
  //     children: [
  //       // 主内容区域 - 使用Positioned布局
  //       Positioned(
  //         left: 30,
  //         right: 30,
  //         bottom: toolBarHeight + spacing, // 底部留出工具条高度+间距的空间
  //         child: Screenshot(
  //           controller: _screenshotController,
  //           child: Container(
  //             decoration: BoxDecoration(
  //               color: Colors.black,
  //               borderRadius: BorderRadius.circular(12),
  //             ),
  //             child: Column(
  //               crossAxisAlignment: CrossAxisAlignment.start,
  //               children: [
  //                 // 顶部品牌和时间
  //                 Padding(
  //                   padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
  //                   child: Row(
  //                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
  //                     children: [
  //                       Image.asset(
  //                         MsximageAsset.assetPngMsxInvitationInviteShareLogo,
  //                         height: 32,
  //                       ),
  //                       Text(
  //                         _getCurrentTimeRange(),
  //                         style: context.font12().copyWith(
  //                           color: const Color(0xFFFFFFFF).withValues(alpha: 0.4), // #FFFFFF66
  //                         ),
  //                       ),
  //                     ],
  //                   ),
  //                 ),
  //                 const SizedBox(height: 16),
  //
  //                 // 主标题
  //                 Padding(
  //                   padding: const EdgeInsets.only(left: 24, right: 24),
  //                   child: Text(
  //                     context.l10n().invitation_share_title,
  //                     textAlign: TextAlign.left,
  //                     style: context.h1().copyWith(
  //                       color: Colors.white,
  //                       fontWeight: FontWeight.bold,
  //                       height: 1.2,
  //                     ),
  //                   ),
  //                 ),
  //                 const SizedBox(height: 8),
  //
  //                 // 副标题
  //                 Padding(
  //                   padding: const EdgeInsets.only(left: 24, right: 24),
  //                   child: Text(
  //                     context.l10n().invitation_share_des,
  //                     textAlign: TextAlign.left,
  //                     style: context.font14().copyWith(
  //                       color: Colors.orange,
  //                       height: 1.3,
  //                     ),
  //                   ),
  //                 ),
  //
  //                 // 转盘图形
  //                 Center(
  //                   child: Image.asset(
  //                     MsximageAsset.assetPngMsxInvitationInviteShareBody,
  //                     width: 240,
  //                     height: 240,
  //                   ),
  //                 ),
  //                 // 底部邀请码区域
  //                 Container(
  //                   padding: const EdgeInsets.all(16),
  //                   decoration: const BoxDecoration(
  //                     color: Color(0xFF232325),
  //                     borderRadius: BorderRadius.only(
  //                       bottomLeft: Radius.circular(8),
  //                       bottomRight: Radius.circular(8),
  //                     ),
  //                   ),
  //                   child: Row(
  //                     children: [
  //                       Expanded(
  //                         child: Column(
  //                           crossAxisAlignment: CrossAxisAlignment.start,
  //                           children: [
  //                             Text(
  //                               '${context.l10n().invitation_share_code} : ${widget.code ?? ''}',
  //                               style: context.font14().copyWith(
  //                                 color: Colors.white,
  //                                 fontWeight: FontWeight.w500,
  //                               ),
  //                             ),
  //                             const SizedBox(height: 4),
  //                             Text(
  //                               context.l10n().invitation_share_tips,
  //                               style: context.font12().copyWith(
  //                                 color: Colors.white70,
  //                               ),
  //                             ),
  //                           ],
  //                         ),
  //                       ),
  //                       const SizedBox(width: 16),
  //                       // 二维码
  //                       QrImageView(
  //                         data: MSXInvitationUtils.getInvitationUrl(
  //                             widget.code,
  //                             isMajor: _index == 0),
  //                         version: QrVersions.auto,
  //                         size: 80.0,
  //                         backgroundColor: Colors.white,
  //                       ),
  //                     ],
  //                   ),
  //                 ),
  //               ],
  //             ),
  //           ),
  //         ),
  //       ),
  //       // 底部工具条 - 绝对定位贴底
  //       Positioned(
  //         left: 0,
  //         right: 0,
  //         bottom: 0,
  //         child: _bottomActionWidget(context),
  //       ),
  //     ],
  //   );
  // }
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 30),
                child: Screenshot(
                  controller: _screenshotController,
                  child: Container(
                    padding: const EdgeInsets.all(19),
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(5),
                        image: const DecorationImage(
                          fit: BoxFit.cover,
                          image: AssetImage(
                              MsximageAsset.assetWebpMsxInvitationCodeBg),
                        )),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(height: 6,),
                            Row(
                              children: [
                                SvgPicture.asset(
                                    'assets/invitation/jc_new_icon.svg'),
                                Expanded(
                                  child: Text(
                                    context.l10n().register_make_money,
                                    textAlign: TextAlign.end,
                                    style: context.h3().copyWith(
                                        color: context
                                            .cvColors()
                                            .textIconStaticPrimaryWhite),
                                  ),
                                )
                              ],
                            ),
                            const SizedBox(height: 28),

                            QrImageView(
                              data: MSXInvitationUtils.getInvitationUrl(
                                  widget.code,
                                  isMajor: _index == 0),
                                  version: QrVersions.auto,
                                  size: 180.0,
                                  backgroundColor: Colors.white,
                            ),
                            const SizedBox(height: 20),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  context.l10n().jc_invitation_code,
                                  style: context.h3().copyWith(
                                      color: context
                                          .cvColors()
                                          .textSecond,
                                      fontWeight: MSXFontWeightXT.medium),
                                ),
                                const SizedBox(
                                  height: 4,
                                ),
                                Text(widget.code ?? '',
                                    style: context.h1().copyWith(
                                        fontSize: 20,
                                        color: context
                                            .cvColors()
                                            .textIconStaticPrimaryWhite,
                                        fontWeight: MSXFontWeightXT.medium))
                              ],
                            )
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        _bottomActionWidget(context),
      ],
    );
  }

  Widget _bottomActionWidget(BuildContext context) {
    return MSXShareBottomActionWidget(onSave: _onSave, onShare: _onShare);
  }

  /// 下载
  void _onSave() {
    _screenshotController.capture().then((value) {
      if (value != null) {
        MSXHostAppRepository().hostAppInfoApi.downloadImg(uint8ListTob64(value)).then((value){
          if(value){
            Navigator.of(context).pop();
          }
        });
      }
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  /// 分享
  void _onShare() {
    _screenshotController.capture().then((value) {
      if (value != null) {
        MSXHostAppRepository()
            .hostAppInfoApi
            .shareSocial(2, null, uint8ListTob64(value), 2);
        Navigator.of(context).pop();
      }
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  /// 获取当前时间范围
  String _getCurrentTimeRange() {
    final now = DateTime.now();
    final startTime = now.subtract(const Duration(days: 1));
    final endTime = now.add(const Duration(days: 5));
    
    final formatter = DateFormat('MM/dd HH:mm');
    return '${formatter.format(startTime)}-${formatter.format(endTime)}';
  }
}