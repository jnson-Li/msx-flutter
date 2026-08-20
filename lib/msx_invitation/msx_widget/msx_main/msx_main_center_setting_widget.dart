import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_biz/msx_user_center/msx_app_share_widget.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:go_router/go_router.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'package:msx/msx_invitation/msx_invitation_provider.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_utils.dart';
import 'package:msx/msx_invitation/msx_widget/msx_main/msx_setting/msx_change_recommend_dialog.dart';
import 'package:msx/msx_invitation/msx_widget/msx_main/msx_invitation_code_dialog.dart';
import 'package:msx/generated/jc_assets.dart';

///更改推荐设置的组件
class MSXMainCenterSettingWidget extends ConsumerStatefulWidget {
  final MSXProfileInfo? profileInfo;
  final VoidCallback callback;
  final Function(bool) isShow;

  const MSXMainCenterSettingWidget({super.key, this.profileInfo, required this.callback, required this.isShow});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_MainCenterSettingWidgetState();
  }
}

class MSX_MainCenterSettingWidgetState extends ConsumerState<MSXMainCenterSettingWidget> {
  @override
  Widget build(BuildContext context) {
    return _settingWidget(context);
  }

  Widget _settingWidget(BuildContext context) {
    bool isDark = MSXAppInfoManager().appInfo?.themeMode == "dark";

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_20),
      width: double.infinity,
      child: Column(
        children: [
          InkWell(
            onTap: () {
              // 如果是合伙人，打开指定的 URL
              if (widget.profileInfo?.isPartner == true) {
                final lang = MSXAppInfoManager().getWebLang();
                final base = MSXLineSwitchManager().h5BaseUrl;
                final url = base.endsWith('/')
                    ? '${base}${lang}/affiliate/console/promotionTools/myInvitCode'
                    : '$base/$lang/affiliate/console/promotionTools/myInvitCode';
                pushToWebView(url: url);
              } else {
                // 普通用户走原来的逻辑
                showSettingDialog(context, () {
                  widget.callback();
                });
              }
            },
            child: Container(
              height: 26,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    context.l10n().invitation_friend,
                    style: context.h10().copyWith(color: context.cvColors().textFirst),
                  ),
                  Expanded(child: Container()),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2.0),
                    child: Text(
                      context.l10n().setting,
                      style: context.h4().copyWith(color: context.cvColors().textSecond),
                    ),
                  ),
                  const SizedBox(width: 5),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2.0),
                    child: SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendSetting)),
                  )
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Container(
            decoration: BoxDecoration(
              color: context.cvColors().bgThird,
              borderRadius: const BorderRadius.all(Radius.circular(12)),
            ),
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: context.cvColors().bgFirst,
                    border: Border.all(color: context.cvColors().borderSubtle, width: 0.5),
                  ),
                  child: Column(
                    children: [
                      // 根据 isPartner 状态显示不同的返佣比例布局
                      if (widget.profileInfo?.isPartner == true) ...[
                        // 合伙人模式：显示现货和合约两行返佣比例
                        _buildPartnerCommissionSection(context),
                      ] else ...[
                        // 普通用户模式：显示原有的单一返佣比例
                        _buildNormalCommissionSection(context),
                      ],
                      const SizedBox(height: 16),
                      MSXCommonDividerLine(),
                      const SizedBox(height: 12),
                      _buildMiddleMainRow(context, context.l10n().referral_code, widget.profileInfo?.inviteCode ?? ""),
                      _buildMiddleMainRow(
                          context, context.l10n().invitation_link_main, _invitationUrlText(true).data ?? ""),
                      const SizedBox(height: 16),
                      VisibilityDetector(
                        onVisibilityChanged: (visibilityInfo) {
                          var visiblePercentage = visibilityInfo.visibleFraction * 100;
                          if (visiblePercentage == 0) {
                            //邀请好友隐藏了
                            widget.isShow(true);
                          } else {
                            //邀请好友显示了
                            widget.isShow(false);
                          }
                        },
                        key: const Key('invitation_friend'),
                        child: Row(
                          children: [
                            Expanded(
                                child: MSXCommonButton(
                                context.l10n().invitation_friend,
                                onTap: () {
                                  showJcAppShareWidget(context);
                                },
                              // child: Container(
                              //   height: 48.0,
                              //   alignment: Alignment.center,
                              //   padding: const EdgeInsets.symmetric(horizontal: 16),
                              //   decoration: BoxDecoration(
                              //       borderRadius: BorderRadius.circular(24), color: context.cvColors().main),
                              //   child: AutoSizeText(
                              //     context.l10n().invitation_friend,
                              //     maxLines: 1,
                              //     textAlign: TextAlign.center,
                              //     overflow: TextOverflow.ellipsis,
                              //     softWrap: true,
                              //     style: TextStyle(
                              //         fontSize: 16,
                              //         color: context.cvColors().textWhite,
                              //         fontWeight: MSXUIConstants.fontWeight600),
                              //   ),
                              // ),
                            )),
                            const SizedBox(width: 10),
                            InkWell(
                                onTap: () {
                                  // myVCode(context, _inviteText().data);
                                  showJcAppShareWidget(context,code: _inviteText().data);
                                },
                                child: Container(
                                  height: 48,
                                  width: 48,
                                  padding: EdgeInsets.all(MSXUIConstants.px_12),
                                  decoration: BoxDecoration(
                                      color: context.cvColors().bgIconBgBlack,
                                      borderRadius: const BorderRadius.all(Radius.circular(24))),
                                  child: SvgPicture.asset(
                                    isDark
                                        ? MsximageAsset.assetSvgMsxInvitationLittleVcodeDark
                                        : MsximageAsset.assetSvgMsxInvitationLittleVcode,
                                    height: 24,
                                  ),
                                )),
                          ],
                        ),
                      )
                    ],
                  ).intoPadding(padding: const EdgeInsets.only(left: 16, right: 16, top: 20, bottom: 16)),
                ),
                InkWell(
                  onTap: () {
                    context.push(MSXRouterManifest.invitationFriendRecordPath);
                  },
                  child: Container(
                    height: 48.0,
                    decoration: BoxDecoration(
                        borderRadius:
                            BorderRadius.only(bottomLeft: Radius.circular(16), bottomRight: Radius.circular(16))),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 16.0, right: 16.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                              child: Text(
                            context.l10n().invitation_records,
                            style: context.font14().copyWith(
                                color: context.cvColors().textSecond, fontWeight: MSXUIConstants.fontWeight400),
                          )),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 2.0),
                            child: SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendSetting)),
                          )
                        ],
                      ),
                    ),
                  ),
                )
              ],
            ),
          ),
        ],
      ).intoPadding(padding: const EdgeInsets.symmetric(vertical: 20)),
    );
  }


  void _showRateTips(bool isSelf) {
    String title = isSelf ? context.l10n().my_commission_rebate_ratio : context.l10n().cash_back_ratio_friends;
    String desc =
        isSelf ? context.l10n().invitation_your_commission_des : context.l10n().invitation_your_friend_commission_des;
    showBasicDialog(
      context: context,
      title: title,
      content: desc,
      positiveText: context.l10n().jc_i_know,
    );
  }

  Container _buildMiddleMainRow(BuildContext context, String textFirst, String textSecond) {
    return Container(
      height: MSXUIConstants.px_44,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(textFirst,
              style: context.font14().copyWith(color: context.cvColors().textSecond, fontWeight: FontWeight.w400)),
          const SizedBox(width: MSXUIConstants.px_16),
          Expanded(
            child: Text(
              textSecond,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              softWrap: false,
              style: context.h8().copyWith(color: context.cvColors().textFirst, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: MSXUIConstants.px_8),
          InkWell(
              onTap: () {
                Clipboard.setData(ClipboardData(text: textSecond));
                XCMToast.success(context.l10n().copy_success);
              },
              child: SvgPicture.asset(
                context.assetNoDark(MsximageAsset.assetSvgMsxInvitationCopyLight),
                width: 16,
                height: 16,
                colorFilter: ColorFilter.mode(
                  context.cvColors().textThird,
                  BlendMode.srcIn,
                ),
              ))
        ],
      ),
    );
  }

  Text _inviteText() {
    return Text(
      widget.profileInfo?.inviteCode ?? "",
      style: context.h8().copyWith(color: context.cvColors().textFirst, fontWeight: FontWeight.w500),
    );
  }

  String _commissionValue(double? value) {
    if (value != null) {
      final invitationCommissionRate = ref.watch(invitationCommissionRateTextProvider);
      final rate = invitationCommissionRate.toDouble() * value * 100;
      return "${rate.toString().toPercentsString(scale: 2, mode: MSXRoundingMode.truncate) ?? "--"}%";
    } else {
      return "--";
    }
  }

  /// 计算合伙人模式的返佣比例
  String _calculatePartnerCommissionRate(double? baseRate) {
    if (baseRate == null) {
      return "--";
    }

    double rate = baseRate * 100;
    
    return "${rate.toString().toPercentsString(scale: 2, mode: MSXRoundingMode.truncate) ?? "--"}%";
  }

  Text _invitationUrlText(bool isMajor) {
    return Text(
      MSXInvitationUtils.getInvitationUrl(_inviteText().data, isMajor: isMajor),
      overflow: TextOverflow.fade,
      softWrap: false,
      style: context.h3().copyWith(
            color: context.cvColors().textFirst,
            fontWeight: FontWeight.w500,
          ),
    );
  }

  /// 构建合伙人模式的返佣比例区域（现货和合约两行）
  Widget _buildPartnerCommissionSection(BuildContext context) {
    return Column(
      children: [
        // 现货返佣比例行
        SizedBox(
          height: 30.0,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _calculatePartnerCommissionRate(
                    widget.profileInfo?.partnerSpotSelfCommissionRate,
                  ),
                  style: context.h1().copyWith(fontSize: 22, fontWeight: MSXUIConstants.fontWeight700),
                ),
              ),
              Expanded(
                child: Text(
                  _calculatePartnerCommissionRate(
                    widget.profileInfo?.partnerSpotInviteeCommissionRate,
                  ),
                  style: context.h1().copyWith(fontSize: 22, fontWeight: MSXUIConstants.fontWeight700),
                ).intoAlign(alignment: Alignment.centerRight),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 20.0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.max,
            children: [
              InkWell(
                onTap: () {
                  _showPartnerRateTips(true, true); // 我的现货返佣比例
                },
                child: Container(
                  decoration: BoxDecoration(
                    border: RDottedLineBorder(
                      dottedLength: 3,
                      dottedSpace: 2,
                      bottom: BorderSide(
                        color: context.cvColors().textThird,
                      ),
                    ),
                  ),
                  child: Text(
                    context.l10n().invitation_my_spot_rate,
                    softWrap: true,
                    style: context.font14().copyWith(color: context.cvColors().textSecond),
                    strutStyle: const StrutStyle(
                      forceStrutHeight: true,
                    ),
                  ),
                ),
              ),
              InkWell(
                onTap: () {
                  _showPartnerRateTips(false, true); // 受邀人现货返佣比例
                },
                child: Container(
                  decoration: BoxDecoration(
                    border: RDottedLineBorder(
                      dottedLength: 3,
                      dottedSpace: 2,
                      bottom: BorderSide(
                        color: context.cvColors().textThird,
                      ),
                    ),
                  ),
                  child: Text(
                    context.l10n().invitation_other_spot_rate,
                    textAlign: TextAlign.end,
                    softWrap: true,
                    style: context.font14().copyWith(
                      color: context.cvColors().textSecond,
                    ),
                    strutStyle: const StrutStyle(
                      forceStrutHeight: true,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // 合约返佣比例行
        SizedBox(
          height: 30.0,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _calculatePartnerCommissionRate(
                    widget.profileInfo?.partnerFutureSelfCommissionRate,
                  ),
                  style: context.h1().copyWith(fontSize: 22, fontWeight: MSXUIConstants.fontWeight700),
                ),
              ),
              Expanded(
                child: Text(
                  _calculatePartnerCommissionRate(
                    widget.profileInfo?.partnerFutureInviteeCommissionRate,
                  ),
                  style: context.h1().copyWith(fontSize: 22, fontWeight: MSXUIConstants.fontWeight700),
                ).intoAlign(alignment: Alignment.centerRight),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 20.0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.max,
            children: [
              InkWell(
                onTap: () {
                  _showPartnerRateTips(true, false); // 我的合约返佣比例
                },
                child: Container(
                  decoration: BoxDecoration(
                    border: RDottedLineBorder(
                      dottedLength: 3,
                      dottedSpace: 2,
                      bottom: BorderSide(
                        color: context.cvColors().textThird,
                      ),
                    ),
                  ),
                  child: Text(
                    context.l10n().invitation_my_future_rate,
                    softWrap: true,
                    style: context.font14().copyWith(color: context.cvColors().textSecond),
                    strutStyle: const StrutStyle(
                      forceStrutHeight: true,
                    ),
                  ),
                ),
              ),
              InkWell(
                onTap: () {
                  _showPartnerRateTips(false, false); // 受邀人合约返佣比例
                },
                child: Container(
                  decoration: BoxDecoration(
                    border: RDottedLineBorder(
                      dottedLength: 3,
                      dottedSpace: 2,
                      bottom: BorderSide(
                        color: context.cvColors().textThird,
                      ),
                    ),
                  ),
                  child: Text(
                    context.l10n().invitation_other_future_rate,
                    textAlign: TextAlign.end,
                    softWrap: true,
                    style: context.font14().copyWith(
                      color: context.cvColors().textSecond,
                    ),
                    strutStyle: const StrutStyle(
                      forceStrutHeight: true,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 构建普通用户模式的返佣比例区域（原有逻辑）
  Widget _buildNormalCommissionSection(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 30.0,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _commissionValue(widget.profileInfo?.selfCommissionRate),
                  style: context.h1().copyWith(fontSize: 22, fontWeight: MSXUIConstants.fontWeight700),
                ),
              ),
              Expanded(
                child: Text(
                  _commissionValue(widget.profileInfo?.inviteeCommissionRate),
                  style: context.h1().copyWith(fontSize: 22, fontWeight: MSXUIConstants.fontWeight700),
                ).intoAlign(alignment: Alignment.centerRight),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 20.0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Flexible(
                child: InkWell(
                  onTap: () {
                    _showRateTips(true);
                  },
                  child: Container(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.4 - 8,
                    ),
                    padding: const EdgeInsets.only(bottom: 2),
                    child: IntrinsicWidth(
                      child: Container(
                        decoration: BoxDecoration(
                          border: RDottedLineBorder(
                            dottedLength: 3,
                            dottedSpace: 2,
                            bottom: BorderSide(
                              color: context.cvColors().textThird,
                            ),
                          ),
                        ),
                        child: Text(
                          context.l10n().my_commission_rebate_ratio,
                          style: context.font14().copyWith(color: context.cvColors().textSecond),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              Flexible(
                child: InkWell(
                  onTap: () {
                    _showRateTips(false);
                  },
                  child: Container(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.4 - 8,
                    ),
                    padding: const EdgeInsets.only(bottom: 2),
                    child: IntrinsicWidth(
                      child: Container(
                        decoration: BoxDecoration(
                          border: RDottedLineBorder(
                            dottedLength: 3,
                            dottedSpace: 2,
                            bottom: BorderSide(
                              color: context.cvColors().textThird,
                            ),
                          ),
                        ),
                        child: Text(
                          context.l10n().cash_back_ratio_friends,
                          style: context.font14().copyWith(
                            color: context.cvColors().textSecond,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          )
        ),
      ],
    );
  }

  /// 显示合伙人返佣比例提示
  void _showPartnerRateTips(bool isSelf, bool isSpot) {
    String title = "";
    String desc = "";
    
    if (isSelf && isSpot) {
      title = context.l10n().invitation_my_spot_rate;
      desc = context.l10n().invitation_my_spot_rate_tips;
    } else if (!isSelf && isSpot) {
      title = context.l10n().invitation_other_spot_rate;
      desc = context.l10n().invitation_other_spot_rate_tips;
    } else if (isSelf && !isSpot) {
      title = context.l10n().invitation_my_future_rate;
      desc = context.l10n().invitation_my_future_rate_tips;
    } else {
      title = context.l10n().invitation_other_future_rate;
      desc = context.l10n().invitation_other_future_rate_tips;
    }
    
    showBasicDialog(
      context: context,
      title: title,
      content: desc,
      positiveText: context.l10n().jc_i_know,
    );
  }
}
