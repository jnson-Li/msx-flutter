import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_extension/msx_string_extension.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_market/msx_module/msx_quota_constants.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_market_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_ticker_model.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_on_chain_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_tracker.dart';
import 'package:msx/msx_quota/msx_dialog/msx_spot_item_select_dialog.dart';
import 'package:msx/msx_widgets/msx_on_chain_symbol_avatar_widget.dart';
import 'package:msx/msx_widgets/msx_on_chain_symbol_icon_widget.dart';

import 'package:msx/msx_shared/msx_components/msx_Tag/msx_percent_change.dart';

class MSXOnChainSymbolItemWidget extends StatefulWidget {
  const MSXOnChainSymbolItemWidget({super.key, 
    required this.data,
    this.index,
    this.showOptionIcon = true,
    this.isOptionPage = false,
    this.needLongPress = true,
  });

  final int? index;
  final MSXOnChainMarketModel data;
  final bool showOptionIcon;
  final bool isOptionPage;
  final bool needLongPress;

  @override
  State<MSXOnChainSymbolItemWidget> createState() =>
      MSXOnChainSymbolItemWidgetState();
}

class MSXOnChainSymbolItemWidgetState
    extends State<MSXOnChainSymbolItemWidget> {
  bool onLongPress = false;
  GlobalKey key = GlobalKey();
  late MSXFavOnChainController optionLogic;

  @override
  void initState() {
    optionLogic = favOnChainController;
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return _itemBuilder(context);
  }

  Widget _itemBuilder(
    BuildContext context,
  ) {
    return Material(
      key: key,
      color: context.cvColors().bgFirst,
      child: InkWell(
        onLongPress: _onLongPress,
        onTap: _onTap,
        splashColor: Colors.transparent,
        highlightColor: context.cvColors().bgSecond,
        child: Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            color: onLongPress && widget.needLongPress
                ? context.cvColors().bgSecond
                : Colors.transparent,
            child: Obx(() {
              MSXOnChainTickerModel? ticker = widget.data.ticker.value;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 3),
                      _buildIcon(),
                    ],
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Row(
                      mainAxisSize: MainAxisSize.max,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _buildName(),
                            _buildFavAndVol(),
                          ],
                        ),
                        const SizedBox(width: 25),
                        Expanded(child: _buildPrice(ticker)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 25),
                  _buildChange(ticker),
                ],
              );
            })),
      ),
    );
  }

  /// 长按
  void _onLongPress() {
    final window = WidgetsBinding.instance.platformDispatcher.views.first;
    final double statusBarHeight = window.viewPadding.top / window.devicePixelRatio;
    if (!widget.needLongPress) return;
    setState(() {
      onLongPress = true;
    });
    showSpotItemSelectedDialog(
        context: context,
        isOptionalPage: widget.isOptionPage,
        isAddOptional: !widget.data.isFavorite.value,
        symbol: widget.data.symbol.contractAddress,
        top: (key.globalPaintBounds?.top ?? 65) - statusBarHeight)
        .then((value) {
      if (value != null) {
        var valueAs = value['item'] as List<dynamic>;
        _dealItemClick(valueAs[1],
            symbol: valueAs[0], addFavorite: valueAs[2]);
      }
      setState(() {
        onLongPress = false;
      });
    });
  }

  /// 点击
  void _onTap() {
    setState(() {
      onLongPress = false;
    });
    //跳转到k线页面
    MSXOnChainQuotaModel data = widget.data.symbol;
    MSXOnChainTracker.trackButtonClick(
      'OnChain行情列表点击代币',
      extraData: {
        'symbol': data.symbol ?? '',
        'chain': data.chain ?? '',
        'address': data.contractAddress ?? '',
      },
    );
    context.push(
      MSXRouterManifest.onChainKLineMainPage(
        symbol: data.symbol ?? '',
        chain: data.chain ?? '',
        address: data.contractAddress ?? '',
      ),
    );
  }

  /// 币种名称
  Widget _buildName() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: kJCScreenUtil.screenWidth - 220,
          ),
          child: Text(
            widget.data.symbol.symbol ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.cvColors().textFirst.s16W500,
          ),
        ),
        MSXOnChainSymbolIconWidget(data: widget.data.symbol),
      ],
    );
  }

  /// 自选星标和标的名称。链上没有 baseCurrency，用代币 symbol。
  Widget _buildFavAndVol() {
    final symbol = widget.data.symbol.symbol?.trim() ?? '';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Obx(() {
          bool visible = widget.data.isFavorite.value && widget.showOptionIcon;
          return Visibility(
            visible: visible,
            child: Container(
              padding: const EdgeInsets.only(right: 2, top: 1),
              child: SvgPicture.asset(
                MsximageAsset.assetSvgMsxQuotaFavStarFill,
                width: 12,
                height: 12,
              ),
            ),
          );
        }),
        Text(
          symbol.isEmpty ? '--' : symbol.toUpperCase(),
          style: context.cvColors().textThird.s12W400,
        ),
      ],
    );
  }

  /// 价格
  Widget _buildPrice(MSXOnChainTickerModel? ticker) {
    String price =
        ticker?.displayPrice?.onChainQuantityFormat(showK: false) ??
            widget.data.symbol.displayPrice
                ?.onChainQuantityFormat(showK: false) ??
            '--';
    return AutoSizeText(
      price,
      maxLines: 1,
      textAlign: TextAlign.end,
      overflow: TextOverflow.ellipsis,
      style: context.cvColors().textFirst.s16W500,
    );
  }

  /// 涨跌幅
  Widget _buildChange(MSXOnChainTickerModel? ticker) {
    double? priceChange =
        ticker?.priceChange ?? widget.data.symbol.priceChange;
    String priceChangeString;
    if (priceChange == null) {
      priceChangeString = '--';
    } else if (priceChange >= 0) {
      if (priceChange > MSXQuotaConstants.onChainMaxPriceChange) {
        priceChangeString = '>${MSXQuotaConstants.onChainMaxDisplayPC}%';
      } else {
        priceChangeString = '+${priceChange.toDecimalString(scale: 2)}%';
      }
    } else {
      priceChangeString = '${priceChange.toDecimalString(scale: 2)}%';
    }
    return Align(
      alignment: Alignment.centerRight,
      child: MSXPercentChangeTag(change: priceChangeString)
    );
  }

  // 处理添加自选，置顶，删除自选，编辑自选的点击事件
  Future<void> _dealItemClick(int itemId,
      {required String symbol, bool addFavorite = true}) async {
    switch (itemId) {
      case 0:
        String event = addFavorite ? 'OnChain行情列表添加收藏' : 'OnChain行情列表取消收藏';
        MSXOnChainTracker.trackButtonClick(
          event,
          extraData: {
            'itemId': itemId,
          },
        );
        ///添加自选:如果用户未登录，添加到本地
        ///删除自选:如果用户未登录，删除本地
        optionLogic.setOptional(widget.data, addFavorite);
        break;
      case 1:
        optionLogic.setSingleDataTop(widget.data);
        break;
      case 2:
        MSXOnChainTracker.trackButtonClick(
          'OnChain行情列表取消收藏',
          extraData: {
            'itemId': itemId,
          },
        );
        ///删除自选，如果用户未登录，删除本地的记录
        final successText = context.l10n().cancel_collect_success;
        await optionLogic.setOptional(widget.data, false);
        if (!mounted) {
          return;
        }
        XCMToast.success(successText);
        break;
      case 3:

        ///编辑自选，跳转到编辑页面
        context.push(MSXRouterManifest.editOptionalPage(index: 3));
        break;
    }
  }

  Widget _buildIcon() {
    return MSXOnChainSymbolAvatarWidget(
      name: widget.data.symbol.symbol ?? '',
      chainName: widget.data.symbol.chain ?? '',
      symbolImage: widget.data.symbol.image,
      chainImage: widget.data.symbol.chainImage,
      height: 28,
      width: 28,
      chainWidth: 12,
      chainHeight: 12,
    );
  }
}
