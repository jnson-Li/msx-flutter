import 'dart:async';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_spot_bill_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_utils.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_mxc_wallet_bill_type.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_provider.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_spot_bill_item.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_bill_shimmer.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_check_fa_manager.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_corporate_action/msx_controller/msx_corporate_action_halt_controller.dart';
import 'package:msx/msx_corporate_action/msx_repository/msx_corporate_action_repository.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_halt_banner_text.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_notice_banner.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_company_name.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_spot_funds_history/msx_enum/msx_spot_funds_history_enum.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_wallets/msx_index.dart';
import 'package:msx/msx_wallets/msx_widget/msx_wallets_select_withdraw_type.dart';
import 'package:msx/msx_extension/msx_iterable_ext.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';

import 'package:msx/generated/jc_assets.dart';
import 'package:skeletonizer/skeletonizer.dart';

import 'package:msx/main.dart';

import '../../../msx_apis/msx_config/msx_spot_user_balance_repository.dart';

class MSXWalletSpotBill extends ConsumerStatefulWidget {
  final String currency;

  /// 以下参数仅供测试注入；为空时使用真实 Controller、公司行动仓库和市场配置缓存。
  final MSXWalletSpotBillController? controller;
  final MSXCorporateActionRepository? corporateActionRepository;
  final MSXSpotMarketConfig? Function(String symbol)? marketConfigResolver;

  const MSXWalletSpotBill({
    super.key,
    required this.currency,
    this.controller,
    this.corporateActionRepository,
    this.marketConfigResolver,
  });

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSXWalletSpotBillState();
  }
}

class MSXWalletSpotBillState extends ConsumerState<MSXWalletSpotBill> {
  late final MSXWalletSpotBillController _mController =
      widget.controller ?? Get.put(MSXWalletSpotBillController());

  /// 公司行动提醒（C-4 公开接口）：只对 RWA 标的请求，只在 [_loadHaltStatus] 中触发，
  /// 不在 build 中请求；页面销毁时释放。
  late final MSXCorporateActionHaltController _haltController =
      MSXCorporateActionHaltController(
          repository: widget.corporateActionRepository);
  Worker? _tickersWorker;

  @override
  void initState() {
    _mController.setCurrencyStr(widget.currency);
    _mController.init();
    // 币种的交易对列表加载完成（含每次页面重新可见后的刷新）后，再查公司行动状态
    _tickersWorker = ever(_mController.tickers, (_) => _loadHaltStatus());
    super.initState();
  }

  /// 当前页展示的 RWA 交易对：取第一个交易对（与「去交易」列表第一项一致），
  /// 且该交易对配置带公司名才视为 RWA 标的，普通币种不请求 C-4。
  MSXSpotMarketConfig? get _rwaMarketConfig {
    final symbol = _mController.tickers.firstOrNull?.symbol;
    if (symbol == null || symbol.isEmpty) return null;
    // build 中调用，只读已加载的配置缓存，不触发网络刷新
    final config = widget.marketConfigResolver?.call(symbol) ??
        MSXSpotMarketConfigRepository().peekSpotMarketConfig(symbol: symbol);
    final hasCompany = (config?.companyNameZh?.trim().isNotEmpty ?? false) ||
        (config?.companyNameEn?.trim().isNotEmpty ?? false);
    return hasCompany ? config : null;
  }

  void _loadHaltStatus() {
    // 非 RWA 标的传 null：清空状态且不发请求
    _haltController.load(_rwaMarketConfig?.symbol);
  }

  /// 公司行动横幅：停牌或有预告时展示，其余情况不占位。
  Widget _buildHaltBanner() {
    return ListenableBuilder(
      listenable: _haltController,
      builder: (context, _) {
        final config = _rwaMarketConfig;
        if (config == null) return const SizedBox.shrink();
        final text = msxCorporateActionHaltBannerText(
          context,
          _haltController.statusOf(config.symbol),
          companyName: msxRwaLocalizedCompanyName(
            chinese: MSXAppInfoManager().languageIsChinese(),
            companyNameZh: config.companyNameZh,
            companyNameEn: config.companyNameEn,
          ),
          symbolCode: widget.currency.toUpperCase(),
        );
        if (text == null) return const SizedBox.shrink();
        return MSXCorporateActionNoticeBanner.text(
          key: const ValueKey('wallet_spot_bill_halt_banner'),
          text: text,
        );
      },
    );
  }

