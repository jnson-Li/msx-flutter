import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_new_coin_mine_type.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_new_coin_mine_header.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_widgets/msx_image.dart';

import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_tag_icon_widget.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCCloudPowerHeaderWidget extends ConsumerStatefulWidget {
  const MSXJCCloudPowerHeaderWidget({
    super.key,
    this.isHot = false,
    required this.title,
    this.iconPath,
    required this.items,
    required this.financeProductStatus,
    this.iconPaths,
  });

  //
  final String? title;
  //
  final String? iconPath;
  //
  final bool isHot;
  //
  final List<MSXJCNewCoinMineHeaderModel> items;
  //
  final MSXJCNewCoinMineType financeProductStatus;
  // 多种收益币种头像
  final List<String>? iconPaths;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCCloudPowerHeaderWidgetState();
  }
}

class MSX_JCCloudPowerHeaderWidgetState extends ConsumerState<MSXJCCloudPowerHeaderWidget> {
  //
  final double _iconSize = 36;

  @override
  Widget build(BuildContext context) {
    return _titleWidget();
  }

  Widget _titleWidget() {
    List<Widget> nextRowchildren = [];
    for (var index = 0; index < widget.items.length; index++) {
      MSXJCNewCoinMineHeaderModel model = widget.items[index];
      nextRowchildren.add(
          InkWell(
            onTap: () {
              pushToWebView(url: model.url);
            },
            child: iconTitleWidget(
              context: context,
              title: model.siteType?.title(context) ?? "",
              path: model.siteType?.icon ?? "",
              left: index == 0 ? 0 : 16,
            ),
          )
      );
    }
    MSXFinanceTagIconType? tagType;
    switch (widget.financeProductStatus) {
      case MSXJCNewCoinMineType.WARMING: tagType = MSXFinanceTagIconType.warming_r; break;
      case MSXJCNewCoinMineType.CLOSED: tagType = MSXFinanceTagIconType.closed_r; break;
      case MSXJCNewCoinMineType.SUBSCRIBING: tagType = MSXFinanceTagIconType.subscribing_r; break;
      case MSXJCNewCoinMineType.PENDING: tagType = MSXFinanceTagIconType.pending_r; break;
      case MSXJCNewCoinMineType.ONGOING: tagType = MSXFinanceTagIconType.ongoing_r; break;
      default: break;
    }
    MSXFinanceTagIconWidget? tagIcon;
    if (tagType != null) {
      tagIcon = MSXFinanceTagIconWidget(type: tagType);
    }
    final List<Widget> sizedBoxChildren = <Widget>[];
    final iconPaths = widget.iconPaths ?? [];
    if (iconPaths.isNotEmpty) {
      sizedBoxChildren.add(
          _twoIconPathWidget()
      );
    } else {
      sizedBoxChildren.add(
          _oneIconPathWidget(iconPath: widget.iconPath)
      );
    }
    if (sizedBoxChildren.isNotEmpty) {
      sizedBoxChildren.add(
        const SizedBox(width: 8,),
      );
    }
    sizedBoxChildren.add(
        _titleHeaderWidget(nextRowchildren: nextRowchildren)
    );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        SizedBox(
          width: double.infinity,
          height: 36,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: sizedBoxChildren,
          ),
        ),
        Positioned(
            top: 0,
            right: -20,
            child: tagIcon ?? MSXJCNewCoinMineTypeView(
              financeProductStatus: widget.financeProductStatus,
            ),
          ),
      ],
    );
  }

  Widget _titleHeaderWidget({
    required List<Widget> nextRowchildren
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              height: 20,
              alignment: Alignment.bottomCenter,
              child: Text(
                  widget.title ?? "",
                  textAlign: TextAlign.center,
                  style: context.h2().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: FontWeight.w700,
                    height: 1,
                  ),
                  strutStyle: const StrutStyle(
                    forceStrutHeight: true,
                  )
              ),
            ),
            if (widget.isHot == true)
              SizedBox(
                height: 20,
                child: getSvgPicture(
                  context: context,
                  imagePath: MsximageAsset.assetSvgMsxFinanceHot,
                  size: 20,
                ),
              )
            else
              const SizedBox(),
          ],
        ),
        Container(
          height: 16,
          alignment: Alignment.bottomLeft,
          margin: const EdgeInsets.only(right: 7),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: nextRowchildren,
          ),
        ),
      ],
    );
  }

  // 单个币种图标
  Widget _oneIconPathWidget({
    required String? iconPath
  }) {
    return Container(
      width: _iconSize,
      height: _iconSize,
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: BorderRadius.circular(36),
      ),
      child: MSXJCNetWorkImage(
        iconPath ?? "",
        isCircle: true,
        fit: BoxFit.fill
        // placeholderWidget: SvgPicture.asset(
        //     MsximageAsset.assetSvgMsxFinanceIconCoin
        // ),
      ),
    );
  }

  Widget _twoIconPathWidget() {
    final iconPaths = widget.iconPaths ?? [];
    List<Widget> childrens = [];
    double width = 0;
    for (int index = 0; index < iconPaths.length; index++) {
      final iconPath = iconPaths[index];
      if (index == 0) {
        childrens.add(
          _oneIconPathWidget(iconPath: iconPath)
        );
        width += _iconSize;
      } else {
        final left = 24 * index;
        childrens.add(
          Positioned(
            left: left.toDouble(),
            child: _oneIconPathWidget(iconPath: iconPath),
          )
        );
        width += 24;
      }
    }
    return SizedBox(
      width: width,
      height: _iconSize,
      child: Stack(
        clipBehavior: Clip.none,
        children: childrens,
      ),
    );
  }

}
