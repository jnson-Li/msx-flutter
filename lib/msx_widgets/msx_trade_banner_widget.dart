import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_untils/msx_trade_page_banner_utils.dart';
import 'package:msx/msx_widgets/msx_image.dart';

typedef BannerClickCallback = void Function(MSXHomeBannerModel banner);


class MSXTradeBannerWidget extends StatefulWidget {
  const MSXTradeBannerWidget({
    super.key,
    required this.items,
    required this.trailingClose,
    required this.onBannerClick,
    this.bottomMargin,
    this.topMargin
  });

  final List<MSXHomeBannerModel> items;
  final VoidCallback trailingClose; // 右上角关闭
  final BannerClickCallback onBannerClick; // banner点击
  final double? bottomMargin;
  final double? topMargin;

  @override
  State<MSXTradeBannerWidget> createState() => MSX_TradeBannerWidgetState();
}

class MSX_TradeBannerWidgetState extends State<MSXTradeBannerWidget> {
  final CarouselSliderController _controller = CarouselSliderController();

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();

    return Container(
      height: 88,
      margin: EdgeInsets.only(left: 16, top: widget.topMargin ?? 8, right: 16, bottom: widget.bottomMargin ?? 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        border: Border.all(color: context.cvColors().borderSubtle),
      ),
      child: Stack(
        children: [
          CarouselSlider.builder(
            carouselController: _controller,
            itemCount: widget.items.length,
            itemBuilder: (context, index, real) {
              final item = widget.items[index];
              return _buildCard(context, item, index,);
            },
            options: CarouselOptions(
              height: 88,
              viewportFraction: 1.0,
              enableInfiniteScroll: widget.items.length > 1,
              autoPlay: widget.items.length > 1,
              autoPlayInterval: Duration(seconds: 5),
              pauseAutoPlayOnTouch: true,
            ),
          ),

          Positioned(
            top: 0,
            right: 0,
            width: 24,
            height: 20,
            child: GestureDetector(
              onTap: () {
                widget.trailingClose.call();
              },
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.only(topRight: Radius.circular(12),
                    bottomLeft: Radius.circular(12),),
                  color: context.cvColors().bgSecond
                ),
                alignment: Alignment.center,
                child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxIconsClose, noDark: true),
                  width: 16,
                  height: 16,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textThird, BlendMode.srcIn),
                ),
              ),
            ),
          ),

        ],
      ),
    );
  }

  Widget _buildCard(BuildContext context, MSXHomeBannerModel item, int index,) {
    return InkWell(
      onTap: () {
        if (item.isNeedLogin == 1 && !MSXUserInfoManager().isLogin()) {
          pushToLogin();
        } else {
          widget.onBannerClick.call(item);
          pushTo(context, uri: item.link);
        }
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        padding: EdgeInsets.only(right: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // 左侧文本
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.subTitle ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context
                          .cvColors()
                          .textFirst
                          .s12W600,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.content ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context
                          .cvColors()
                          .textSecond
                          .s12W400,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            // 右侧图标/插画
            Container(
              width: 56,
              height: 56,
              child: MSXJCNetWorkImage(
                (MSXAppInfoManager().isDark() ? item.nightBannerWide : item.dayBannerWid) ?? '' ,
                fit: BoxFit.fill,
                placeholderWidget: Container(
                  color: context.cvColors().bgIconBg,
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}


