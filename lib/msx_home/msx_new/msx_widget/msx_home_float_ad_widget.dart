import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_ad_service.dart';

/// 首页浮窗广告组件
class MSXHomeFloatAdWidget extends StatelessWidget {
  const MSXHomeFloatAdWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<MSXHomeAdService>(
      builder: (adService) {
        // 如果广告被隐藏或没有广告，则不显示
        if (adService.isHideFloatAd.value || adService.floatAd.value == null) {
          return const SizedBox.shrink();
        }

        final ad = adService.floatAd.value!;
        
        return Positioned(
          right: 16,
          bottom: 100, // 避免遮挡底部导航
          child: GestureDetector(
            onTap: () => _onAdTap(context, ad),
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: MSXJCNetWorkImage(
                  ad.imgFormatUrl ?? '',
                  fit: BoxFit.cover,
                  placeholderWidget: Container(
                    color: context.cvColors().bgSecond,
                    child: Icon(
                      Icons.image,
                      color: context.cvColors().textThird,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// 广告点击处理
  void _onAdTap(BuildContext context, MSXHomeAppFloatAd ad) {
    try {
      // 处理广告点击逻辑
      if (ad.link != null && ad.link!.isNotEmpty) {
        // 跳转到广告链接
        pushToWebView(url: ad.link!);
      }
      
      // 记录广告点击事件
      // 这里可以添加广告点击统计
      
    } catch (e) {
    }
  }
}
