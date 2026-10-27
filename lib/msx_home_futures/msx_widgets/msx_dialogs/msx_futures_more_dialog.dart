import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_tracker.dart';

import 'package:msx/msx_tracker/msx_user_tracker.dart';

/// 显示更多的弹窗
void showMoreWidget({
  required BuildContext context,
  required MSXKlineMarketType coinType,
  required bool isFutures,
  required bool isOptional,
  bool isShowPowerSubsidy = false,
  required ValueChanged<MSXJCFuturesMoreType> onTapChanged,
}) {
  if (coinType == MSXKlineMarketType.onChainType) {
    MSXOnChainTracker.trackPageView(
      'OnChain更多弹出框',
      isDialog: true,
      extraData: {
        'isOptional': isOptional,
      },
    );
  } else {
    MSXUserBehaviorTracker().trackPageView('更多弹出框', isDialog: true, extraData: {
      'isFutures': isFutures,
      'isOptional': isOptional,
      'isShowPowerSubsidy': isShowPowerSubsidy,
    });
  }
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (context) {
        return MSXJCFuturesMoreDialog(
            coinType: coinType,
            isFutures: isFutures,
            isOptional: isOptional,
            isShowPowerSubsidy: isShowPowerSubsidy,
            onTapChanged: onTapChanged);
      });
}

class MSXJCFuturesMoreDialog extends ConsumerStatefulWidget {
  const MSXJCFuturesMoreDialog({
    super.key,
    required this.coinType,
    required this.isFutures,
    required this.isOptional,
    this.isShowPowerSubsidy = false,
    required this.onTapChanged,
  });

  final MSXKlineMarketType coinType;

  /// 是否是合约，交易传false
  final bool isFutures;

  /// 是否是自选
  final bool isOptional;

  /// 是否显示算力补贴
  final bool isShowPowerSubsidy;

  /// 点击回调
  final ValueChanged<MSXJCFuturesMoreType> onTapChanged;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSXJCFuturesMoreDialogState();
}