  @override
  void dispose() {
    _tickersWorker?.dispose();
    _haltController.dispose();
    super.dispose();
    if (widget.controller == null) {
      Get.delete<MSXWalletSpotBillController>();
    }
  }

  void _lifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.visible:
        if (!MSXUserInfoManager().isLogin() &&
            event == LifecycleEvent.invisible) {
          // 如果token失效，回到首页
          context.go("/");
          eventBus.fire(MSXHomeTabSelectEvent(), sticky: true);
          return;
        }
        _mController.fetchUserBalance();
        _mController.getCurrencyMarket(widget.currency);
        _mController.getSpotBill();
        break;
      default:
    }
  }

  @override
  Widget build(BuildContext context) {
    _mController.isSubAccount.value = MSXUserInfoManager().isSubAccount();
    final fiatConvert = ref.watch(fiatConvertProvider);
    return Scaffold(
      // 标题监听 currency：RWA 配置异步回落后需刷新 logo / 符号。
      appBar: MSXJCAppBar(
        titleWidget: Obx(() {
          final config = _mController.currency.value;
          final logo = config?.logo ?? '';
          final title = (config?.displayName?.trim().isNotEmpty ?? false)
              ? config!.displayName!.toUpperCase()
              : (config?.currency?.toUpperCase() ?? '');
          return Row(
            mainAxisSize: MainAxisSize.max,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: MSXUIConstants.px_20,
                height: MSXUIConstants.px_20,
                child: MSXJCNetWorkImage(
                  logo,
                  isCircle: true,
                  fit: BoxFit.fill,
                  placeholderWidget: SvgPicture.asset(
                      MsximageAsset.assetSvgMsxIconsCoinDefault),
                ),
              ),
              const SizedBox(width: MSXUIConstants.px_12),
              Text(title,
                  style: context
                      .h2()
                      .copyWith(fontWeight: MSXFontWeightXT.medium2)),
            ],
          );
        }),
      ),
      body: SafeArea(
        bottom: true,
        child: PageViewLifecycleWrapper(
            onLifecycleEvent: _lifecycleEvent,
            child: Obx(
              () => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 公司行动提醒：紧贴标题栏下方
                  _buildHaltBanner(),
                  Expanded(
                    child: SmartRefresher(
                      controller: _mController.refreshController,
                      onLoading: () {
                        _mController.onRefresh();
                      },
                      onRefresh: () {
                        _mController.nextID.value = '';
                        _mController.onRefresh();
                      },
                      enablePullDown: true,
                      enablePullUp: _mController.total.value?.hasNext ?? true,
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: ListView(
                        // crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          getAssetHeader(fiatConvert),
                          const SizedBox(
                            height: MSXUIConstants.px_24,
                          ),
                          getAvaliableHeader(),
                          if (Global.channelConfigModel?.appConfig
                                  ?.hideWeb3Wallet ==
                              false)
                          const SizedBox(
                            height: MSXUIConstants.px_24,
                          ),
                          MSXCommonDividerLine(
                            color: context.cvColors().borderSubtle,
                          ),
                          _leftTitleRightArrowView(
                              title: context.l10n().wallet_go_trade, // 去交易
                              onTap: () {
                                pushToSpotTrade();
                              }),
                          getHomeMarketList(),
                          Container(
                            alignment: Alignment.centerLeft,
                            height: MSXUIConstants.px_44,
                            padding: const EdgeInsets.symmetric(
                                horizontal: MSXUIConstants.commonPageMarginPro),
                            child: Text(context.l10n().wallet_bill_records,
                                style: context.cvColors().textFirst.s16W500),
                          ),
                          TabBar(
                              isScrollable: true,
                              dividerHeight: 0,
                              padding: const EdgeInsets.only(
                                  top: MSXUIConstants.px_4,
                                  bottom: MSXUIConstants.px_4,
                                  left: MSXUIConstants.commonPageMarginPro,
                                  right: MSXUIConstants.commonPageMarginPro),
                              labelPadding: EdgeInsets.zero,
                              tabAlignment: TabAlignment.start,
                              labelStyle: context.cvColors().textFirst.s12W500,
                              unselectedLabelStyle:
                                  context.cvColors().textThird.s12W500,
                              indicator: const MSXJCCustomIndicator(
                                  indHeight: 0, indWidth: 0),
                              controller: _mController.tabController,
                              tabs: _mController.allTyps
                                  .mapIndexed((index, e) =>
                                      getTab(e.desc(context), index))
                                  .toList()),
                          recordsBody()
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: MSXUIConstants.commonPageMarginPro,
                        vertical: MSXUIConstants.px_10),
                    child: Row(
                      children: [
                        Expanded(
                            child: MSXGeneralButton(
                          label: context.l10n().wallet_withdrawal_f,
                          style: MSXGeneralButtonStyle.secondary,
                          expanded: true,
                          onTap: () {
                            _widthdraw();
                          },
                        )),
                        const SizedBox(
                          width: MSXUIConstants.px_12,
                        ),
                        Expanded(
                            child: MSXGeneralButton(
                          label: context.l10n().wallet_recharge_f,
                          style: MSXGeneralButtonStyle.primary,
                          expanded: true,
                          onTap: () {
                            if (_mController.currency.value?.depositStatus ==
                                0) {
                              XCMToast.error(
                                  context.l10n().wallet_pause_deposits);
                              return;
                            }
                            pushToDeposit(coin: widget.currency);
                          },
                        )),
                      ],
                    ),
                  )
                ],
              ),
            )),
      ),
    );
  }

  Widget recordsBody() {
    if (_mController.firstLoad.value) {
      List<Widget> list = [];
      for (var i = 0; i < 10; i++) {
        list.add(const MSXWalletSpotBillShimmer());
      }
      return Column(
        children: list,
      );
    } else if (_mController.billList.isEmptyOrNull) {
      return MSXEmptyDataWidget(
          icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult));
    } else {
      return Column(
        children: _mController.billList
            .map((e) => MSXWalletSpotBillItemWidget(item: e))
            .toList(),
      );
    }
  }

  Widget getTab(String? title, int index) {
    return Container(
      height: MSXUIConstants.px_24,
      padding: const EdgeInsets.symmetric(
          vertical: MSXUIConstants.px_4, horizontal: MSXUIConstants.px_12),
      decoration: BoxDecoration(
          color: _mController.mTabSelect.value == index
              ? context.cvColors().layerCard
              : context.cvColors().bgFirst,
          borderRadius: BorderRadius.circular(MSXUIConstants.px_4)),
      child: Tab(
        child: Text(title ?? ''),
      ),
    );
  }

  Widget getHomeMarketList() {
    if (_mController.firstLoad.value) {
      return const MSXBillHomeMarketShimmer();
    }
    if (_isEmptyHomeMarket) {
      return const SizedBox(
        height: 16,
      );
    }
    return _mController.tickers.length < 0
        ? const SizedBox()
        : Padding(
            padding: const EdgeInsets.only(
                left: MSXUIConstants.commonPageMarginPro,
                bottom: MSXUIConstants.px_10),
            child: TabBar(
                isScrollable: true,
                labelPadding:
                    const EdgeInsets.only(right: MSXUIConstants.commonPageMarginPro),
                indicatorWeight: 0,
                indicator: const MSXJCCustomIndicator(indHeight: 0, indWidth: 0),
                controller: _mController.tabTickerController,
                tabs: _mController.tickers
                    .map((ticker) => getTickerWidget(ticker))
                    .toList()),
          );
  }

  bool get _isEmptyHomeMarket => _mController.tickers.isEmpty;

  Widget _leftTitleRightArrowView({
    required String title,
    GestureTapCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title,
              textAlign: TextAlign.left,
              style: context.cvColors().textFirst.s16W500),
          SvgPicture.asset(
            MsximageAsset.assetSvgMsxIconsCommonArrowRight,
            colorFilter:
                ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcIn),
          ),
        ],
      ).intoPadding(
          padding: const EdgeInsets.only(
              top: 22,
              bottom: MSXUIConstants.px_14,
              left: MSXUIConstants.px_16,
              right: MSXUIConstants.px_16)),
    );
  }

  Widget getTickerWidget(MSXSpotTicker24h ticker) {
    // 去交易卡片的展示名按当前产品目录读取，RWA 不回落到币币市场缓存。
    MSXSpotMarketConfig? config =
        MSXSpotMarketConfigRepository.forProduct(_mController.product.value)
            .getSpotMarketConfig(symbol: ticker.symbol ?? '');
    String? displayName = config?.displayName;

    String base = displayName?.split('/').first ?? '';
    String quote = displayName?.split('/').last ?? '';
    double priceChangeRate =
        (double.tryParse(ticker.changeRate ?? '') ?? 0.0) * 100.0;
    String changeRate =
        priceChangeRate.toString().toDecimalString(scale: 2, minDigits: 2) ??
            "";
    changeRate = "$changeRate%";

    return InkWell(
      onTap: () {
        pushToSpotTrade(
          symbol: ticker.symbol ?? '',
          rwa: _mController.product.value == MSXSpotProduct.rwa,
        );
      },
      child: Container(
        padding: const EdgeInsets.only(
            left: MSXUIConstants.px_12,
            top: MSXUIConstants.px_8,
            right: MSXUIConstants.px_8,
            bottom: MSXUIConstants.px_8),
        width: MSXUIConstants.px_140,
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border:
                Border.all(color: context.cvColors().borderSubtle, width: 1)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AutoSizeText.rich(
              maxLines: 1,
              minFontSize: 8,
              TextSpan(
                children: [
                  TextSpan(
                      text: base.toUpperCase(),
                      style: context.cvColors().textFirst.s12W500),
                  TextSpan(
                      text: '/${quote.toUpperCase()}',
                      style: context.cvColors().textThird.s12W400),
                ],
              ),
            ),
            const SizedBox(
              height: MSXUIConstants.px_12,
            ),
            AutoSizeText(
                maxLines: 1,
                minFontSize: 8,
                ticker.close?.toDecimalString() ?? '',
                style: context.cvColors().textFirst.s14W500),
            AutoSizeText(
                maxLines: 1,
                minFontSize: 8,
                changeRate,
                style: context.font12().copyWith(
                    fontWeight: MSXFontWeightXT.w400,
                    color: priceChangeRate >= 0
                        ? context.cvColors().positive
                        : context.cvColors().negative)),
          ],
        ),
      ),
    );
  }

  ///可用不可用资产区域
  Widget getAvaliableHeader() {
    String frozenAmount =
        _mController.balance.value?.assets?.firstOrNull?.frozenAmount ?? '0';
    Decimal frozenDecimal = Decimal.fromJson(frozenAmount);
    bool needHidden = frozenDecimal.toDouble() == 0;

    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: MSXUIConstants.commonPageMarginPro),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          SizedBox(
            width: (MediaQuery.of(context).size.width - 40) / 2.0,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.l10n().flutter_wallet_margin_available,
                    style: context.cvColors().textThird.s12W400),
                const SizedBox(
                  height: MSXUIConstants.px_4,
                ),
                _mController.isLoadBalance.value == true
                    ? const Bone(width: 50, height: 15, uniRadius: 100)
                        .intoShimmer(context)
                    : Text(
                        _mController.isShowAsset.value
                            ? (_mController.balance.value?.assets?.firstOrNull
                                            ?.availableAmount ??
                                        '0.00')
                                    .toDecimalString(
                                        scale: _mController
                                                .currency.value?.maxPrecision ??
                                            18,
                                        minDigits: _mController
                                                .currency.value?.maxPrecision ??
                                            18) ??
                                ''
                            : getHideAssetText(),
                        style: context.cvColors().textFirst.s14W500,
                      )
              ],
            ),
          ),
          SizedBox(
            width: (MediaQuery.of(context).size.width - 40) / 2.0,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: () {
                    if (needHidden) {
                      return;
                    }
                    showNotAvaliable();
                  },
                  child: Container(
                    decoration: needHidden
                        ? const BoxDecoration()
                        : BoxDecoration(
                            border: RDottedLineBorder(
                              dottedLength: 1,
                              dottedSpace: 2,
                              bottom: BorderSide(
                                color: context.cvColors().textDisable,
                              ),
                            ),
                          ),
                    child: Text(
                      context.l10n().not_available,
                      style: context.cvColors().textThird.s12W400,
                    ),
                  ),
                ),
                const SizedBox(
                  height: MSXUIConstants.px_4,
                ),
                //0.00000000
                _mController.isLoadBalance.value == true
                    ? const Bone(width: 50, height: 15, uniRadius: 100)
                        .intoShimmer(context)
                    : Text(
                        _mController.isShowAsset.value
                            ? (_mController.balance.value?.assets?.firstOrNull
                                            ?.frozenAmount ??
                                        '0.00')
                                    .toDecimalString(
                                        scale: _mController
                                                .currency.value?.maxPrecision ??
                                            18,
                                        minDigits: _mController
                                                .currency.value?.maxPrecision ??
                                            18) ??
                                ''
                            : getHideAssetText(),
                        style: context.cvColors().textFirst.s14W500,
                      )
              ],
            ),
          ),
        ],
      ),
    );
  }

  void showNotAvaliable() {
    if (_mController.isLoadBalance.value == true) {
      return;
    }
    MSXAsset? asset = _mController.balance.value?.assets?.firstOrNull;

    String withdraw = asset?.withdraw ?? '0'; //提现
    String withdrawTitle = context.l10n().not_avaliable_withdrawing;

    String trade = asset?.trade ?? '0'; // 委托
    String tradeTitle = context.l10n().not_avaliable_spot; // 现货委托

    String lock = asset?.lock ?? '0'; //锁仓
    String lockTitle = context.l10n().lock;

    final frozen = asset?.otherFrozenAmount.toString() ?? '0';
    String frozenTitle = context.l10n().not_avaliable_other;
    showJCSafeModalBottomSheet(
        context,
        context.l10n().not_available_detail,
        Container(
          constraints: const BoxConstraints(minHeight: 100),
          child: Padding(
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 10),
            child: Column(
              children: [
                InkWell(
                    onTap: () {
                      if (Decimal.fromJson(withdraw).toDouble() > 0) {
                        if (_mController.currency.value == null) {
                          return;
                        }
                        pushFundingRecords(context,
                            index: MSXSpotFundsHistoryTag.Withdraw);
                      }
                    },
                    child: noAvaliableWidgetItem(withdrawTitle, withdraw)),
                InkWell(
                    onTap: () {
                      if (Decimal.fromJson(trade).toDouble() > 0) {
                        // pushFundingRecords(context, index: "withdraw");
                        pushSpotMarginOrder(bizType: "SPOT");
                      }
                    },
                    child: noAvaliableWidgetItem(tradeTitle, trade)),
                InkWell(
                    onTap: () {
                      Future.delayed(const Duration(milliseconds: 100), () {
                        String router =
                            MSXWalletMainRouters.spotLockPage(widget.currency);
                        context.push(router);
                      });
                    },
                    child: noAvaliableWidgetItem(lockTitle, lock)),
                noAvaliableWidgetItem(frozenTitle, frozen),
                const SizedBox(
                  height: 16,
                ),
                InkWell(
                  onTap: () {
                    context.pop();
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: context.cvColors().textFirst,
                      borderRadius: BorderRadius.circular(24.0),
                    ),
                    height: 48,
                    child: Center(
                      child: Text(
                        context.l10n().ok,
                        style: context
                            .h2()
                            .copyWith(color: context.cvColors().white),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        null);
  }

  ///头部区域
  Widget getAssetHeader(String fiatConvert) {
    if (_mController.isLoadBalance.value == true) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(
            MSXUIConstants.commonPageMarginPro,
            MSXUIConstants.commonPageMarginPro,
            MSXUIConstants.commonPageMarginPro,
            0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n().wallet_total_asset,
              style: context.cvColors().textFirst.s14W400,
            ),
            const SizedBox(
              height: MSXUIConstants.px_4,
            ),
            const Bone(width: 100, height: 20, uniRadius: 100)
                .intoShimmer(context),
            const SizedBox(
              height: 4,
            ),
            const Bone(width: 200, height: 20, uniRadius: 100)
                .intoShimmer(context),
          ],
        ),
      );
    } else {
      MSXAsset? asset = _mController.balance.value?.assets?.firstOrNull;
      Decimal totalAmount = Decimal.fromInt(0);
      if (asset == null) {
        totalAmount = Decimal.fromInt(0);
      } else {
        totalAmount = Decimal.fromJson(asset.availableAmount ?? '') +
            Decimal.fromJson(asset.frozenAmount ?? '');
      }

      return Padding(
        padding: const EdgeInsets.fromLTRB(
            MSXUIConstants.commonPageMarginPro,
            MSXUIConstants.commonPageMarginPro,
            MSXUIConstants.commonPageMarginPro,
            0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  context.l10n().wallet_total_asset,
                  style: context.cvColors().textFirst.s14W400,
                ),
                InkWell(
                  onTap: () {
                    _mController
                        .changeAssetStatus(!_mController.isShowAsset.value);
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(4.0),
                    child: SvgPicture.asset(
                      context.asset(
                          _mController.isShowAsset.value
                              ? MsximageAsset.assetSvgMsxIconsWalletIconSeeEyes
                              : MsximageAsset.assetSvgMsxIconsWalletIconHideEyes,
                          noDark: true),
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst, BlendMode.srcIn),
                      height: MSXUIConstants.px_14,
                      width: MSXUIConstants.px_14,
                    ),
                  ),
                ),
                Expanded(child: Container()),
                InkWell(
                    onTap: () {
                      pushFundingRecords(context,
                          index: MSXSpotFundsHistoryTag.Deposit);
                    },
                    child: context.walletOrderHistoryImage())
              ],
            ),
            const SizedBox(
              height: MSXUIConstants.px_6,
            ),
            AutoSizeText(
              minFontSize: 8,
              maxLines: 1,
              _mController.isShowAsset.value
                  ? totalAmount.toString().toDecimalString(
                          scale:
                              _mController.currency.value?.maxPrecision ?? 18,
                          minDigits:
                              _mController.currency.value?.maxPrecision ??
                                  18) ??
                      ""
                  : getHideAssetText(),
              style: context.cvColors().textFirst.s32W600,
            ),
            if (_mController.currency.value?.isListing == 1)
              Padding(
                padding: const EdgeInsets.only(top: MSXUIConstants.px_4),
                child: Text(
                    _mController.isShowAsset.value
                        ? "≈${getFiatSymbol(fiatConvert)}${_mController.convertAmount.value}"
                        : '≈${getFiatSymbol(fiatConvert)}${getHideAssetText()}',
                    style: context.cvColors().textThird.s12W400),
              ),
          ],
        ),
      );
    }
  }

  Widget noAvaliableWidgetItem(String title, String value) {
    double valueDecimal = Decimal.fromJson(value).toDouble();
    bool hiddenNex = false;
    if (title == context.l10n().not_avaliable_other) {
      hiddenNex = true;
    } else {
      hiddenNex = valueDecimal == 0;
    }
    return Offstage(
      offstage: valueDecimal <= 0,
      child: Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: context.h8().copyWith(
                  color: context.cvColors().textDisable,
                  fontWeight: MSXFontWeightXT.medium),
            ),
            Row(
              children: [
                Text(
                  value.toDecimalString(
                          scale:
                              _mController.currency.value?.maxPrecision ?? 18,
                          minDigits:
                              _mController.currency.value?.maxPrecision ??
                                  18) ??
                      '',
                  style: context.h8().copyWith(
                      fontWeight: MSXFontWeightXT.medium,
                      color: context.cvColors().textFirst),
                ),
                hiddenNex == false
                    ? const SizedBox(
                        width: 4,
                      )
                    : const SizedBox(),
                hiddenNex == false
                    ? SvgPicture.asset(
                        width: 5,
                        height: 8,
                        context.asset(MsximageAsset.assetSvgMsxThirdPayP2p))
                    : const SizedBox(),
              ],
            ),
          ],
        ),
      ),
    );
  }



  ///提现
  Future<void> _widthdraw() async {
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
    final ifShowEscort =
        await MSXSpotUserBalanceRepositor().getIfShowFortyFiveDaysEscort();

    showJCModalBottomSheet(
        context,
        context.l10n().wallet_withdraw_select_type,
        MSXWalletSelectWithdrawType(
          currency: _mController.currency.value?.currency ?? 'usdt',
          ifShowEscort: ifShowEscort &&
              _mController.currency.value?.currency?.toLowerCase() == "usdt",
          callBack: (index) {
            MSXSecurityCheckFaManager().checkSecurity(context, () {
              context.push(
                  '${MSXWalletsRouters.withdrawMainPath}?type=$index&coin=${_mController.currency.value?.currency ?? 'usdt'}');
            });
          },
        ),
        ifShowEscort &&
                _mController.currency.value?.currency?.toLowerCase() == "usdt"
            ? 350
            : 280);
  }
}
