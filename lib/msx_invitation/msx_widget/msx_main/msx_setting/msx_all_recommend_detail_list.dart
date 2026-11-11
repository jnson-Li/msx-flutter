import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_widget/msx_main/msx_setting/msx_friend_list_dialog.dart';

import 'package:msx/msx_apis/msx_invitation/msx_invitation_repository.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_utils.dart';
import 'package:msx/msx_invitation/msx_widget/msx_main/msx_setting/msx_edit_remark_dialog.dart';
import 'package:msx/generated/jc_assets.dart';

///邀请码列表组件
class MSXAllRecommendDetailList extends StatelessWidget {
  final List<MSXInviteCodeListItemModel?> list;

  final VoidCallback callback;

  /// 合伙人/渠道读取 partner* 实际返佣率，普通用户读取份额字段
  final bool isPartner;

  final MSXInvitationRepository _invitationRepository;

  /// [repository] 仅用于测试注入，默认使用真实仓库
  MSXAllRecommendDetailList(
      {super.key, required this.list, required this.callback, this.isPartner = false, MSXInvitationRepository? repository})
      : _invitationRepository = repository ?? MSXInvitationRepository();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: list.length,
        itemBuilder: _itemBuilder);
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    final value = list[index];
    bool isDark = MSXAppInfoManager().appInfo?.themeMode == "dark";

    final isDefault = value?.isDefault == true;

    // 邀请码卡片：默认卡片使用深色描边并在右上角显示选中角标，其余卡片使用浅色描边
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: isDefault
                    ? context.cvColors().textFirst
                    : context.cvColors().borderDefault,
                width: 1)),
        child: Stack(children: [
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 16),
            child: _buildCardContent(context, value, isDark),
          ),
          if (isDefault)
            Positioned(
              top: 0,
              right: 0,
              child: _buildDefaultCorner(context),
            ),
        ]),
      ),
    );
  }

  /// 默认邀请码右上角选中角标：贴合卡片右上圆角，左下角做圆角过渡
  Widget _buildDefaultCorner(BuildContext context) {
    return Container(
      width: 16,
      height: 16,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.cvColors().textFirst,
        borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(6)),
      ),
      child:Icon(
        Icons.check,
        size: 14,
        color: context.cvColors().textInverseMain,
      ),
    );
  }

  /// 卡片内容：邀请码标题行、返佣比例、邀请链接、备注和邀请数量
  Widget _buildCardContent(
      BuildContext context, MSXInviteCodeListItemModel? value, bool isDark) {
    return Column(children: [
      const SizedBox(
        height: 16,
      ),
      SizedBox(
        height: 20,
        child: Stack(
          alignment: AlignmentDirectional.centerStart,
          children: [
            Row(
              children: [
                Text(value?.inviteCode ?? "--",
                    style: context
                        .font16()
                        .copyWith(fontWeight: MSXUIConstants.fontWeight500)),
                const SizedBox(
                  width: 4,
                ),
                InkWell(
                  onTap: () {
                    Clipboard.setData(
                        ClipboardData(text: value?.inviteCode ?? ""));
                    XCMToast.success(context.l10n().copy_success);
                  },
                  child: SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxInvitationCopyLight),
                    width: 12,
                    height: 12,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textFirst, BlendMode.srcIn),
                  ),
                ),
              ],
            ),
            Positioned(
              right: 0,
              child:
                  _getDoWidget(context, value?.isDefault ?? false, value?.id),
            )
          ],
        ),
      ),
      const SizedBox(
        height: 12,
      ),
      // 返佣比例：我的、好友各一行，数值按「合约/现货」展示
      _buildRateRow(
        context,
        context.l10n().invitation_plan_my_rebate_future_spot,
        value?.getSelfFutureSpotRateText(isPartner: isPartner) ?? "--/--",
      ),
      const SizedBox(
        height: 12,
      ),
      _buildRateRow(
        context,
        context.l10n().invitation_plan_friend_rebate_future_spot,
        value?.getFriendFutureSpotRateText(isPartner: isPartner) ?? "--/--",
      ),
      const SizedBox(
        height: 12,
      ),
      SizedBox(
        height: 20,
        child: Row(
          children: [
            Text(
              context.l10n().invitation_link_main,
              style: context.cvColors().textSecond.s14W400,
            ),
            const SizedBox(width: 20),
            Expanded(
                child: Text(
              overflow: TextOverflow.ellipsis,
              softWrap: false,
              _getRecommendStr(value?.inviteCode, isMajor: true),
              style: context.cvColors().textThird.s14W400,
              textAlign: TextAlign.right,
            )),
            InkWell(
                onTap: () {
                  //复制推荐链接
                  Clipboard.setData(ClipboardData(
                      text:
                          _getRecommendStr(value?.inviteCode, isMajor: true)));
                  XCMToast.success(context.l10n().copy_success);
                },
                child: Padding(
                  padding:
                      const EdgeInsets.only(top: 4.0, left: 8.0, bottom: 4.0),
                  child: SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxInvitationCopyLight),
                    width: 12,
                    height: 12,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textFirst, BlendMode.srcIn),
                  ),
                )),
          ],
        ),
      ),
      const SizedBox(
        height: 12,
      ),
      SizedBox(
        height: 20,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              context.l10n().remark,
              style: context.cvColors().textSecond.s14W400,
            ),
            Expanded(
                child: Text(
              value?.remark ?? "",
              style: context.cvColors().textFirst.s14W500,
              textAlign: TextAlign.right,
            )),
            InkWell(
              onTap: () {
                // 设置备注
                showEditRemarkDialog(context, value?.remark ?? "", value?.id)
                    .then((value) {
                  // 点关闭或下滑收起时返回 null，只有保存成功才刷新
                  if (value is Map && value["needRefresh"] == true) {
                    callback();
                  }
                });
              },
              child: Padding(
                padding:
                    const EdgeInsets.only(top: 4.0, left: 8.0, bottom: 4.0),
                child: SvgPicture.asset(
                  context.asset(
                      MsximageAsset.assetSvgMsxInvitationInviteRemarkEdit),
                  height: 12,
                  width: 12,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textFirst, BlendMode.srcIn),
                ),
              ),
            )
          ],
        ),
      ),
      const SizedBox(
        height: 12,
      ),
      SizedBox(
        height: 20,
        child: Row(
          children: [
            Text(
              context.l10n().invitation_num,
              style: context.cvColors().textSecond.s14W400,
            ),
            Expanded(
                child: Text(
              value?.inviteNum.toString() ?? "0",
              style: context.cvColors().textFirst.s14W500,
              textAlign: TextAlign.right,
            )),
            InkWell(
              onTap: () {
                //查看邀请人的列表
                showFriendDialog(context, value?.inviteCode);
              },
              child: Padding(
                padding:
                    const EdgeInsets.only(top: 4.0, left: 8.0, bottom: 4.0),
                child: SvgPicture.asset(
                  context.asset(
                      MsximageAsset.assetSvgMsxInvitationInviteFriendsIcon),
                  height: 12,
                  width: 12,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textFirst, BlendMode.srcIn),
                ),
              ),
            )
          ],
        ),
      ),
      const SizedBox(
        height: 16,
      ),
    ]);
  }

  /// 比例行：左侧说明文案（过长省略），右侧「合约/现货」比例
  Widget _buildRateRow(BuildContext context, String label, String rate) {
    return SizedBox(
      height: 20,
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.cvColors().textSecond.s14W400,
            ),
          ),
          const SizedBox(width: 12),
          Text(rate, style: context.cvColors().textFirst.s14W500),
        ],
      ),
    );
  }

  String _getRecommendStr(String? code, {required bool isMajor}) {
    return MSXInvitationUtils.getInvitationUrl(code, isMajor: isMajor);
  }

  /// 设为默认：成功后通知外层刷新列表与邀请卡片（默认邀请码决定卡片展示的比例）。
  /// 失败提示由请求层统一弹出，这里记录上下文；弹窗已关闭时不再提示。
  void setDefault(BuildContext context, num? id) {
    if (id == null) return;
    _invitationRepository.setDefault(id).then((value) {
      if (!context.mounted) return;
      XCMToast.success(context.l10n().success);
      callback();
    }).onError((error, stackTrace) {
      debugPrint("设为默认邀请码失败 errorType=${error.runtimeType}");
    });
  }

  Widget _getDoWidget(BuildContext context, bool isDefault, num? id) {
    return InkWell(
      onTap: isDefault
          ? null
          : () {
              setDefault(context, id);
            },
      child: Container(
        // height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            color: isDefault
                ? context.cvColors().main
                : context.cvColors().inputBackground,
            borderRadius: const BorderRadius.all(Radius.circular(3))),
        child: Padding(
          padding:
              const EdgeInsets.only(left: 8, right: 8, top: 3, bottom: 3),
          child: isDefault
              ? Text(
                  context.l10n().default_text,
                  style: context.cvColors().colorBlack.s12W500,
                )
              : Text(
                  context.l10n().set_default,
                  style: context.cvColors().textFirst.s12W500,
                ),
        ),
      ),
    );
  }
}
