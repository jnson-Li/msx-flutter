import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

class MSXRankingListShimmer extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // 外层榜单已经有 16 的水平内边距。这里再垫一层会让骨条相对表头整体内缩。
    return Column(
      children: [
        const SizedBox(height: 10),
        shimmerItem(context),
        const SizedBox(height: 30),
        shimmerItem(context),
        const SizedBox(height: 30),
        shimmerItem(context),
        const SizedBox(height: 30),
        shimmerItem(context),
        const SizedBox(height: 30),
        shimmerItem(context),
        const SizedBox(height: 30),
        shimmerItem(context),
        const SizedBox(height: 30),
        shimmerItem(context),
        const SizedBox(height: 30),
        shimmerItem(context),
      ],
    );
  }

  /// 三列和表头同一套几何：名称贴左，最新价贴在中间列右缘，涨跌幅贴在 76 宽列的右缘。
  Widget shimmerItem(BuildContext context) {
    // 底色跟首页背景走。亮色 bgSecondTwo 是白色，容器融进页面，只露出文字骨条；
    // 暗色 bgSecondTwo 是 gray12，会把容器涂成实心块。
    final boneBackground = context.cvColors().whiteBlack;
    return SizedBox(
      height: 28,
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                _bone(context, boneBackground, '******'),
                const Spacer(),
                _bone(context, boneBackground, '*****'),
              ],
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(
            width: 76,
            child: Align(
              alignment: Alignment.centerRight,
              child: _bone(context, boneBackground, '****'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bone(BuildContext context, Color background, String placeholder) {
    return Text(
      placeholder,
      maxLines: 1,
      style: context.cvColors().textFirst.s16W500,
    ).intoShimmer(context, bgColor: background);
  }
}
