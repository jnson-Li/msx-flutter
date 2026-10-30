import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/services.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_commons_params.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_tab_helper.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_pre_ipo_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_pre_ipo_display.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_rwa_spot_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_utils.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_provider.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_search_box_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_select_fiat_currency.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_shared/msx_components/msx_tab_bar/msx_tabSize_indicator.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart'
    show RefreshController, SmartRefresher;

/// Pre-IPO 资产页。头部只展示总资产估值，小 K 线和今日盈亏先不做。
class MSXWalletPreIpoPage extends ConsumerStatefulWidget {
  const MSXWalletPreIpoPage({super.key});

  @override
  ConsumerState<MSXWalletPreIpoPage> createState() =>
      _MSXWalletPreIpoPageState();
}

class _MSXWalletPreIpoPageState extends ConsumerState<MSXWalletPreIpoPage>
    with SingleTickerProviderStateMixin {
  late final MSXWalletPreIpoController _controller;
  late final TabController _tabController;

  /// 每个子列表各用一个刷新控制器。左右滑动时相邻两个列表会同时挂载，不能共用。
  final Map<MSXPreIpoListTab, RefreshController> _refreshControllers = {
    for (final tab in MSXPreIpoListTab.values)
      tab: RefreshController(initialRefresh: false),
  };

  @override
  void initState() {
    super.initState();
    if (!Get.isRegistered<MSXWalletPreIpoController>()) {
      _controller = Get.put(MSXWalletPreIpoController());
    } else {
      _controller = Get.find<MSXWalletPreIpoController>();
    }
    _tabController =
        TabController(length: MSXPreIpoListTab.values.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    for (final controller in _refreshControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _onRefresh(MSXPreIpoListTab tab) async {
    final success = await _controller.refreshTab(tab);
    if (!mounted) {
      return;
    }
    final refreshController = _refreshControllers[tab]!;
    if (success) {
      refreshController.refreshCompleted();
    } else {
      refreshController.refreshFailed();
    }
  }

  void _onLifecycleEvent(LifecycleEvent event) {
    if (event == LifecycleEvent.active || event == LifecycleEvent.visible) {
      _controller.gettingStatus();
      _controller.loadLists();
    }
  }

  @override
  Widget build(BuildContext context) {
    final coin = ref.watch(coinCovertDataProvider);
    final fiat = ref.watch(fiatConvertProvider);
    return ChildPageLifecycleWrapper(
      index: MSXWalletTabHelper.walletTypeToIndex(WALLET_PRE_IPO),
      wantKeepAlive: true,
      onLifecycleEvent: _onLifecycleEvent,
      child: Obx(() {
        final showAsset = _controller.isShowAsset.value;
        return GestureDetector(
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: ColoredBox(
            color: context.cvColors().bgFirst,
            child: Column(
              // 无分割线时 TabBar 只跟文字一样宽，Column 会把它放到正中。拉满后标题贴页面左边。
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(context, coin, fiat, showAsset),
                _buildSubTabs(context),
                _buildListTools(context),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      for (final tab in MSXPreIpoListTab.values)
                        _buildTabPage(context, showAsset, tab),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  /// 头部：总资产估值、眼睛、计价币种、法币折合。金额只来自估值接口，失败显示 --。
  Widget _buildHeader(
    BuildContext context,
    String coin,
    String fiat,
    bool showAsset,
  ) {
    final kind = _controller.balanceKind.value;
    final usdtAmount = _controller.totalUsdtAmount.value;
    final btcAmount = _controller.totalBtcAmount.value;
    final amount = showAsset
        ? _headerAmount(coin, kind, usdtAmount, btcAmount)
        : getHideAssetText();
    final fiatText =
        showAsset ? _headerFiat(kind, usdtAmount) : getHideAssetText();
    // 字号、颜色、间距与币币现货、合约头部一致。
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MSXUIConstants.commonPageMarginPro,
        MSXUIConstants.px_24,
        MSXUIConstants.commonPageMarginPro,
        MSXUIConstants.px_12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: _controller.changeAssetStatus,
            child: Row(
              children: [
                Text(
                  context.l10n().home_total_asset,
                  style: context.cvColors().textFirst.s14W400,
                ),
                Padding(
                  padding: const EdgeInsets.all(4),
                  child: SvgPicture.asset(
                    context.asset(
                      showAsset
                          ? MsximageAsset.assetSvgMsxIconsWalletIconSeeEyes
                          : MsximageAsset.assetSvgMsxIconsWalletIconHideEyes,
                      noDark: true,
                    ),
                    width: MSXUIConstants.px_14,
                    height: MSXUIConstants.px_14,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textFirst, BlendMode.srcIn),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: MSXUIConstants.px_9),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: AutoSizeText(
                  amount,
                  style: context.cvColors().textFirst.s32W600,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  minFontSize: 8,
                  maxLines: 1,
                  strutStyle: const StrutStyle(
                    forceStrutHeight: true,
                    fontSize: 32.0,
                    fontWeight: MSXFontWeightXT.w600,
                    height: 1,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              InkWell(
                onTap: () {
                  showJCModalBottomSheet(
                      context, null, const MSXWalletSelectFiatCurrency(), 520);
                },
                child: Row(
                  children: [
                    Text(
                      coin.toUpperCase(),
                      style: context.cvColors().textFirst.s14W500,
                      strutStyle: const StrutStyle(
                        forceStrutHeight: true,
                        height: 1,
                      ),
                    ),
                    const SizedBox(width: MSXUIConstants.px_2),
                    context.walletDropDownImage(),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: MSXUIConstants.px_8),
          Text(
            '≈${getFiatSymbol(fiat)}$fiatText',
            style: context.cvColors().textThird.s12W400,
          ),
        ],
      ),
    );
  }

  /// USDT 用 totalUsdtAmount，BTC 用接口返回的 totalBtcAmount。缺折合只让对应头部显示 --。
  String _headerAmount(
    String coin,
    MSXNewFundingBalanceKind kind,
    String? usdtAmount,
    String? btcAmount,
  ) {
    return MSXRwaSpotBalanceDisplay.headerAmount(
      kind: kind,
      totalUsdtAmount: usdtAmount,
      totalBtcAmount: btcAmount,
      pricingInBtc: coin.toLowerCase() == 'btc',
      usdtZeroText: getUSDTZeroAssetText(),
      btcZeroText: getBtcZeroAssetText(),
      format: (amount) =>
          amount.toTotalAssetDecimalString() ?? MSXPreIpoDisplay.headerAmount,
    );
  }

  /// 法币行按 USDT 金额折合。成功但汇率缺失时显示 --。
  String _headerFiat(MSXNewFundingBalanceKind kind, String? usdtAmount) {
    return MSXNewFundingBalanceDisplay.convertedAmount(
      kind: kind,
      converted: kind == MSXNewFundingBalanceKind.success && usdtAmount != null
          ? _controller.repository.calculatePricingCurrency('usdt', usdtAmount)
          : null,
      zeroText: getUSDTZeroAssetText(),
    );
  }

  /// 子 Tab：短线居中在标题下。标题可横滑，下面的列表左右滑切换。
  Widget _buildSubTabs(BuildContext context) {
    final titles = [
      context.l10n().wallet_pre_ipo_tab,
      context.l10n().wallet_pre_ipo_subscribe_tab,
      context.l10n().wallet_pre_ipo_redeem_tab,
    ];
    // 头部已带下边距 12，这里补 12，头部到子 Tab 仍保持 24。
    return Padding(
      padding: const EdgeInsets.only(top: MSXUIConstants.px_12),
      child: SizedBox(
        height: 36,
        child: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          dividerHeight: 0,
          indicatorWeight: 0.1,
          indicatorSize: TabBarIndicatorSize.label,
          overlayColor: WidgetStateProperty.all(Colors.transparent),
          padding: const EdgeInsets.symmetric(
            horizontal: MSXUIConstants.commonPageMarginPro,
          ),
          labelPadding: const EdgeInsets.only(right: 20),
          labelColor: context.cvColors().textFirst,
          unselectedLabelColor: context.cvColors().textThird,
          labelStyle: context.cvColors().textFirst.s16W600,
          unselectedLabelStyle: context.cvColors().textThird.s16W400,
          indicator: MSXTabSizeIndicator(
            wantWidth: 16,
            borderSide: BorderSide(
              width: 2,
              color: context.cvColors().textFirst,
            ),
          ),
          tabs: [
            for (final title in titles) Tab(text: title, height: 32),
          ],
        ),
      ),
    );
  }

  /// 列表工具：隐藏 0 余额。搜索与现货、资金账户共用，点击后在右侧展开。
  Widget _buildListTools(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MSXUIConstants.commonPageMarginPro,
        MSXUIConstants.px_8,
        MSXUIConstants.commonPageMarginPro,
        0,
      ),
      child: SizedBox(
        height: 44,
        child: Row(
          children: [
            InkWell(
              onTap: _controller.toggleHideZero,
              child: Row(
                children: [
                  SvgPicture.asset(
                    context.asset(
                      _controller.hideZeroBalance.value
                          ? MsximageAsset
                              .assetSvgMsxIconsCommonSquareCheckedIcon
                          : MsximageAsset
                              .assetSvgMsxIconsCommonSquareUncheckedIcon,
                    ),
                    width: MSXUIConstants.px_12,
                    height: MSXUIConstants.px_12,
                  ),
                  const SizedBox(width: MSXUIConstants.px_4),
                  // 勾选框和文字尺寸与币币现货一致
                  Padding(
                    padding: const EdgeInsets.only(bottom: 1),
                    child: Text(
                      context.l10n().wallet_hide_zero_asset,
                      style: context.cvColors().textFirst.s12W400,
                      strutStyle: const StrutStyle(
                        forceStrutHeight: true,
                        fontWeight: MSXFontWeightXT.w400,
                        fontSize: MSXUIConstants.px_12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            MSXWalletSearchBoxWidget(
              hintText: context.l10n().jc_search,
              onEditingComplete: _controller.updateSearch,
              onCleanComplete: _controller.clearSearch,
            ),
          ],
        ),
      ),
    );
  }

  /// 单个子列表独立滚动。失败显示加载失败，成功但没有记录显示暂无数据。
  Widget _buildTabPage(
    BuildContext context,
    bool showAsset,
    MSXPreIpoListTab tab,
  ) {
    final List<Widget> children;
    switch (tab) {
      case MSXPreIpoListTab.holding:
        if (_controller.holdingFailed.value) {
          children = [_failed(context)];
          break;
        }
        final items = _controller.visibleHoldings;
        children = items.isEmpty
            ? [_empty(context)]
            : [
                for (final item in items)
                  _PreIpoHoldingCard(item: item, showAsset: showAsset),
                if (_controller.holdingLoadingMore.value) _loadingMore(context),
              ];
        break;
      case MSXPreIpoListTab.subscribe:
        if (_controller.subscribeFailed.value) {
          children = [_failed(context)];
          break;
        }
        final items = _controller.visibleSubscribes;
        children = items.isEmpty
            ? [_empty(context)]
            : [
                for (final item in items)
                  _PreIpoSubscribeCard(item: item, showAsset: showAsset),
                if (_controller.subscribeLoadingMore.value)
                  _loadingMore(context),
              ];
        break;
      case MSXPreIpoListTab.redeem:
        if (_controller.redeemFailed.value) {
          children = [_failed(context)];
          break;
        }
        final items = _controller.visibleRedeems;
        children = items.isEmpty
            ? [_empty(context)]
            : [
                for (final item in items)
                  _PreIpoRedeemCard(item: item, showAsset: showAsset),
                if (_controller.redeemLoadingMore.value) _loadingMore(context),
              ];
        break;
    }
    // 滑到底或第一页不满一屏时继续请求。没有更多时 loadMore 直接返回。
    // 下拉只刷新子列表区域，同时重拉头部估值；分页仍由外层监听触发。
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.axis != Axis.vertical) {
          return false;
        }
        final metrics = notification.metrics;
        final nearEnd = metrics.pixels >= metrics.maxScrollExtent - 200;
        if (nearEnd || metrics.maxScrollExtent <= 0) {
          _controller.loadMore(tab);
        }
        return false;
      },
      child: SmartRefresher(
        controller: _refreshControllers[tab]!,
        enablePullDown: true,
        enablePullUp: false,
        onRefresh: () => _onRefresh(tab),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 80),
          children: children,
        ),
      ),
    );
  }

  Widget _loadingMore(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: context.cvColors().main,
          ),
        ),
      ),
    );
  }

  /// 空状态与币币现货、合约及 RWA、资金账户一致，使用默认文案「暂无数据」。
  Widget _empty(BuildContext context) {
    return MSXEmptyDataWidget(
      icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult),
      top: 48,
    );
  }

  Widget _failed(BuildContext context) {
    return MSXEmptyDataWidget(
      prompt: context.l10n().wallet_pre_ipo_load_failed,
      icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult),
      top: 48,
    );
  }
}

/// 持仓卡片：标的和状态，下面三行左右字段。正盈亏用涨色。
class _PreIpoHoldingCard extends StatelessWidget {
  const _PreIpoHoldingCard({required this.item, required this.showAsset});

  final MSXPreIpoHolding item;
  final bool showAsset;

  @override
  Widget build(BuildContext context) {
    final pnlColor = _pnlColor(context, item.floatingPnl);
    final pnlText = showAsset
        ? '${_usd(item.floatingPnl)} ${item.floatingPnlRate}'
        : getHideAssetText();
    return _PreIpoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _PreIpoSymbolTitle(
                  symbol: item.symbol,
                  iconUrl: item.iconUrl,
                ),
              ),
              Text(
                _assetStatusText(context, item.status),
                style: context.cvColors().textThird.s12W400,
              ),
            ],
          ),
          const SizedBox(height: 16),
          _PreIpoPair(
            leftLabel: context.l10n().wallet_pre_ipo_latest_price,
            leftValue: _shown(showAsset, _usd(item.latestPrice)),
            rightLabel: context.l10n().wallet_pre_ipo_quantity,
            rightValue: _shown(showAsset, item.quantity),
          ),
          const SizedBox(height: 12),
          _PreIpoPair(
            leftLabel: context.l10n().wallet_pre_ipo_valuation,
            leftValue: _shown(showAsset, item.valuation),
            rightLabel: context.l10n().wallet_pre_ipo_floating_pnl,
            rightValue: pnlText,
            rightValueColor: showAsset ? pnlColor : null,
          ),
          const SizedBox(height: 12),
          _PreIpoPair(
            leftLabel: context.l10n().wallet_pre_ipo_balance,
            leftValue: _shown(showAsset, _usd(item.balance)),
            rightLabel: context.l10n().wallet_pre_ipo_cost,
            rightValue: _shown(showAsset, _usd(item.costPrice)),
          ),
        ],
      ),
    );
  }
}

