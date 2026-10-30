import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

/// 个人中心顶部快捷入口卡片区域：并列展示福利中心与邀请好友两张等高卡片（已移除 XCard 入口）
class MSXPersonalCenterHeaderCards extends StatelessWidget {
  const MSXPersonalCenterHeaderCards({
    super.key,
    required this.onTapRewardsHub,
    required this.onTapInvitation,
  });

  final VoidCallback onTapRewardsHub;
  final VoidCallback onTapInvitation;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      // 入口卡片区域：两张卡片等分宽度，IntrinsicHeight + stretch 保证两张卡片等高
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeadItem(
              context: context,
              title: context.l10n().welfare_center_title,
              icon: Image.asset(
                context.asset(MsximageAsset.assetPngMsxCvRewardsCenter),
                width: 66,
                height: 66,
              ),
              onTap: onTapRewardsHub,
            ),
            const SizedBox(width: 15),
            _buildHeadItem(
              context: context,
              title: context.l10n().invitation_friend,
              icon: Image.asset(
                context.asset(
                  MsximageAsset.assetPngMsxCvInviteFriend,
                  noDark: true,
                ),
                width: 66,
                height: 66,
              ),
              onTap: onTapInvitation,
            ),
          ],
        ),
      ),
    );
  }

  /// 个人中心顶部单张入口卡片：左侧标题、右侧图标
  ///
  /// 标题使用 Expanded 受剩余宽度约束，长文案最多两行后省略，避免横向溢出；
  /// 背景放在 Material 上并裁剪圆角，保证点击水波纹可见且不超出卡片。
  Widget _buildHeadItem({
    required BuildContext context,
    required String title,
    required Widget icon,
    VoidCallback? onTap,
  }) {
    return Expanded(
      child: Material(
        color: context.cvColors().bgSecond,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.only(left: MSXUIConstants.px_16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.cvColors().textFirst.s15W500,
                  ),
                ),
                const SizedBox(width: 18),
                icon,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
