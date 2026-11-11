import 'package:flutter/services.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_biz/msx_user_center/msx_app_share_widget.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_utils.dart';
import 'package:msx/msx_invitation/msx_widget/msx_main/msx_setting/msx_change_recommend_dialog.dart';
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

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_20),
      width: double.infinity,
      child: Column(
        children: [
          InkWell(
            onTap: () {
              // // 如果是合伙人，打开指定的 URL
              // if (widget.profileInfo?.isPartner == true) {
              //   final lang = MSXAppInfoManager().getWebLang();
              //   final base = MSXLineSwitchManager().h5BaseUrl;
              //   final url = base.endsWith('/')
              //       ? '${base}${lang}/affiliate/console/promotionTools/myInvitCode'
              //       : '$base/$lang/affiliate/console/promotionTools/myInvitCode';
              //   pushToWebView(url: url);
              // } else {
              //   // 普通用户走原来的逻辑
              //   showSettingDialog(context, () {
              //     widget.callback();
              //   });
              // }
              // 普通用户走原来的逻辑；传入返佣信息，供新建方案弹窗展示现货/合约返佣基数
              showSettingDialog(context, () {
                widget.callback();
              }, profileInfo: widget.profileInfo);
            },
            child: Container(
              height: 26,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    context.l10n().invitation_friend,
                    style: context.cvColors().textFirst.s20W600,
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
              color: context.cvColors().bgSecond,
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
                      // 返佣比例区域：合伙人与普通用户统一展示合约、现货两行（我的/好友）
                      _buildCommissionSection(context),
                      const SizedBox(height: 16),
                      const MSXCommonDividerLine(),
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
                                child: MSXRoundedButton(
                                context.l10n().invitation_friend,
                                borderRadius: 24,
                                onPressed: () {
                                  showJcAppShareWidget(context);
                                },
                            )),
                            const SizedBox(width: 10),
                            InkWell(
                                onTap: () {
                                  showJcAppShareWidget(context,code: _inviteText().data);
                                },
                                child: Container(
                                  height: 48,
                                  width: 48,
                                  padding: const EdgeInsets.all(MSXUIConstants.px_12),
                                  decoration: BoxDecoration(
                                      // color: context.cvColors().bgIconBgBlack,
                                      border: Border.all(color: context.cvColors().borderSubtle, width: 0.5),
                                      borderRadius: const BorderRadius.all(Radius.circular(24))),
                                  child: SvgPicture.asset(
                                    context.asset(MsximageAsset.assetSvgMsxInvitationLittleVcode,noDark: true),
                                    width: 20,
                                    height: 20,
                                    colorFilter: ColorFilter.mode(
                                    context.cvColors().textFirst, BlendMode.srcIn)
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
                    decoration: const BoxDecoration(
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

  /// 返佣比例区域：上方合约、下方现货，每行左侧为我的返佣、右侧为好友返佣。
  /// 取值规则见 [MSXProfileInfo.displayFutureSelfRate] 等 getter，接口缺失时显示 "--"。
  Widget _buildCommissionSection(BuildContext context) {
    final info = widget.profileInfo;
    return Column(
      children: [
        _buildRateRow(
          context,
          selfRate: info?.displayFutureSelfRate,
          inviteeRate: info?.displayFutureInviteeRate,
          selfLabel: context.l10n().invitation_rate_my_future,
          inviteeLabel: context.l10n().invitation_rate_friend_future,
          isSpot: false,
        ),
        const SizedBox(height: 16),
        _buildRateRow(
          context,
          selfRate: info?.displaySpotSelfRate,
          inviteeRate: info?.displaySpotInviteeRate,
          selfLabel: context.l10n().invitation_rate_my_spot,
          inviteeLabel: context.l10n().invitation_rate_friend_spot,
          isSpot: true,
        ),
      ],
    );
  }

  /// 单个产品的返佣比例行：左右两列等分，左列左对齐展示我的比例，右列右对齐展示好友比例
  Widget _buildRateRow(
    BuildContext context, {
    required num? selfRate,
    required num? inviteeRate,
    required String selfLabel,
    required String inviteeLabel,
    required bool isSpot,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _buildRateCell(
            context,
            rate: selfRate,
            label: selfLabel,
            alignEnd: false,
            onTap: () => _showPartnerRateTips(true, isSpot),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildRateCell(
            context,
            rate: inviteeRate,
            label: inviteeLabel,
            alignEnd: true,
            onTap: () => _showPartnerRateTips(false, isSpot),
          ),
        ),
      ],
    );
  }

  /// 比例单元：上方百分比数值，下方带虚线下划线的说明文案，点击文案弹出计算说明
  Widget _buildRateCell(
    BuildContext context, {
    required num? rate,
    required String label,
    required bool alignEnd,
    required VoidCallback onTap,
  }) {
    return Column(
      crossAxisAlignment: alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          MSXInvitationUtils.formatCommissionRate(rate),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.h1().copyWith(fontSize: 22, fontWeight: MSXUIConstants.fontWeight700),
        ),
        const SizedBox(height: 4),
        InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.only(bottom: 2),
            decoration: BoxDecoration(
              border: RDottedLineBorder(
                dottedLength: 3,
                dottedSpace: 2,
                bottom: BorderSide(color: context.cvColors().textThird),
              ),
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: alignEnd ? TextAlign.end : TextAlign.start,
              style: context.font14().copyWith(color: context.cvColors().textSecond),
            ),
          ),
        ),
      ],
    );
  }

  /// 显示返佣比例计算说明（按我的/好友、现货/合约区分）
  void _showPartnerRateTips(bool isSelf, bool isSpot) {
    String title = "";
    String desc = "";
    
    if (isSelf && isSpot) {
      title = context.l10n().invitation_rate_my_spot;
      desc = context.l10n().invitation_my_spot_rate_tips;
    } else if (!isSelf && isSpot) {
      title = context.l10n().invitation_rate_friend_spot;
      desc = context.l10n().invitation_other_spot_rate_tips;
    } else if (isSelf && !isSpot) {
      title = context.l10n().invitation_rate_my_future;
      desc = context.l10n().invitation_my_future_rate_tips;
    } else {
      title = context.l10n().invitation_rate_friend_future;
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
