import 'dart:io';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_diamond_node_slisder_invitation.dart';

import 'package:msx/msx_apis/msx_invitation/msx_invitation_repository.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_utils.dart';

//新建邀请方案
/// [profileInfo] 用于展示现货/合约手续费返佣基数，缺失时对应数值显示 "--"
Future showAddDialog(BuildContext context, double value,
    {MSXProfileInfo? profileInfo}) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (context) {
        return MSXAddRecommendCodeDialog(
          currentSliderValue: value,
          spotCommissionRate: profileInfo?.spotCommissionRate,
          futureCommissionRate: profileInfo?.futureCommissionRate,
        );
      });
}

class MSXAddRecommendCodeDialog extends StatefulWidget {
  final double currentSliderValue;

  /// 现货手续费返佣基数，来自 /ex/invite/profile/info 的 spotCommissionRate
  final double? spotCommissionRate;

  /// 合约手续费返佣基数，来自 /ex/invite/profile/info 的 futureCommissionRate
  final double? futureCommissionRate;

  const MSXAddRecommendCodeDialog({
    super.key,
    required this.currentSliderValue,
    this.spotCommissionRate,
    this.futureCommissionRate,
  });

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

  /// 带圆点的说明文案：圆点固定在首行左侧，文案换行后与首行文字左对齐
  Widget _buildTipItem(String text) {
    final style = context.cvColors().textSecond.s14W400;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("· ", style: style),
        Expanded(child: Text(text, style: style)),
      ],
    );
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
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          context.l10n().update_recommend_setting,
                          style: context.cvColors().textFirst.s18W700,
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
                const SizedBox(height: 5),
                // 标题下方的返佣说明：返佣基数与实际返佣计算方式，每条文案超长时自动换行
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTipItem(context
                          .l10n()
                          .update_recommend_setting_base_rate_tips
                          .format([
                        MSXInvitationUtils.formatCommissionRate(
                            widget.spotCommissionRate),
                        MSXInvitationUtils.formatCommissionRate(
                            widget.futureCommissionRate),
                      ])),
                      const SizedBox(height: 4),
                      _buildTipItem(context
                          .l10n()
                          .update_recommend_setting_actual_rebate_tips),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                    child: Container(
                      alignment: Alignment.centerLeft,
                      child: Text(context.l10n().setting_commission_ratio,
                          style: context.cvColors().textFirst.s16W500),
                    )),
                const SizedBox(height: 12),
                Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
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
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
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
                            const SizedBox(width: 4),
                            Text(
                              getSelfRate(_sliderValue),
                              style: context
                                  .font14()
                                  .copyWith(color: context.cvColors().textBrand, fontWeight: MSXUIConstants.fontWeight700),
                            )
                          ],
                        )),
                        Expanded(
                            child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            // 使用 Flexible 替代固定宽度，避免在 BottomSheet 中溢出
                            Flexible(
                                child: Text(
                                  textAlign: TextAlign.right,
                                  context.l10n().friend_rate_proportion.format([""]),
                                  overflow: TextOverflow.ellipsis,
                                  style: context.font14().copyWith(color: context.cvColors().textSecond),
                                )),
                            const SizedBox(width: 4),
                            Text(
                                getSelfRate((1 - _sliderValue)),
                              style: context.cvColors().textBrand.s14W700,
                            )
                          ],
                        ))
                      ],
                    )),
                const SizedBox(height: 40),
                Padding(
                    padding: EdgeInsets.fromLTRB(20, 0, 20, Platform.isAndroid ? 24 : 40),
                    child: Row(
                      children: [
                        Expanded(
                            child: InkWell(
                          onTap: () {
                            Navigator.of(context).pop();
                          },
                          child: Container(
                            height: 52,
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(24), color: context.cvColors().bgSecond),
                            child: Text(
                              context.l10n().cancel,
                              textAlign: TextAlign.center,
                              style: context.cvColors().textFirst.s16W500,
                            ),
                          ),
                        )),
                        const SizedBox(width: 12),
                        Expanded(
                            child: InkWell(
                          onTap: () {
                            _save(context);
                          },
                          child: Container(
                            height: 52,
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration:
                                BoxDecoration(borderRadius: BorderRadius.circular(24), color: context.cvColors().textFirst),
                            child: Text(
                              context.l10n().save,
                              textAlign: TextAlign.center,
                              style: context.cvColors().textInverseMain.s16W500,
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
    return MSXInvitationUtils.formatCommissionRate(value);
    // final invitationCommissionRate = kGlobalRef.read(invitationCommissionRateTextProvider);
    // final rate = invitationCommissionRate.toDouble() * value * 100;
    // return "${rate.toString().toPercentsString(scale: 2, mode: MSXRoundingMode.truncate) ?? "--"}%";
  }

  ///添加新的推荐的接口请求
  void _save(BuildContext context) {
    _invitationRepository.addInviteCode(_sliderValue).then((value) {
      XCMToast.success(context.l10n().success);
      Navigator.of(context).pop({"needRefresh": true});
    }).onError((error, stackTrace) {});
  }
}
