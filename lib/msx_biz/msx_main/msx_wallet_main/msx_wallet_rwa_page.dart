import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_spot_funds_history/msx_enum/msx_spot_funds_history_enum.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_biz/msx_futures/msx_index.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_commons_params.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_tab_helper.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_rwa_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_balance.dart';
import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_rwa_contract_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_rwa_spot_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_utils.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_provider.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_withdraw_action_button.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_search_box_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_select_fiat_currency.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_check_fa_manager.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_wallets/msx_index.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dashed_underline_painter.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart'
    show RefreshController, SmartRefresher;

/// RWA 合约资产页的记录入口。打开资金流水，市场类型固定为 RWA 合约。
String msxRwaContractAssetRecordsRoute() {
  return MSXJCFuturesRouters.historyRecordPage(
    coinType: MSXKlineMarketType.rwaFutures,
    index: '3',
  );
}

/// RWA 现货记录弹窗「资产」：资金历史记录，充值、提现等 Tab 全部保留，默认停在充值；
/// 交易记录 Tab 查询 RWA 现货成交。
String msxRwaSpotAssetHistoryRoute() {
  return MSXRouterManifest.spotFundsHistoryMain(
    MSXSpotFundsHistoryTag.Deposit,
    product: MSXSpotProduct.rwa,
  );
}

/// RWA 现货记录弹窗「订单」：全部订单，产品固定为 RWA 现货。
String msxRwaSpotAssetRecordsRoute() {
  return MSXRouterManifest.spotAllOrdersPage(
    bizType: MSXBizType.spot,
    product: MSXSpotProduct.rwa,
  );
}

/// RWA 现货和 RWA 合约页。现货余额来自 rwa/balances，合约余额来自 rwa/balance/list。
class MSXWalletRwaPage extends ConsumerStatefulWidget {
  const MSXWalletRwaPage({super.key, required this.type});

  final MSXWalletRwaAccountType type;

  @override
  ConsumerState<MSXWalletRwaPage> createState() => _MSXWalletRwaPageState();
}

class _MSXWalletRwaPageState extends ConsumerState<MSXWalletRwaPage> {
  late final MSXWalletRwaController _controller;

  /// 下拉刷新状态跟随页面释放。Controller 由 GetX 注册，生命周期比页面长。
  final RefreshController _refreshController =
      RefreshController(initialRefresh: false);

  @override
  void initState() {
    super.initState();
    final tag = widget.type.tag;
    if (!Get.isRegistered<MSXWalletRwaController>(tag: tag)) {
      _controller = Get.put(MSXWalletRwaController(widget.type), tag: tag);
    } else {
      _controller = Get.find<MSXWalletRwaController>(tag: tag);
    }
  }

  @override
  void dispose() {
    // 页面销毁时兜底停止轮询，Controller 由 GetX 持有，生命周期比页面长。
    if (widget.type == MSXWalletRwaAccountType.contract) {
      _controller.stopContractPolling();
    }
    _refreshController.dispose();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    final success = await _controller.refreshBalance();
    if (!mounted) {
      return;
    }
    if (success) {
      _refreshController.refreshCompleted();
    } else {
      _refreshController.refreshFailed();
    }
  }

