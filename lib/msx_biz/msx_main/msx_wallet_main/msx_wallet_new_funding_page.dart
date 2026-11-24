import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_commons_params.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_tab_helper.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_new_funding_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_transfer_entry.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_utils.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_search_box_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_provider.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_withdraw_action_button.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_select_fiat_currency.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_check_fa_manager.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_wallets/msx_index.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart'
    show RefreshController, SmartRefresher;

/// 新资金账户页。充值、提现仍打开现有页面。划转默认从资金账户到现货。
class MSXWalletNewFundingPage extends ConsumerStatefulWidget {
  const MSXWalletNewFundingPage({super.key});

  @override
  ConsumerState<MSXWalletNewFundingPage> createState() =>
      _MSXWalletNewFundingPageState();
}

class _MSXWalletNewFundingPageState
    extends ConsumerState<MSXWalletNewFundingPage> {
  late final MSXWalletNewFundingController _controller;

  /// 下拉刷新状态跟随页面释放。Controller 由 GetX 注册，生命周期比页面长。
  final RefreshController _refreshController =
      RefreshController(initialRefresh: false);

  @override
  void initState() {
    super.initState();
    if (!Get.isRegistered<MSXWalletNewFundingController>()) {
      _controller = Get.put(MSXWalletNewFundingController());
    } else {
      _controller = Get.find<MSXWalletNewFundingController>();
    }
  }

  @override
  void dispose() {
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
    if (event == LifecycleEvent.active || event == LifecycleEvent.visible) {
      _controller.gettingStatus();
      _controller.loadBalance();
    }
  }

  @override
  Widget build(BuildContext context) {
    final coin = ref.watch(coinCovertDataProvider);
    final fiat = ref.watch(fiatConvertProvider);
    return ChildPageLifecycleWrapper(
      index: MSXWalletTabHelper.walletTypeToIndex(WALLET_NEW_FUNDING),
      wantKeepAlive: true,
      onLifecycleEvent: _onLifecycleEvent,
      child: Obx(() {
        final showAsset = _controller.isShowAsset.value;
        final kind = _controller.balanceKind.value;
        final valuation = _controller.totalUsdtAmount.value;
        final quantity = _controller.usdtQuantity.value;
        String formatAmount(String amount) =>
            amount.toTotalAssetDecimalString() ??
            MSXNewFundingBalanceDisplay.failedText;
        // 头部用折 U / 折 BTC 估值，列表用 USDT 数量。法币按各自金额折算。
        final headerUsdtText = MSXNewFundingBalanceDisplay.usdtText(
          kind: kind,
          availableAmount: valuation,
          zeroText: getUSDTZeroAssetText(),
          format: formatAmount,
        );
        final quantityText = MSXNewFundingBalanceDisplay.usdtText(
          kind: kind,
          availableAmount: quantity,
          zeroText: getUSDTZeroAssetText(),
          format: formatAmount,
        );
        final headerText = MSXNewFundingBalanceDisplay.headerAmount(
          kind: kind,
          usdtText: headerUsdtText,
          pricingInBtc: coin.toLowerCase() == 'btc',
          btcConverted: kind == MSXNewFundingBalanceKind.success
              ? _controller.totalBtcAmount.value?.toTotalAssetDecimalString()
              : null,
          btcZeroText: getBtcZeroAssetText(),
        );
        final headerFiatText = MSXNewFundingBalanceDisplay.convertedAmount(
          kind: kind,
          converted:
              kind == MSXNewFundingBalanceKind.success && valuation != null
                  ? MSXWalletRepository()
                      .calculatePricingCurrency('usdt', valuation)
                  : null,
          zeroText: getUSDTZeroAssetText(),
        );
        final rowFiatText = MSXNewFundingBalanceDisplay.convertedAmount(
          kind: kind,
          converted: kind == MSXNewFundingBalanceKind.success &&
                  quantity != null
              ? MSXWalletRepository().calculatePricingCurrency('usdt', quantity)
              : null,
          zeroText: getUSDTZeroAssetText(),
        );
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
                  _buildHeader(context, coin, fiat, showAsset, headerText,
                      headerFiatText),
                  _buildActions(context),
                  _buildListTools(context),
                  if (_controller.showUsdt)
                    _buildUsdtRow(
                        context, fiat, showAsset, quantityText, rowFiatText)
                  else
                    // 空状态与币币现货、合约及 RWA 一致，使用默认文案「暂无数据」
                    MSXEmptyDataWidget(
                      icon: context
                          .asset(MsximageAsset.assetSvgMsxIconsNoResult),
                      top: 48,
                    ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  /// 头部：总资产估值、眼睛、计价币种、法币折合，右侧进入资金流水。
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
            onTap: () {
              pushNewFundingHistory(context);
            },
            child: context.walletOrderHistoryImage(),
          ),
        ],
      ),
    );
  }

  /// 操作区：充值、提现、划转。提现是设计稿之外按需求补上的。
  Widget _buildActions(BuildContext context) {
    final actions = <_FundingAction>[
      _FundingAction(
        context.l10n().wallet_recharge_f,
        () => pushDepositDialog(context, type: ''),
        primary: true,
      ),
      _FundingAction(context.l10n().wallet_withdrawal_f, () {}, withdraw: true),
      _FundingAction(
        context.l10n().wallet_transfer_f,
        () {
          final entry =
              MSXWalletTransferEntry.forWalletType(WALLET_NEW_FUNDING);
          if (entry == null) {
            return;
          }
          pushToTransfer(
              from: entry.from, to: entry.to, currency: entry.currency);
        },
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

  /// 提现沿用现有安全校验和选币页，提现页可用额取资金账户。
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

  /// 列表工具：隐藏 0 余额。搜索与现货、合约共用，点击图标后在右侧同行展开。
  /// 尺寸和边距与币币现货一致：勾选框 12、文字 12 号，上 4+14、下 14。
  Widget _buildListTools(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MSXUIConstants.commonPageMarginPro,
        MSXUIConstants.px_18,
        MSXUIConstants.commonPageMarginPro,
        MSXUIConstants.px_14,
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
    );
  }

  /// 资产行只展示 USDT 的账面数量和法币估值。尺寸和颜色与币币现货资产行一致。
  Widget _buildUsdtRow(
    BuildContext context,
    String fiat,
    bool showAsset,
    String usdtText,
    String fiatText,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: MSXUIConstants.commonPageMarginPro,
        vertical: MSXUIConstants.px_12,
      ),
      child: Row(
        children: [
          SvgPicture.asset(
            context.asset(MsximageAsset.assetSvgMsxWalletsUsdt, noDark: true),
            width: MSXUIConstants.px_28,
            height: MSXUIConstants.px_28,
          ),
          const SizedBox(width: MSXUIConstants.px_12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('USDT', style: context.cvColors().textFirst.s16W500),
                const SizedBox(height: MSXUIConstants.px_2),
                Text('USDT', style: context.cvColors().textThird.s12W400),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                showAsset ? usdtText : getHideAssetText(),
                style: context.cvColors().textFirst.s16W500,
              ),
              const SizedBox(height: MSXUIConstants.px_1),
              Text(
                showAsset
                    ? '${getFiatSymbol(fiat)}$fiatText'
                    : '${getFiatSymbol(fiat)}${getHideAssetText()}',
                style:
                    context.cvColors().textThird.s12W400.copyWith(height: 1.3),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FundingAction {
  const _FundingAction(this.title, this.onTap, {this.primary = false, this.withdraw = false});

  final String title;
  final VoidCallback onTap;
  final bool primary;
  final bool withdraw;
}
