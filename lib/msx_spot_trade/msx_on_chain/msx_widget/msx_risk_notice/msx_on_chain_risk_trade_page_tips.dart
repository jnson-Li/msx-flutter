import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';


/// OnChain交易页面顶部风险提醒tips组件
class MSXOnChainRiskTradePageTips extends StatelessWidget {
  const MSXOnChainRiskTradePageTips({
    super.key,
    required this.contentColor,
    required this.content,
    required this.closeCallback,
  });

  /// tips展示颜色
  final Color contentColor;

  /// tips提醒内容
  final String content;

  /// 关闭按钮事件回调，显示、关闭逻辑交给业务层
  final VoidCallback closeCallback;

  @override
  Widget build(BuildContext context) {
    if (content.isEmpty) {
      return const SizedBox.shrink();
    }
    return _getBody(context);
  }

  Widget _getBody(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: contentColor.withValues(alpha: 0.1),
        borderRadius: const BorderRadius.all(Radius.circular(6)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SvgPicture.asset(
            context.assetNoDark(MsximageAsset.assetSvgMsxIconsCommonWarningIcon),
            width: 16,
            height: 16,
            colorFilter: ColorFilter.mode(
              contentColor,
              BlendMode.srcIn,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              content,
              style: contentColor.s12W400,
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: () => closeCallback.call(),
            child: SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxIconsClose, noDark: true),
              width: 16,
              height: 16,
              colorFilter: ColorFilter.mode(
                context.cvColors().textFirst,
                BlendMode.srcIn,
              ),
            ),
          )
        ],
      ),
    );
  }
}
