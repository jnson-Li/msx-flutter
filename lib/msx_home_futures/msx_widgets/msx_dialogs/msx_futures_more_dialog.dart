import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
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

    final bottomPadding = MediaQuery.paddingOf(context).bottom > 0 ? 0.0 : 12.0;
    return SafeArea(
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(12, 0, 12, bottomPadding),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // 弹窗可在折叠和旋转时保持打开，按安全区内当前约束重新分列。
                const spacing = 6.0;
                final scale =
                    MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.5);
                final width = constraints.maxWidth;
                final columns =
                    ((width + spacing) / (80 * scale + spacing))
                        .floor()
                        .clamp(1, 4);
                final itemWidth =
                    (width - (columns - 1) * spacing) / columns;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: MSXUIConstants.px_8),
                    Center(
                      child: Container(
                        decoration: BoxDecoration(
                          color: context.cvColors().divideSecondLine,
                          borderRadius: const BorderRadius.all(
                              Radius.circular(MSXUIConstants.px_2)),
                        ),
                        height: MSXUIConstants.px_4,
                        width: MSXUIConstants.px_33,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      context.l10n().common_used_fuction,
                      style: context.cvColors().textFirst.s18W600,
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: spacing,
                      children: [
                        for (final item in itemList)
                          _itemWidget(futuresMoreType: item, width: itemWidth),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _itemWidget({
    required MSXJCFuturesMoreType futuresMoreType,
    required double width,
  }) {
    final iconName = futuresMoreType.iconName;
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
            constraints: const BoxConstraints(minHeight: 96),
            padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
            alignment: Alignment.center,
            child: Column(
              mainAxisSize: MainAxisSize.min,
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
                const SizedBox(height: 8),
                Text(
                  futuresMoreType.title(context),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: context.font12().copyWith(
                        color: context.cvColors().textFirst,
                      ),
                ),
              ],
            ),
          ),
          if (futuresMoreType.isNewType)
            Positioned(
              right: (width - _itemWidth) / 2 - 6,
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
                child: Text(
                  'New',
                  textAlign: TextAlign.center,
                  style: context.cvColors().textWhite.s08W500,
                ),
              ),
            ),
        ],
      ),
    );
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