  void _onLifecycleEvent(LifecycleEvent event) {
    // visible 和 active 会在同一帧连续派发，只在 active（页面可交互）时加载，
    // 避免进入页面时对同一接口并发请求两次。
    if (event == LifecycleEvent.active) {
      _controller.gettingStatus();
      _controller.loadBalance();
    }
    // 只有 RWA 合约轮询：当前 Tab 可见且位于最上层时运行，
    // 切走 Tab、被弹窗或新页面盖住（inactive / invisible）时立即停止。
    if (widget.type != MSXWalletRwaAccountType.contract) {
      return;
    }
    switch (event) {
      case LifecycleEvent.active:
        _controller.startContractPolling();
        break;
      case LifecycleEvent.inactive:
      case LifecycleEvent.invisible:
        _controller.stopContractPolling();
        break;
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final coin = ref.watch(coinCovertDataProvider);
    final fiat = ref.watch(fiatConvertProvider);
    final body = Obx(() => _buildBody(context, coin, fiat));
    final walletType = widget.type == MSXWalletRwaAccountType.spot
        ? WALLET_RWA_SPOT
        : WALLET_RWA_CONTRACT;
    return ChildPageLifecycleWrapper(
      index: MSXWalletTabHelper.walletTypeToIndex(walletType),
      wantKeepAlive: true,
      onLifecycleEvent: _onLifecycleEvent,
      child: body,
    );
  }

  Widget _buildBody(BuildContext context, String coin, String fiat) {
    final showAsset = _controller.isShowAsset.value;
    final isSpot = widget.type == MSXWalletRwaAccountType.spot;
    final headerText = isSpot
        ? MSXRwaSpotBalanceDisplay.headerAmount(
            kind: _controller.balanceKind.value,
            totalUsdtAmount: _controller.totalUsdtAmount.value,
            totalBtcAmount: _controller.totalBtcAmount.value,
            pricingInBtc: coin.toLowerCase() == 'btc',
            usdtZeroText: getUSDTZeroAssetText(),
            btcZeroText: getBtcZeroAssetText(),
            format: (amount) =>
                amount.toTotalAssetDecimalString() ??
                MSXRwaSpotBalanceDisplay.failedText,
          )
        : _contractHeaderText(coin);
    final fiatText = isSpot
        ? MSXNewFundingBalanceDisplay.convertedAmount(
            kind: _controller.balanceKind.value,
            converted: _controller.balanceKind.value ==
                        MSXNewFundingBalanceKind.success &&
                    _controller.totalUsdtAmount.value != null
                ? _controller.repository.calculatePricingCurrency(
                    'usdt', _controller.totalUsdtAmount.value!)
                : null,
            zeroText: getUSDTZeroAssetText(),
          )
        : _contractFiatText();
    final assets =
        isSpot ? _controller.visibleAssets : const <MSXRwaSpotAssetRow>[];
    final contractAssets = isSpot
        ? const <MSXRwaContractBalance>[]
        : _controller.visibleContractBalances;
    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: ColoredBox(
        color: context.cvColors().bgFirst,
        // 整页下拉刷新，刷新头样式沿用全局配置，与币币现货、合约一致。
        child: SmartRefresher(
          controller: _refreshController,
          enablePullDown: true,
          enablePullUp: false,
          onRefresh: _onRefresh,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 80),
            children: [
              _buildHeader(
                  context, coin, fiat, showAsset, headerText, fiatText),
              if (!isSpot) _buildContractSummary(context, coin, showAsset),
              _buildActions(context),
              _buildListTools(context),
              if (isSpot)
                // 首次加载结束前留白，不先显示「暂无数据」
                if (!_controller.hasLoaded.value)
                  const SizedBox(height: 48)
                else if (assets.isEmpty)
                  _buildNoAsset(context)
                else
                  for (final asset in assets)
                    _buildAssetRow(context, asset, fiat, showAsset)
              else if (contractAssets.isEmpty)
                _buildNoAsset(context)
              else
                for (final balance in contractAssets)
                  _buildContractRow(context, balance, showAsset),
            ],
          ),
        ),
      ),
    );
  }

  /// 头部：总资产估值、眼睛、计价币种、法币折合。
  /// 右侧记录图标：现货进入 RWA 现货全部订单，合约进入 RWA 合约资金流水。
  Widget _buildHeader(
    BuildContext context,
    String coin,
    String fiat,
    bool showAsset,
    String headerText,
    String fiatText,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MSXUIConstants.commonPageMarginPro,
        MSXUIConstants.px_24,
        MSXUIConstants.commonPageMarginPro,
        MSXUIConstants.px_12,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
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
                                ? MsximageAsset
                                    .assetSvgMsxIconsWalletIconSeeEyes
                                : MsximageAsset
                                    .assetSvgMsxIconsWalletIconHideEyes,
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
                        showAsset ? headerText : getHideAssetText(),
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
                        showJCModalBottomSheet(context, null,
                            const MSXWalletSelectFiatCurrency(), 520);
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
                  showAsset
                      ? '≈${getFiatSymbol(fiat)}$fiatText'
                      : '≈${getFiatSymbol(fiat)}${getHideAssetText()}',
                  style: context.cvColors().textThird.s12W400,
                ),
              ],
            ),
          ),
          InkWell(
            onTap: _openRecords,
            child: context.walletOrderHistoryImage(),
          ),
        ],
      ),
    );
  }

  /// 操作区：现货含提现，合约含交易。交易进入交易页的 RWA 合约，不进普通 U 本位。
  Widget _buildActions(BuildContext context) {
    final actions = <_RwaAction>[
      if (widget.type.showTrade)
        _RwaAction(context.l10n().home_trade, _openRwaTrade, primary: true),
      _RwaAction(
        context.l10n().wallet_recharge_f,
        () => pushDepositDialog(context, type: ''),
        primary: !widget.type.showTrade,
      ),
      if (widget.type.showWithdraw)
        _RwaAction(context.l10n().wallet_withdrawal_f, () {}, withdraw: true),
      _RwaAction(
        context.l10n().wallet_transfer_f,
        () => widget.type == MSXWalletRwaAccountType.spot
            ? pushToTransfer(from: 'RWA_SPOT', to: 'FUND', currency: 'usdt')
            : pushToTransfer(
                from: 'FUTURES_RWA_U', to: 'FUND', currency: 'usdt'),
      ),
    ];
    // 边距与币币现货、合约的功能区一致：上 16、下 12。
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MSXUIConstants.commonPageMarginPro,
        MSXUIConstants.commonPageMarginPro,
        MSXUIConstants.commonPageMarginPro,
        MSXUIConstants.px_12,
      ),
      child: Row(
        children: [
          for (var i = 0; i < actions.length; i++) ...[
            if (i > 0) const SizedBox(width: MSXUIConstants.px_8),
            Expanded(
              child: actions[i].withdraw
                  ? MSXWithdrawActionButton(title: actions[i].title, onPressed: _openWithdraw)
                  : MSXCommonButton(
                actions[i].title,
                height: MSXUIConstants.px_40,
                borderRadius: 999,
                textSize: MSXUIConstants.textSize14,
                btnStyle: actions[i].primary
                    ? MSXCommonButtonStyle.black
                    : MSXCommonButtonStyle.gray,
                onTap: actions[i].onTap,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// 记录入口。订单和流水都是私有数据，未登录先去登录。
  /// 现货先弹窗选择资产或订单；合约直接进 RWA 合约资金流水。
  void _openRecords() {
    if (!MSXUserInfoManager().isLogin()) {
      pushToLogin();
      return;
    }
    if (widget.type == MSXWalletRwaAccountType.spot) {
      showWalletRecordEntrySheet(
        context,
        onAssets: () => context.push(msxRwaSpotAssetHistoryRoute()),
        onOrders: () => context.push(msxRwaSpotAssetRecordsRoute()),
      );
      return;
    }
    context.push(msxRwaContractAssetRecordsRoute());
  }

  /// 进入交易页的 RWA 合约 Tab。不带交易对，由交易页沿用当前 RWA 合约。
  void _openRwaTrade() {
    pushToRwaFuturesTrade();
  }

  /// 合约头部用 USDT 钱包余额。未开通按 0，查询失败按 --，不把体验金加进总额。
  String _contractHeaderText(String coin) {
    final kind = _contractFundingKind();
    final wallet = MSXRwaContractBalanceDisplay.usdtWalletBalance(
        _controller.contractBalances);
    String? btcConverted;
    if (kind == MSXNewFundingBalanceKind.success) {
      btcConverted = MSXAssistPriceRepository().calculateConvertPriceSting(
        coin: 'usdt',
        amount: wallet ?? '0',
        fiat: 'btc',
      );
    }
    return MSXNewFundingBalanceDisplay.headerAmount(
      kind: kind,
      usdtText: MSXNewFundingBalanceDisplay.usdtText(
        kind: kind,
        availableAmount: wallet,
        zeroText: getUSDTZeroAssetText(),
        format: (amount) =>
            amount.toTotalAssetDecimalString() ??
            MSXRwaContractBalanceDisplay.failedText,
      ),
      pricingInBtc: coin.toLowerCase() == 'btc',
      btcConverted: btcConverted,
      btcZeroText: getBtcZeroAssetText(),
    );
  }

  /// 法币折合按 USDT 钱包余额换算。未开通显示 0，换算失败显示 --。
  String _contractFiatText() {
    final kind = _contractFundingKind();
    final wallet = MSXRwaContractBalanceDisplay.usdtWalletBalance(
        _controller.contractBalances);
    return MSXNewFundingBalanceDisplay.convertedAmount(
      kind: kind,
      converted: kind == MSXNewFundingBalanceKind.success
          ? _controller.repository
              .calculatePricingCurrency('usdt', wallet ?? '0')
          : null,
      zeroText: getUSDTZeroAssetText(),
    );
  }

  /// 未开通和未登录都按清空展示 0，查询失败单独显示 --。
  MSXNewFundingBalanceKind _contractFundingKind() {
    switch (_controller.contractKind.value) {
      case MSXRwaContractViewKind.failed:
        return MSXNewFundingBalanceKind.failed;
      case MSXRwaContractViewKind.success:
        return MSXNewFundingBalanceKind.success;
      case MSXRwaContractViewKind.cleared:
      case MSXRwaContractViewKind.notOpened:
        return MSXNewFundingBalanceKind.cleared;
    }
  }

  Widget _buildNoAsset(BuildContext context) {
    // 空状态与币币现货、币币合约一致，使用默认文案「暂无数据」
    return MSXEmptyDataWidget(
      icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult),
      top: 48,
    );
  }

  /// 总资产下方：钱包余额和未实现盈亏。没有 USDT 记录按 0；有记录但 notProfit 缺失显示 --。
  Widget _buildContractSummary(
    BuildContext context,
    String coin,
    bool showAsset,
  ) {
    final kind = _contractFundingKind();
    final wallet = MSXRwaContractBalanceDisplay.usdtWalletBalance(
        _controller.contractBalances);
    final profit = MSXRwaContractBalanceDisplay.usdtNotProfit(
        _controller.contractBalances);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: MSXUIConstants.commonPageMarginPro,
        vertical: MSXUIConstants.px_12,
      ),
      child: Row(
        children: [
          Expanded(
            child: _summaryItem(
              context,
              title: context.l10n().flutter_wallet_balance,
              remind: context.l10n().flutter_wallet_balance_remind,
              amount: _summaryAmount(wallet, kind, coin, missingAsZero: true),
              coin: coin,
              showAsset: showAsset,
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 16),
              child: _summaryItem(
                context,
                title: context.l10n().flutter_wallet_unrealized_profit_loss,
                remind:
                    context.l10n().flutter_wallet_unrealized_profit_loss_remind,
                amount:
                    _summaryAmount(profit, kind, coin, missingAsZero: false),
                coin: coin,
                showAsset: showAsset,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 已开通且金额可解析才展示。未开通按 0。查询失败，或有 USDT 记录但未实现盈亏字段缺失，按 --。
  String _summaryAmount(
    String? amount,
    MSXNewFundingBalanceKind kind,
    String coin, {
    required bool missingAsZero,
  }) {
    if (kind == MSXNewFundingBalanceKind.failed) {
      return MSXRwaContractBalanceDisplay.failedText;
    }
    if (kind != MSXNewFundingBalanceKind.success) {
      return getZeroAssetText();
    }
    final parsed = amount;
    if (Decimal.tryParse(parsed ?? '') == null) {
      return missingAsZero
          ? getZeroAssetText()
          : MSXRwaContractBalanceDisplay.failedText;
    }
    var text = parsed!;
    if (coin.toLowerCase() == 'btc') {
      final converted = MSXAssistPriceRepository().calculateConvertPrice(
        coin: 'usdt',
        amount: text,
        fiat: 'btc',
      );
      if (converted == null) {
        return MSXRwaContractBalanceDisplay.failedText;
      }
      text = converted.toString();
    }
    return text.toDecimalString(
          minDigits: 8,
          scale: 8,
          mode: MSXRoundingMode.floor,
        ) ??
        MSXRwaContractBalanceDisplay.failedText;
  }

  Widget _summaryItem(
    BuildContext context, {
    required String title,
    required String remind,
    required String amount,
    required String coin,
    required bool showAsset,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () {
            showCommonTipsBottomSheetDialog(
              context,
              title: context.l10n().hint,
              content: remind,
              useInverseButtonStyle: true,
            );
          },
          child: Stack(
            children: [
              Text(
                '$title(${coin.toUpperCase()})',
                style: context.cvColors().textThird.s12W400,
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: -1,
                child: CustomPaint(
                  painter: MSXDashedUnderlinePainter(
                    color: context.cvColors().textThird,
                    strokeWidth: 2,
                    dashWidth: 3,
                    dashSpace: 2,
                  ),
                  size: const Size(double.infinity, 1),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          showAsset ? amount : getHideAssetText(),
          style: context.cvColors().textFirst.s14W500,
        ),
      ],
    );
  }

  /// 合约资产行：币种图标来自现货币种配置。布局、间距和顺序与币币合约资产行一致。
  /// 下面是钱包余额、净资产余额、抵扣金、体验金。净资产余额读 amount，缺失显示 --。
  Widget _buildContractRow(
    BuildContext context,
    MSXRwaContractBalance balance,
    bool showAsset,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MSXUIConstants.commonPageMarginPro,
        0,
        MSXUIConstants.commonPageMarginPro,
        MSXUIConstants.px_12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildCoinLogo(
                context,
                _controller.contractLogos[balance.coin.toLowerCase()],
              ),
              const SizedBox(width: MSXUIConstants.px_12),
              Text(
                balance.coin.toUpperCase(),
                style: context.cvColors().textFirst.s16W500,
              ),
            ],
          ),
          const SizedBox(height: MSXUIConstants.px_14),
          Row(
            children: [
              Expanded(
                child: _contractMetric(
                  context,
                  label: context.l10n().flutter_wallet_balance,
                  remind: context.l10n().flutter_wallet_balance_remind,
                  amount: balance.walletBalance,
                  showAsset: showAsset,
                ),
              ),
              Expanded(
                child: _contractMetric(
                  context,
                  label: context.l10n().flutter_wallets_futures_net_balance,
                  remind:
                      context.l10n().flutter_wallets_futures_net_balance_remind,
                  amount: balance.amount,
                  showAsset: showAsset,
                  alignEnd: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: MSXUIConstants.px_24),
          Row(
            children: [
              Expanded(
                child: _contractMetric(
                  context,
                  label: context.l10n().flutter_wallet_deductions,
                  remind: context.l10n().futures_coupom_tips,
                  amount: balance.coupon,
                  showAsset: showAsset,
                ),
              ),
              Expanded(
                child: _contractMetric(
                  context,
                  label: context.l10n().futures_contract_bill,
                  remind: context.l10n().trial_bonus_illustrate,
                  amount: balance.bonus,
                  showAsset: showAsset,
                  alignEnd: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 资产指标：虚线标签点击后弹出公式或用途说明，金额缺失显示 --。
  Widget _contractMetric(
    BuildContext context, {
    required String label,
    required String remind,
    required String? amount,
    required bool showAsset,
    bool alignEnd = false,
  }) {
    final text = showAsset
        ? (amount?.toTotalAssetDecimalString() ??
            MSXRwaContractBalanceDisplay.failedText)
        : getHideAssetText();
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        _dashedRemindText(
          context,
          title: label,
          remind: remind,
          style: context.cvColors().textThird.s12W400,
          lineColor: context.cvColors().textThird,
        ),
        const SizedBox(height: MSXUIConstants.px_2),
        Text(text, style: context.cvColors().textFirst.s14W400),
      ],
    );
  }

  /// 虚线文案。资产指标默认用「提示」作弹窗标题，隐藏 0 余额传入文案本身作标题。
  Widget _dashedRemindText(
    BuildContext context, {
    required String title,
    required String remind,
    required TextStyle style,
    required Color lineColor,
    String? dialogTitle,
  }) {
    return InkWell(
      onTap: () {
        showCommonTipsBottomSheetDialog(
          context,
          title: dialogTitle ?? context.l10n().hint,
          content: remind,
          useInverseButtonStyle: true,
        );
      },
      child: Stack(
        children: [
          Text(title, style: style),
          Positioned(
            left: 0,
            right: 0,
            bottom: -1,
            child: CustomPaint(
              painter: MSXDashedUnderlinePainter(
                color: lineColor,
                strokeWidth: 2,
                dashWidth: 3,
                dashSpace: 2,
              ),
              size: const Size(double.infinity, 1),
            ),
          ),
        ],
      ),
    );
  }

  /// 提现沿用现有安全校验和选币页，不改扣款账户。
  Future<void> _openWithdraw() async {
    await MSXSecurityCheckFaManager().checkSecurityInline(context, () {
      if (!(MSXUserInfoManager().getUserInfo()?.isCreatLoginPwd ?? false)) {
        showBasicDialog(
            context: context,
            title: context.l10n().tips,
            content: context.l10n().creat_password_tips,
            negativeText: context.l10n().cancel,
            positiveText: context.l10n().go_create,
            positiveOnPressed: () {
              context.popHybrid();
              MSXSecurityCenterRouters.pushToCreatePasswordPage(context);
            });
        return;
      }
      context.push(MSXWalletsRouters.withdrawWithCoinSelectPath(true));
    });
  }

  /// RWA 现货资产行进入独立产品详情，名称和余额不再读取普通现货账户。
  Widget _buildAssetRow(
    BuildContext context,
    MSXRwaSpotAssetRow row,
    String fiat,
    bool showAsset,
  ) {
    final asset = row.asset;
    final amount = asset.totalAmount?.toTotalAssetDecimalString() ??
        MSXRwaSpotBalanceDisplay.failedText;
    final converted = asset.convertUsdtAmount == null
        ? null
        : _controller.repository
            .calculatePricingCurrency('usdt', asset.convertUsdtAmount!);
    final fiatText = (converted == null || converted.isEmpty)
        ? MSXRwaSpotBalanceDisplay.failedText
        : converted;
    final showFiat = MSXRwaSpotBalanceDisplay.showRowFiat(converted);
    return InkWell(
      onTap: () => context.push(MSXWalletMainRouters.spotBillPage(
          currency: row.currency, product: MSXSpotProduct.rwa)),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: MSXUIConstants.commonPageMarginPro,
          vertical: MSXUIConstants.px_12,
        ),
        child: Row(
          children: [
            _buildCoinLogo(context, row.logo),
            const SizedBox(width: MSXUIConstants.px_12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.title,
                    style: context.cvColors().textFirst.s16W500,
                  ),
                  if (row.fullName.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      row.fullName,
                      style: context.cvColors().textThird.s12W400,
                    ),
                  ],
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  showAsset ? amount : getHideAssetText(),
                  style: context.cvColors().textFirst.s16W500,
                ),
                if (showFiat) ...[
                  const SizedBox(height: MSXUIConstants.px_1),
                  Text(
                    showAsset
                        ? '${getFiatSymbol(fiat)}$fiatText'
                        : '${getFiatSymbol(fiat)}${getHideAssetText()}',
                    style: context
                        .cvColors()
                        .textThird
                        .s12W400
                        .copyWith(height: 1.3),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 有 logo 时走网络图，加载中和缺图都回退到默认币图标。
  Widget _buildCoinLogo(BuildContext context, String? logo) {
    final placeholder = SvgPicture.asset(
      context.asset(MsximageAsset.assetSvgMsxIconsCoinDefault),
      width: MSXUIConstants.px_28,
      height: MSXUIConstants.px_28,
    );
    if (logo == null || logo.isEmpty) {
      return placeholder;
    }
    return SizedBox(
      width: MSXUIConstants.px_28,
      height: MSXUIConstants.px_28,
      child: MSXJCNetWorkImage(
        logo,
        isCircle: true,
        fit: BoxFit.fill,
        placeholderWidget: SvgPicture.asset(
          context.asset(MsximageAsset.assetSvgMsxIconsCoinDefault),
          width: MSXUIConstants.px_28,
          height: MSXUIConstants.px_28,
        ),
      ),
    );
  }

  /// 列表工具：隐藏 0 余额，搜索与现货、合约共用，点击后在右侧同行展开。
  /// 上下边距分别对齐币币现货（上 4+14、下 14）和币币合约（上 12、下 12+8）。
  Widget _buildListTools(BuildContext context) {
    final isSpot = widget.type == MSXWalletRwaAccountType.spot;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        MSXUIConstants.commonPageMarginPro,
        isSpot ? MSXUIConstants.px_18 : MSXUIConstants.px_12,
        MSXUIConstants.commonPageMarginPro,
        isSpot ? MSXUIConstants.px_14 : MSXUIConstants.px_20,
      ),
      child: Row(
        children: [
          InkWell(
            onTap: _controller.toggleHideZero,
            child: Row(
              children: [
                SvgPicture.asset(
                  context.asset(
                    _controller.hideZeroBalance.value
                        ? MsximageAsset.assetSvgMsxIconsCommonSquareCheckedIcon
                        : MsximageAsset
                            .assetSvgMsxIconsCommonSquareUncheckedIcon,
                  ),
                  width: MSXUIConstants.px_12,
                  height: MSXUIConstants.px_12,
                ),
                const SizedBox(width: MSXUIConstants.px_4),
                // 文案单独弹出说明，勾选框仍切换隐藏。RWA 按钱包余额是否为 0 隐藏。
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: _dashedRemindText(
                    context,
                    title: context.l10n().wallet_hide_zero_asset,
                    remind: context.l10n().wallet_rwa_hide_zero_asset_tips,
                    dialogTitle: context.l10n().wallet_hide_zero_asset,
                    style: context.cvColors().textFirst.s12W400,
                    lineColor: context.cvColors().textFirst,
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
    );
  }
}

class _RwaAction {
  const _RwaAction(this.title, this.onTap, {this.primary = false, this.withdraw = false});

  final String title;
  final VoidCallback onTap;
  final bool primary;
  final bool withdraw;
}