/// 申购卡片：标的带 S 标，订单号可复制。
class _PreIpoSubscribeCard extends StatelessWidget {
  const _PreIpoSubscribeCard({required this.item, required this.showAsset});

  final MSXPreIpoSubscribeOrder item;
  final bool showAsset;

  @override
  Widget build(BuildContext context) {
    return _PreIpoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PreIpoSymbolTitle(symbol: item.symbol, iconUrl: item.iconUrl),
          const SizedBox(height: 16),
          _PreIpoPair(
            leftLabel: context.l10n().wallet_pre_ipo_subscribe_amount,
            leftValue: _shown(showAsset, item.amount),
            rightLabel: context.l10n().wallet_pre_ipo_subscribe_price,
            rightValue: _shown(showAsset, item.price),
          ),
          const SizedBox(height: 12),
          _PreIpoPair(
            leftLabel: context.l10n().wallet_pre_ipo_confirmed_shares,
            leftValue: _shown(showAsset, item.confirmedShares),
            rightLabel: context.l10n().wallet_pre_ipo_unallocated,
            rightValue: _shown(showAsset, item.unallocatedAmount),
          ),
          const SizedBox(height: 12),
          _PreIpoCopyField(
            label: context.l10n().wallet_pre_ipo_order_id,
            value: item.orderId,
          ),
          const SizedBox(height: 12),
          _PreIpoField(
            label: context.l10n().wallet_pre_ipo_subscribe_time,
            value: item.time,
          ),
        ],
      ),
    );
  }
}

