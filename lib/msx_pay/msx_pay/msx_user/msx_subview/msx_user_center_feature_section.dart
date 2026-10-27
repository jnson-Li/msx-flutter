import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'package:msx/msx_pay/msx_pay/msx_user/msx_model/msx_user_center_feature_item.dart';

/// 用户中心功能区域组件
class MSXUserCenterFeatureSection extends StatelessWidget {
  final String title;
  final List<MSXUserCenterFeatureItem> features;
  final Function(MSXUserCenterFeatureItem item) onFeatureTap;

  const MSXUserCenterFeatureSection({
    super.key,
    required this.title,
    required this.features,
    required this.onFeatureTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 标题
          Padding(
            padding: const EdgeInsets.only(left: MSXUIConstants.px_12),
            child: Text(
              title,
              style: context.cvColors().textFirst.s16W500,
            ),
          ),
          // 功能网格（4列布局）
          _buildFeatureGrid(context),
        ],
      ),
    );
  }

  Widget _buildFeatureGrid(BuildContext context) {
    return GridView.builder(
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: 8.0,
        childAspectRatio: 1.0,
      ),
      itemCount: features.length,
      itemBuilder: (context, index) {
        final item = features[index];
        return _buildFeatureItem(context, item);
      },
    );
  }

  Widget _buildFeatureItem(BuildContext context, MSXUserCenterFeatureItem item) {
    final double screenWidth = MediaQuery.of(context).size.width;
    return Container(
      child: InkWell(
        onTap: () => onFeatureTap(item),
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // 图标
                  SvgPicture.asset(
                    context.asset(item.iconPath),
                    width: 28,
                    height: 28,
                  ),
                  const SizedBox(height: 4),
                  // 文字
                  Text(
                    item.i18nNameBuilder?.call(context) ?? item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: context.cvColors().textFirst.s12W400,
                  ),
                ],
              ),
            ),
            if (item.badge != null)
              Positioned(
                  right: 0,
                  child: Container(
                        width: screenWidth * 0.25 - 20,
                        alignment: Alignment.centerRight,
                        child: item.badge,
                      ) ??
                      const SizedBox())
          ],
        ),
      ),
    );
  }
}
