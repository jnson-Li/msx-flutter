import 'dart:async';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_pledge_mine_repository.dart';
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
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_spot_funds_history/msx_enum/msx_spot_funds_history_enum.dart';
import 'package:msx/msx_wallets/msx_index.dart';
import 'package:msx/msx_wallets/msx_widget/msx_wallets_select_withdraw_type.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_iterable_ext.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';

import 'package:msx/generated/jc_assets.dart';
import 'package:skeletonizer/skeletonizer.dart';

import 'package:msx/main.dart';

import '../../../msx_apis/msx_config/msx_spot_user_balance_repository.dart';

class MSXWalletSpotBill extends ConsumerStatefulWidget {
  final String currency;

  const MSXWalletSpotBill({super.key, required this.currency});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSXWalletSpotBillState();
  }
}

class MSXWalletSpotBillState extends ConsumerState<MSXWalletSpotBill> {
  MSXWalletSpotBillController _mController =
      Get.put(MSXWalletSpotBillController());

  @override
  void initState() {
    _mController.setCurrencyStr(widget.currency);
    _mController.init();
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
    Get.delete<MSXWalletSpotBillController>();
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
        _mController.getProductAppMaxApyList();
        _mController.getSafetyWalletInfoAndCurrency(
            infoForceRefresh: true, currencyForceRefresh: false);
        break;
      default:
    }
  }

  @override
  Widget build(BuildContext context) {
    _mController.isSubAccount.value = MSXUserInfoManager().isSubAccount();
    final fiatConvert = ref.watch(fiatConvertProvider);
    String logo = _mController.currency.value?.logo ?? '';
    return Scaffold(
      appBar: MSXJCAppBar(
        titleWidget: Row(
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
                placeholderWidget:
                SvgPicture.asset(MsximageAsset.assetSvgMsxIconsCoinDefault),
              ),
            ),
            const SizedBox(width: MSXUIConstants.px_12),
            Text(_mController.currency.value?.displayName?.toUpperCase() ?? '',
                style:
                    context.h2().copyWith(fontWeight: MSXFontWeightXT.medium2)),
          ],
        ),
      ),
      body: SafeArea(
        bottom: true,
        child: PageViewLifecycleWrapper(
            onLifecycleEvent: _lifecycleEvent,
            child: Obx(
              () => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                            _buildSafetyWalletAreaWidget(),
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
                              padding: EdgeInsets.only(
                                  top: MSXUIConstants.px_4,
                                  bottom: MSXUIConstants.px_4,
                                  left: MSXUIConstants.commonPageMarginPro,
                                  right: MSXUIConstants.commonPageMarginPro),
                              labelPadding: EdgeInsets.zero,
                              tabAlignment: TabAlignment.start,
                              labelStyle: context.cvColors().textFirst.s12W500,
                              unselectedLabelStyle:
                                  context.cvColors().textThird.s12W500,
                              indicator: MSXJCCustomIndicator(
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
                            child: MSXCommonButton(
                          context.l10n().wallet_withdrawal_f,
                          btnStyle: MSXCommonButtonStyle.gray,
                          onTap: () {
                            _widthdraw();
                          },
                        )),
                        SizedBox(
                          width: MSXUIConstants.px_12,
                        ),
                        Expanded(
                            child: MSXCommonButton(
                          context.l10n().wallet_recharge_f,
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
            padding: EdgeInsets.only(
                left: MSXUIConstants.commonPageMarginPro,
                bottom: MSXUIConstants.px_10),
            child: TabBar(
                isScrollable: true,
                labelPadding:
                    EdgeInsets.only(right: MSXUIConstants.commonPageMarginPro),
                indicatorWeight: 0,
                indicator: MSXJCCustomIndicator(indHeight: 0, indWidth: 0),
                controller: _mController.tabTickerController,
                tabs: _mController.tickers
                    .map((ticker) => getTickerWidget(ticker))
                    .toList()),
          );
  }

  bool get _isEmptyHomeMarket {
    final maxApy = _mController.appMaxApyModel.value?.maxApy ?? "0.00";
    if (maxApy.decimal <= 0.decimal && _mController.tickers.isEmpty) {
      return true;
    }
    return false;
  }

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
    MSXSpotMarketConfig? config = MSXSpotMarketConfigRepository()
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
        pushToSpotTrade(symbol: ticker.symbol ?? '');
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
            SizedBox(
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
                    ? Container(
                        height: 15,
                        width: 50,
                        color: context.cvColors().inputBackground,
                      ).intoShimmer(context)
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
                        ? BoxDecoration()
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
                    ? Container(
                        height: 15,
                        width: 50,
                        color: context.cvColors().inputBackground,
                      ).intoShimmer(context)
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

    String copyTrade = asset?.copyTrade ?? '0'; //跟单
    String copyTradeTitle = context.l10n().futures_follow_order;

    String frozen = asset?.freeze ?? '0'; //其他冻结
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
                InkWell(
                    onTap: () {
                      if (Decimal.fromJson(copyTrade).toDouble() > 0) {
                        context.pop();
                        Future.delayed(const Duration(milliseconds: 100), () {
                          context.pop();
                          eventBus.fire(
                              MSXTradeTabSelectEvent(
                                  null, null, MSXKlineMarketType.spot,
                                  tabIndex: 1),
                              sticky: true);
                        });
                      }
                    },
                    child: noAvaliableWidgetItem(copyTradeTitle, copyTrade)),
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
            Container(
              height: 20,
              width: 100,
              color: context.cvColors().inputBackground,
            ).intoShimmer(context),
            const SizedBox(
              height: 4,
            ),
            Container(
              height: 20,
              width: 200,
              color: context.cvColors().inputBackground,
            ).intoShimmer(context),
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

  Widget _buildSafetyWalletAreaWidget() {
    return Obx(() {
      if (_mController.safetyWalletInfo.value?.enable != true) {
        return const SizedBox();
      }
      var isSpotSafetyWalletAsset = _mController.isSpotSafetyWalletAsset.value;
      if (!isSpotSafetyWalletAsset) {
        return const SizedBox();
      }
      var bindStatus = _mController.safetyWalletInfo.value?.bindStatus;
      var openStatus = _mController.safetyWalletInfo.value?.openStatus;

      String title = context.l10n().safewallet_spot_title;
      String content = '';
      String img = '';
      bool isShowAsset = false;

      bool isLoading = _mController.isLoadingSafetyWalletAssets.value;
      var safetyWalletAssets = _mController.safetyWalletAssets.value;
      String vaultAmount = safetyWalletAssets;

      if (bindStatus == 0 || bindStatus == 2) {
        //未绑定 或者 已解绑
        img = context.asset(MsximageAsset.assetSvgMsxWalletsIconUnbind,
            noDark: false);
        content = context.l10n().safewallet_not_guard_desc;
      } else if (bindStatus == 1 && openStatus == 0) {
        //已绑定未开启
        img = context.asset(MsximageAsset.assetSvgMsxWalletsIconNotOpen,
            noDark: false);
        content = context.l10n().safewallet_not_guard_desc;
      } else if (bindStatus == 1 && openStatus == 1) {
        //已绑定已开启
        img = context.asset(MsximageAsset.assetSvgMsxWalletsIconGuarding,
            noDark: false);
        content = context.l10n().safewallet_guarding_desc;
        isShowAsset = true;
      } else if (bindStatus == 1 && openStatus == 2) {
        //已绑定已停用
        img = context.asset(MsximageAsset.assetSvgMsxWalletsIconDisable,
            noDark: false);
        content = context.l10n().safewallet_not_guard_desc;
      }

      return Container(
        margin: const EdgeInsets.only(
          left: 16,
          right: 16,
          top: 20,
        ),
        decoration: BoxDecoration(
          border: Border.all(
            color: context.cvColors().borderSubtle,
            width: 1,
          ),
          borderRadius: BorderRadius.circular(MSXUIConstants.px_8),
        ),
        child: Column(
          children: [
            InkWell(
              onTap: () {
                if (bindStatus == 0 || bindStatus == 2) {
                  context.push(
                      MSXWalletMainRouters.walletSpotSafetyWalletUnbindPagePath);
                } else {
                  context.push(MSXWalletMainRouters
                      .walletSpotSafetyWalletHomeAssetPagePath);
                }
              },
              child: Padding(
                padding: const EdgeInsets.only(
                  left: MSXUIConstants.px_16,
                  right: MSXUIConstants.px_12,
                  top: MSXUIConstants.px_12,
                  bottom: MSXUIConstants.px_12,
                ),
                child: Row(
                  children: [
                    SvgPicture.asset(
                      context.asset(img),
                      width: MSXUIConstants.px_32,
                      height: MSXUIConstants.px_32,
                    ),
                    const SizedBox(width: MSXUIConstants.px_16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: context.cvColors().textFirst.s14W500,
                          ),
                          const SizedBox(height: MSXUIConstants.px_4),
                          Text(
                            content,
                            style: context.cvColors().textThird.s12W400,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: MSXUIConstants.px_12),
                    SvgPicture.asset(
                      context.asset(
                          MsximageAsset.assetSvgMsxIconsCommonArrowRight),
                      width: MSXUIConstants.px_14,
                      height: MSXUIConstants.px_14,
                      colorFilter: ColorFilter.mode(
                        context.cvColors().textThird,
                        BlendMode.srcIn,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
              ),
              child: MSXCommonDividerLine(
                color: context.cvColors().borderSubtle,
              ),
            ),
            Visibility(
              visible: isShowAsset,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: MSXUIConstants.commonPageMarginPro,
                  vertical: MSXUIConstants.px_12,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      context.l10n().safewallet_assets, // 保险库资产
                      style: context.cvColors().textThird.s14W400,
                    ),
                    isLoading
                        ? Skeleton.leaf(
                            child: Container(
                              height: 20,
                              width: 60,
                              decoration: BoxDecoration(
                                color: context.cvColors().layerCard,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          )
                        : Text(
                            _mController.isShowAsset.value
                                ? vaultAmount
                                : getHideAssetText(),
                            style: context.cvColors().textFirst.s14W500,
                          ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    });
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