/// 赎回卡片：标的带 S 标，订单号可复制。不展示实际到账。
/// 顺序对齐设计：赎回时间与赎回金额、赎回价格与费用、订单号。
class _PreIpoRedeemCard extends StatelessWidget {
  const _PreIpoRedeemCard({required this.item, required this.showAsset});

  final MSXPreIpoRedeemOrder item;
  final bool showAsset;

  @override
  Widget build(BuildContext context) {
    return _PreIpoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PreIpoSymbolTitle(symbol: item.symbol, iconUrl: item.iconUrl),
          const SizedBox(height: 16),
          // 第一行：赎回时间在左，赎回金额在右
          _PreIpoPair(
            leftLabel: context.l10n().wallet_pre_ipo_redeem_time,
            leftValue: item.time,
            rightLabel: context.l10n().wallet_pre_ipo_redeem_amount,
            rightValue: _shown(showAsset, item.amount),
          ),
          const SizedBox(height: 12),
          // 第二行：赎回价格在左，费用在右
          _PreIpoPair(
            leftLabel: context.l10n().wallet_pre_ipo_redeem_price,
            leftValue: _shown(showAsset, item.price),
            rightLabel: context.l10n().wallet_pre_ipo_fee,
            rightValue: _shown(showAsset, item.fee),
          ),
          const SizedBox(height: 12),
          _PreIpoCopyField(
            label: context.l10n().wallet_pre_ipo_order_id,
            value: item.orderId,
          ),
        ],
      ),
    );
  }
}