class MSXJCFuturesMoreDialogState extends ConsumerState<MSXJCFuturesMoreDialog>
    with SingleTickerProviderStateMixin {
  final double _itemWidth = 44;

  @override
  Widget build(BuildContext context) {
    List<MSXJCFuturesMoreType> itemList = MSXJCFuturesMoreType.getItemList(
        widget.isFutures, widget.isOptional, widget.coinType);

    if (!widget.isShowPowerSubsidy) {
      itemList.remove(MSXJCFuturesMoreType.powerSubsidy);
    }

    /// 链上交易
    if (widget.coinType == MSXKlineMarketType.onChainType) {
      itemList = [
        MSXJCFuturesMoreType.transfer,
        MSXJCFuturesMoreType.settings,
      ];
      if (widget.isOptional) {
        itemList.add(MSXJCFuturesMoreType.cancelFavorites);
      } else {
        itemList.add(MSXJCFuturesMoreType.favorites);
      }
    }

    List<Widget> firstLineList = [];
    List<Widget> secondLineList = [];
    List<Widget> thirdLineList = [];
    for (int index = 0; index < itemList.length; index++) {
      MSXJCFuturesMoreType futuresMoreType = itemList[index];
      if (index < 4) {
        firstLineList.add(
          _itemWidget(futuresMoreType: futuresMoreType, index: index),
        );
      } else if (index < 8) {
        secondLineList.add(
          _itemWidget(futuresMoreType: futuresMoreType, index: index),
        );
      } else {
        thirdLineList.add(
          _itemWidget(futuresMoreType: futuresMoreType, index: index),
        );
      }
    }

    List<Widget> columnChildren = [];
    if (firstLineList.isNotEmpty) {
      columnChildren.add(Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: firstLineList,
      ));
    }
    if (secondLineList.isNotEmpty) {
      columnChildren.add(Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: secondLineList,
      ));
    }
    if (thirdLineList.isNotEmpty) {
      columnChildren.add(Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: thirdLineList,
      ));
    }
    return SafeArea(
      child: Wrap(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
                12, 0, 12, kJCScreenUtil.sheetBottomPadding),
            child: Column(
              children: [
                Column(
                  children: [
                    const SizedBox(
                      height: MSXUIConstants.px_8,
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: context.cvColors().divideSecondLine,
                        borderRadius: const BorderRadius.all(
                            Radius.circular(MSXUIConstants.px_2)),
                      ),
                      height: MSXUIConstants.px_4,
                      width: MSXUIConstants.px_33,
                    ),
                    const SizedBox(
                      height: 16,
                    ),
                    Align(
                      alignment: Alignment.bottomLeft,
                      child: Text(
                        context.l10n().common_used_fuction,
                        style: context.cvColors().textFirst.s18W600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(
                  height: 5,
                ),
                ...columnChildren
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _itemWidget({
    required MSXJCFuturesMoreType futuresMoreType,
    required int index,
  }) {
    double left =
        (index == 0 || index == 4 || index == 8) ? 0 : _itemMiddleSpace();
    String iconName = futuresMoreType.iconName;
    double width = (kJCScreenUtil.screenWidth - 42) / 4;
    return InkWell(
      onTap: () {
        Navigator.of(context).pop();
        if (widget.coinType == MSXKlineMarketType.onChainType) {
          MSXUserBehaviorTracker().trackButtonClick(
            'OnChain更多弹出框Item按钮点击',
            extraData: {
              'type': futuresMoreType.iconName,
            },
          );
        } else {
          MSXUserBehaviorTracker().trackButtonClick('合约更多弹框Item按钮点击',
              screenName: '合约更多弹框',
              extraData: {'futuresMoreType': futuresMoreType.iconName});
        }
        widget.onTapChanged(futuresMoreType);
      },
      child: Stack(
        children: [
          Container(
            width: width,
            height: 96,
            margin: EdgeInsets.only(left: left),
            padding: const EdgeInsets.only(top: 16),
            alignment: Alignment.center,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                Container(
                  width: _itemWidth,
                  height: _itemWidth,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: context.cvColors().bgFirst,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: context.cvColors().borderSubtle,
                    ),
                  ),
                  child: SvgPicture.asset(
                    context.asset(iconName, noDark: true),
                    width: 24,
                    height: 24,
                    colorFilter: ColorFilter.mode(
                        _getIconColor(futuresMoreType), BlendMode.srcATop),
                  ),
                ),
                Container(
                    // width: double.infinity,
                    // height: _itemHeight - _itemWidth - 8,
                    alignment: Alignment.topCenter,
                    margin: const EdgeInsets.only(top: 8),
                    // padding: const EdgeInsets.only(left: 10, right: 10),
                    child: Text(
                      futuresMoreType.title(context),
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      style: context.font12().copyWith(
                            color: context.cvColors().textFirst,
                          ),
                    )),
              ],
            ),
          ),
          Visibility(
            visible: futuresMoreType.isNewType,
            child: Positioned(
              right: (width - 44) / 2 - 6,
              top: 8,
              child: Container(
                width: 25,
                height: 12,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: context.cvColors().red,
                  borderRadius: BorderRadius.circular(20),
                ),
                clipBehavior: Clip.hardEdge,
                // padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Text(
                  'New',
                  textAlign: TextAlign.center,
                  style: context.cvColors().textWhite.s08W500,
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  double _itemMiddleSpace() {
    // return (MediaQuery.of(context).size.width -
    //         (_itemWidth + _itemMarginsSpace * 2) * 4) /
    //     3.0;
    return 6;
  }

  Color _getIconColor(MSXJCFuturesMoreType futuresMoreType) {
    switch (futuresMoreType) {
      case MSXJCFuturesMoreType.cancelFavorites:
        // 已选中的自选与 K 线自选按钮使用同一规范星标色。
        return context.cvColors().star;
      case MSXJCFuturesMoreType.favorites:
        return context.cvColors().textFirst;
      default:
        return context.cvColors().textFirst;
    }
  }
}
