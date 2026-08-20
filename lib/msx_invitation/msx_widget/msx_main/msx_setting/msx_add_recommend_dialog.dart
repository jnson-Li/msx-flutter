import 'dart:io';

import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_diamond_node_slisder_invitation.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:flutter_svg/svg.dart';

import 'package:msx/msx_apis/msx_invitation/msx_invitation_repository.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_invitation/msx_invitation_provider.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_dateformat.dart';

//新建邀请方案
Future showAddDialog(BuildContext context, double value) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (context) {
        return MSXAddRecommendCodeDialog(currentSliderValue: value);
      });
}

class MSXAddRecommendCodeDialog extends StatefulWidget {
  final double currentSliderValue;

  const MSXAddRecommendCodeDialog({super.key, required this.currentSliderValue});

  @override
  State<StatefulWidget> createState() => MSX_AddRecommendCodeDialogState();
}

class MSX_AddRecommendCodeDialogState extends State<MSXAddRecommendCodeDialog> {
  final _invitationRepository = MSXInvitationRepository();

  late double _sliderValue;

  @override
  void initState() {
    super.initState();
    _sliderValue = widget.currentSliderValue;
  }

  //计算返佣基数
  String _getStringRate() {
    final invitationCommissionRate = kGlobalRef.read(invitationCommissionRateTextProvider);
    return "${(invitationCommissionRate.toDouble() * 100).toString()}%";
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(16)),
            child: Column(
              children: [
                Padding(
                    padding: EdgeInsets.fromLTRB(20, 6, 20, 0),
                    child: Center(
                      child: SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
                        width: 33,
                        height: 4,
                      ),
                    )),
                const SizedBox(height: 16),
                Padding(
                    padding: EdgeInsets.fromLTRB(20, 0, 20, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          context.l10n().update_recommend_setting,
                          style: context.h10().copyWith(
                            color: context.cvColors().textFirst,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        InkWell(
                          onTap: () {
                            Navigator.of(context).pop();
                          },
                          child: Icon(
                            Icons.close,
                            size: 24,
                            color: context.cvColors().textFirst,
                          ),
                        ),
                      ],
                    )),
                const SizedBox(height: 16),
                Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 0),
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline,
                          size: 20,
                          color: Colors.orange,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            context.l10n().update_recommend_setting_fee_tips.format([_getStringRate()]),
                            style: context.font12().copyWith(
                              color: context.cvColors().textFirst,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Padding(
                    padding: EdgeInsets.fromLTRB(20, 0, 20, 0),
                    child: Container(
                      alignment: Alignment.centerLeft,
                      child: Text(context.l10n().setting_commission_ratio,
                          style: context.font16().copyWith(
                              color: context.cvColors().textFirst, fontWeight: MSXUIConstants.fontWeight500)),
                    )),
                const SizedBox(height: 12),
                Padding(
                    padding: EdgeInsets.fromLTRB(20, 0, 20, 0),
                    child: MSXJCDiamondNodeSlisderInvitation(
                      value: (_sliderValue).toDouble(),
                      height: 4.0,
                      nodeWidth: 0,
                      sliderWidth: 16.0,
                      // bubbleUnit: "X",
                      isShowBubble: false,
                      width: MediaQuery.of(context).size.width - 40,
                      valueChanged: (p0) {
                        setState(() {
                          _sliderValue = p0 / 100.0;
                        });
                      },
                    )),
                const SizedBox(height: 12),
                // const SizedBox(height: 16),
                Padding(
                    padding: EdgeInsets.fromLTRB(20, 0, 20, 0),
                    child: Row(
                      children: [
                        Expanded(
                            child: Row(
                          children: [
                            Text(
                              context.l10n().my_rate_proportion.format([""]),
                              overflow: TextOverflow.ellipsis,
                              style: context.font14().copyWith(color: context.cvColors().textSecond),
                            ),
                            SizedBox(width: 4),
                            Text(
                              getSelfRate(_sliderValue),
                              style: context
                                  .font14()
                                  .copyWith(color: context.cvColors().main, fontWeight: MSXUIConstants.fontWeight700),
                            )
                          ],
                        )),
                        Expanded(
                            child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Container(
                                width: kJCScreenUtil.screenWidth / 2 - 60,
                                child: Text(
                                  textAlign: TextAlign.right,
                                  context.l10n().friend_rate_proportion.format([""]),
                                  overflow: TextOverflow.ellipsis,
                                  style: context.font14().copyWith(color: context.cvColors().textSecond),
                                )),
                            SizedBox(width: 4),
                            Text(
                                getSelfRate((1 - _sliderValue)),
                              style: context.font14().copyWith(
                                  color: context.cvColors().textFirst,
                                  fontWeight: MSXUIConstants.fontWeight700),
                            )
                          ],
                        ))
                      ],
                    )),
                const SizedBox(height: 40),
                Padding(
                    padding: EdgeInsets.fromLTRB(20, 0, 20, Platform.isAndroid ? 20 : 32),
                    child: Row(
                      children: [
                        Expanded(
                            child: InkWell(
                          onTap: () {
                            Navigator.of(context).pop();
                          },
                          child: Container(
                            height: 48,
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(24), color: context.cvColors().bgSecond),
                            child: Text(
                              context.l10n().cancel,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 16,
                                  color: context.cvColors().textFirst,
                                  fontWeight: MSXFontWeightXT.medium),
                            ),
                          ),
                        )),
                        const SizedBox(width: 10),
                        Expanded(
                            child: InkWell(
                          onTap: () {
                            _save(context);
                          },
                          child: Container(
                            height: 48,
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration:
                                BoxDecoration(borderRadius: BorderRadius.circular(24), color: context.cvColors().textFirst),
                            child: Text(
                              context.l10n().save,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 16, color: context.cvColors().textInverseMain, fontWeight: MSXFontWeightXT.medium),
                            ),
                          ),
                        ))
                      ],
                    ))
              ],
            ),
          )
        ],
      ),
    );
  }


  String getSelfRate(double value) {
    final invitationCommissionRate = kGlobalRef.read(invitationCommissionRateTextProvider);
    final rate = invitationCommissionRate.toDouble() * value * 100;
    return "${rate.toString().toPercentsString(scale: 2, mode: MSXRoundingMode.truncate) ?? "--"}%";
  }

  ///添加新的推荐的接口请求
  void _save(BuildContext context) {
    _invitationRepository.addInviteCode(_sliderValue).then((value) {
      XCMToast.success(context.l10n().success);
      Navigator.of(context).pop({"needRefresh": true});
    }).onError((error, stackTrace) {});
  }
}