class _PreIpoCard extends StatelessWidget {
  const _PreIpoCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        MSXUIConstants.commonPageMarginPro,
        16,
        MSXUIConstants.commonPageMarginPro,
        16,
      ),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: context.cvColors().borderSubtle),
        ),
      ),
      child: child,
    );
  }
}

/// 申购和赎回标的左侧图标。有地址时按网络图显示，没有或加载失败再画 S。
class _PreIpoSymbolTitle extends StatelessWidget {
  const _PreIpoSymbolTitle({required this.symbol, this.iconUrl});

  final String symbol;
  final String? iconUrl;

  @override
  Widget build(BuildContext context) {
    final url = iconUrl?.trim() ?? '';
    return Row(
      children: [
        SizedBox(
          width: 18,
          height: 18,
          child: url.isEmpty
              ? const _PreIpoFallbackMark()
              : MSXJCNetWorkImage(
                  url,
                  isCircle: true,
                  fit: BoxFit.cover,
                  placeholderWidget: const _PreIpoFallbackMark(),
                ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(symbol, style: context.cvColors().textFirst.s16W600),
        ),
      ],
    );
  }
}

class _PreIpoFallbackMark extends StatelessWidget {
  const _PreIpoFallbackMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 18,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.cvColors().bgSecond,
        shape: BoxShape.circle,
      ),
      child: Text('S', style: context.cvColors().textFirst.s10W500),
    );
  }
}

