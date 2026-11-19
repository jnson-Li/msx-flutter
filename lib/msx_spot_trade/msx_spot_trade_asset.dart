import 'package:msx/msx_common/msx_constants/msx_str_constants.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_user_balance_model.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_spot_trade/msx_data/msx_spot_trade_prefs.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_transfer/msx_trade_page_transfer.dart';
import 'package:msx/msx_home/msx_new/msx_dialog/msx_add_founds_dialog.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_checkbox.dart';
import 'package:msx/msx_widgets/msx_image.dart';

/// 仅展示存在余额、冻结或折合价值的资产，避免接口返回的零资产占用列表。
bool msxHasVisibleSpotAsset(MSXWalletUserBalanceModel? asset) {
  if (asset == null) return false;
  final values = <String?>[
    asset.coinTotal,
    asset.coinAvailableAmount,
    asset.frozenAmount,
    asset.coinConvertAmount,
  ];
  return values.any((value) {
    final parsed = double.tryParse(value ?? '');
    return parsed != null && parsed != 0;
  });
}

/// 空资产「增加资产 / 划转」入口：未登录只跳登录，已登录再执行充值或划转。
/// [isLogin] / [onNeedLogin] 仅供单测注入，生产路径默认走用户态与 [pushToLogin]。
void msxHandleEmptySpotAssetsTap({
  required VoidCallback onAuthorized,
  bool Function()? isLogin,
  VoidCallback? onNeedLogin,
}) {
  final loggedIn = (isLogin ?? () => MSXUserInfoManager().isLogin())();
  if (!loggedIn) {
    (onNeedLogin ?? pushToLogin)();
    return;
  }
  onAuthorized();
}

///现货交易页面中的资产页面
class MSXSpotTradeAsset extends StatefulWidget {
  const MSXSpotTradeAsset(
      {super.key,
      this.spotBalanceList,
      this.convertCoin,
      this.onEditCost,
      this.currentSymbolConfig,
      this.product = MSXSpotProduct.spot});

  final ValueChanged<MSXWalletUserBalanceModel>? onEditCost;

  ///资产列表
  final List<MSXWalletUserBalanceModel?>? spotBalanceList;

  //折合价符号
  final String? convertCoin;

  ///当前市场和当前市场的配置
  final MSXSpotMarketConfig? currentSymbolConfig;

  /// 币币现货和 RWA 现货共用资产列表，划转方向按这个标识区分。
  final MSXSpotProduct product;

  @override
  State<StatefulWidget> createState() {
    return MSXSpotTradeAssetState();
  }
}