class _PreIpoPair extends StatelessWidget {
  const _PreIpoPair({
    required this.leftLabel,
    required this.leftValue,
    required this.rightLabel,
    required this.rightValue,
    this.rightValueColor,
  });

  final String leftLabel;
  final String leftValue;
  final String rightLabel;
  final String rightValue;
  final Color? rightValueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _PreIpoField(label: leftLabel, value: leftValue)),
        Expanded(
          child: _PreIpoField(
            label: rightLabel,
            value: rightValue,
            valueColor: rightValueColor,
            alignEnd: true,
          ),
        ),
      ],
    );
  }
}

class _PreIpoField extends StatelessWidget {
  const _PreIpoField({
    required this.label,
    required this.value,
    this.valueColor,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final align = alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(label, style: context.cvColors().textThird.s12W400),
        const SizedBox(height: 4),
        Text(
          value,
          style: (valueColor ?? context.cvColors().textFirst).s14W500,
        ),
      ],
    );
  }
}

/// 订单号一行：文案在上，号码和复制在下。
class _PreIpoCopyField extends StatelessWidget {
  const _PreIpoCopyField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.cvColors().textThird.s12W400),
        const SizedBox(height: 4),
        Row(
          children: [
            Flexible(
              child: Text(value, style: context.cvColors().textFirst.s14W500),
            ),
            InkWell(
              onTap: () {
                Clipboard.setData(ClipboardData(text: value));
                XCMToast.success(context.l10n().copy_success);
              },
              child: Padding(
                padding: const EdgeInsets.only(left: 4),
                child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxSpotCopyIcon,
                      noDark: true),
                  width: 14,
                  height: 14,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textThird, BlendMode.srcIn),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

String _shown(bool showAsset, String value) {
  return showAsset ? value : getHideAssetText();
}

String _usd(String value) {
  final text = value.trim();
  if (text.isEmpty || text == MSXPreIpoDisplay.headerAmount) {
    return MSXPreIpoDisplay.headerAmount;
  }
  return '\$$text';
}

String _assetStatusText(BuildContext context, MSXPreIpoAssetStatus status) {
  switch (status) {
    case MSXPreIpoAssetStatus.pendingOpen:
      return context.l10n().wallet_pre_ipo_status_pending_open;
    case MSXPreIpoAssetStatus.open:
      return context.l10n().wallet_pre_ipo_status_open;
    case MSXPreIpoAssetStatus.locked:
      return context.l10n().wallet_pre_ipo_status_locked;
    case MSXPreIpoAssetStatus.redeemable:
      return context.l10n().wallet_pre_ipo_status_redeemable;
    case MSXPreIpoAssetStatus.ended:
      return context.l10n().wallet_pre_ipo_status_ended;
    case MSXPreIpoAssetStatus.unknown:
      return MSXPreIpoDisplay.headerAmount;
  }
}

Color _pnlColor(BuildContext context, String amount) {
  switch (MSXPreIpoDisplay.pnlTone(amount)) {
    case MSXPreIpoPnlTone.positive:
      return context.cvColors().positive;
    case MSXPreIpoPnlTone.negative:
      return context.cvColors().negative;
    case MSXPreIpoPnlTone.flat:
      return context.cvColors().textFirst;
  }
}