class MSXSpotTradeAssetState extends State<MSXSpotTradeAsset>
    with AutomaticKeepAliveClientMixin {
  var balanceList = <MSXWalletUserBalanceModel?>[];

  //隐藏其他非0资产
  bool hideOther = false;

  @override
  void initState() {
    super.initState();
    MSXSpotTradePrefs.getTradeSelectAssets().then((value) {
      setState(() {
        hideOther = value;
      });
    });
    widget.spotBalanceList?.let((self) {
      balanceList.addAll(dealListData(self));
    });
  }

  @override
  void didUpdateWidget(covariant MSXSpotTradeAsset oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.spotBalanceList != null &&
        (widget.spotBalanceList?.length ?? 0) > 0) {
      balanceList.clear();
      setState(() {
        balanceList.addAll(dealListData(widget.spotBalanceList!));
      });
    } else {
      setState(() {
        balanceList = [];
      });
    }
  }

  //处理列表数据：排序，筛选等
  List<MSXWalletUserBalanceModel?> dealListData(
      List<MSXWalletUserBalanceModel?> originList) {
    // 先过滤完全为零的资产；有可用、冻结或折合价值的资产必须保留。
    final nonZeroAssets = originList.where(msxHasVisibleSpotAsset).toList();
    var quoteBalance = nonZeroAssets.firstWhereOrNull((element) =>
        element?.coinName == widget.currentSymbolConfig?.quoteCurrency);
    var baseBalance = nonZeroAssets.firstWhereOrNull((element) =>
        element?.coinName == widget.currentSymbolConfig?.baseCurrency);

    if (hideOther) {
      return [baseBalance, quoteBalance].whereType<MSXWalletUserBalanceModel>().toList();
    } else {
      final otherAssets = nonZeroAssets
          .where((element) => element != quoteBalance && element != baseBalance)
          .sortedByDescending(
              (element) => (element?.coinConvertAmount?.toDouble() ?? 0))
          .toList();
      if (baseBalance != null) otherAssets.insert(0, baseBalance);
      if (quoteBalance != null) {
        otherAssets.insert(baseBalance == null ? 0 : 1, quoteBalance);
      }
      return otherAssets;
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return SliverList(
      delegate: SliverChildBuilderDelegate((context, index) {
        if (index == 0) {
          return _hideLayout();
        }
        if (balanceList.isEmpty) {
          return MSXEmptyAssetsWidget(
            icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult),
            top: 40,
            bottom: 40,
            onTapIncrease: () {
              msxHandleEmptySpotAssetsTap(
                onAuthorized: () => showHomeAddFoundsBottomSheet(context),
              );
            },
            onTapTransfer: () {
              // 空资产划转和交易页更多菜单同一方向：资金账户转入当前现货账户。
              msxHandleEmptySpotAssetsTap(
                onAuthorized: () {
                  final direction =
                      MSXTradePageTransferDirection.forSpot(widget.product);
                  pushToTransfer(
                    from: direction.from,
                    to: direction.to,
                    currency: direction.currency,
                  );
                },
              );
            },
          );
        }
        return _itemBuilder(context, balanceList[index - 1]);
      },
          childCount: !MSXUserInfoManager().isLogin()
              ? 2
              : balanceList.isEmpty
                  ? 2
                  : (balanceList.length + 1)),
    );
  }

  Widget _hideLayout() {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      alignment: Alignment.center,
      child: Row(
        children: [
          Expanded(
            child: MSXCheckboxView(
              value: hideOther,
              title: context.l10n().spot_hidden_other_assets,
              size: 12,
              paddingTop: 0,
              titleFlexible: true,
              textStyle: context.cvColors().textFirst.s12W400,
              onChanged: (value) {
                setState(() {
                  hideOther = !hideOther;
                  if (widget.spotBalanceList?.isNotEmpty == true) {
                    balanceList.clear();
                    widget.spotBalanceList?.let((self) {
                      balanceList.addAll(dealListData(self));
                    });
                  }
                });
                MSXSpotTradePrefs.setTradeSelectAssets(select: hideOther);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget getAssetsTitle({required String title}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Text(
        title,
        style: context.font12().copyWith(
              fontWeight: MSXFontWeightXT.regular,
              color: context.cvColors().textSecond,
            ),
      ),
    );
  }

  /// 持仓信息位于币种标题与余额之间，左右两列对应盈亏与成本价。
  /// 金额直接按接口单位展示，未约定币种时不擅自添加美元符号或换汇。
  Widget _holdingInfo(MSXWalletUserBalanceModel asset) {
    final profit = Decimal.tryParse(asset.profit ?? '');
    final preference = MSXMMKVUtil.getString(
      MSXMmkvKeyConstants.MSXUpDownColorSettingsPage, defaultValue: '',
    );
    final greenUp = preference != 'false';
    final colors = context.cvColors();
    final color = profit == null || profit == Decimal.zero
        ? colors.textFirst
        : ((profit > Decimal.zero) == greenUp
            ? colors.tradeBuy : colors.tradeSell);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.l10n().ct_floating_profit_loss,
                    style: colors.textThird.s12W400),
                const SizedBox(height: 2),
                Text(profit == null ? '--' : asset.profit!.toDecimalString(
                    scale: 8, isNeedSign: profit > Decimal.zero) ?? '--',
                    style: color.s14W400),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(context.l10n().on_chain_kline_asset_cost_price,
                    textAlign: TextAlign.end, style: colors.textThird.s12W400),
                const SizedBox(height: 2),
                // 成本价与当前委托复用编辑图标，单独点击不会触发整行资产跳转。
                Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  Flexible(child: Text(
                    asset.costPrice!.toDecimalString(scale: 8) ?? '--',
                    textAlign: TextAlign.end, style: colors.textFirst.s14W400)),
                  if (widget.onEditCost != null) InkWell(
                    onTap: () => widget.onEditCost!(asset),
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: SvgPicture.asset(ImagesIconAsset.assetSvgEditSimpleLine,
                        width: 12, height: 12,
                        semanticsLabel: context.l10n().spot_modify_cost_title,
                        colorFilter: ColorFilter.mode(colors.textThird, BlendMode.srcIn)),
                    ),
                  ),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget? _itemBuilder(
      BuildContext context, MSXWalletUserBalanceModel? bean) {
    // RWA 名称和精度使用资产快照，不再回查缺少 RWA 币种的普通缓存。
    final coinBean = widget.product == MSXSpotProduct.rwa
        ? null
        : MSXCurrencyConfigRepository()
            .getCurrencyConfig(currency: bean?.coinName ?? '');

    final maxPrecision = widget.product == MSXSpotProduct.rwa
        ? bean?.coinPrecision ?? 6 : coinBean?.maxPrecision ?? 6;

    return GestureDetector(
      onTap: () {
        String currencyName = bean?.coinName ?? '';
        context.push(MSXWalletMainRouters.spotBillPage(
            currency: currencyName, product: widget.product));
      },
      child: Container(
        padding: const EdgeInsets.only(left: 16, top: 16, right: 16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: context.cvColors().blackWhiteA8,
                          shape: BoxShape.circle,
                        ),
                        // 统一网络图：支持 SVG，加载失败时露出灰色圆底，避免位图解码失败出现红叉
                        child: bean?.coinLogo.isNullOrEmpty == true
                            ? const SizedBox.shrink()
                            : MSXJCNetWorkImage(
                                bean?.coinLogo ?? '',
                                isCircle: true,
                                fit: BoxFit.cover,
                                placeholderWidget: const SizedBox.shrink(),
                              ),
                      ),
                      const SizedBox(
                        width: 8,
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              widget.product == MSXSpotProduct.rwa
                                  ? bean?.displayTitle ?? '--'
                                  : coinBean?.displayName ?? '--',
                              style: context.cvColors().textFirst.s14W600,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: MSXUIConstants.px_8),
                  child: SvgPicture.asset(
                      context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight,
                          noDark: true),
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textThird, BlendMode.srcIn)),
                )
              ],
            ),
            // 成本价缺失时整块隐藏，不占据标题与余额之间的额外空间。
            if (bean?.hasCostPrice == true) _holdingInfo(bean!),
            const SizedBox(
              height: 12,
            ),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    context.l10n().wallet_total_asset,
                    textAlign: TextAlign.start,
                    style: context.cvColors().textThird.s12W400,
                  ),
                ),
                const SizedBox(
                  width: 20,
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    context.l10n().not_available,
                    textAlign: TextAlign.start,
                    style: context.cvColors().textThird.s12W400,
                  ),
                ),
                const SizedBox(
                  width: 20,
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    context.l10n().wallets_avaliable,
                    textAlign: TextAlign.end,
                    style: context.cvColors().textThird.s12W400,
                  ),
                ),
              ],
            ),
            const SizedBox(
              height: 2,
            ),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: AutoSizeText(
                    bean?.coinTotal?.toDecimalString(scale: maxPrecision) ??
                        '--',
                    textAlign: TextAlign.start,
                    style: context.cvColors().textFirst.s14W400,
                    maxLines: 1,
                    minFontSize: 8,
                    maxFontSize: 14,
                  ),
                ),
                const SizedBox(
                  width: 20,
                ),
                Expanded(
                  flex: 2,
                  child: AutoSizeText(
                    bean?.frozenAmount?.toDecimalString(scale: maxPrecision) ??
                        '--',
                    textAlign: TextAlign.start,
                    style: context.cvColors().textFirst.s14W400,
                    maxLines: 1,
                    minFontSize: 8,
                    maxFontSize: 14,
                  ),
                ),
                const SizedBox(
                  width: 20,
                ),
                Expanded(
                  flex: 2,
                  child: AutoSizeText(
                    bean?.coinAvailableAmount
                            ?.toDecimalString(scale: maxPrecision) ??
                        '--',
                    textAlign: TextAlign.end,
                    style: context.cvColors().textFirst.s14W400,
                    maxLines: 1,
                    minFontSize: 8,
                    maxFontSize: 14,
                  ),
                ),
              ],
            ),
            const SizedBox(
              height: 16,
            ),
            Divider(
              height: 0.5,
              color: context.cvColors().borderSubtle,
            ),
          ],
        ),
      ),
    );
  }


  @override
  bool get wantKeepAlive => true;
}
