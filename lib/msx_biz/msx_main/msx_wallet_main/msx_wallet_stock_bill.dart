import 'dart:async';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_stock_bill_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_stock_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_utils.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_bill_shimmer.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_spot_funds_history/msx_enum/msx_spot_funds_history_enum.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';
import 'package:msx/msx_stocks/msx_api/msx_stock_trade_repository.dart';
import 'package:msx/msx_stocks/msx_widget/msx_TradingOrdersBottom/msx_stock_current_order_item.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_iterable_ext.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/generated/jc_assets.dart';

class MSXWalletStockBill extends ConsumerStatefulWidget {
  final MSXStockHoldingItemViewData? stock;

  const MSXWalletStockBill({super.key, required this.stock});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_MSXWalletStockBill();
  }
}

class MSX_MSXWalletStockBill extends ConsumerState<MSXWalletStockBill> {
 MSXWalletStockBillController _mController =
      Get.put(MSXWalletStockBillController());
  final _stockTradeRepository = MSXbitStockTradeRepository();

  @override
  void initState() {
    _mController.init(widget.stock?.symbolRow ?? "");
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
    Get.delete<MSXWalletStockBillController>();
  }

  void _lifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.visible:
        if (!MSXUserInfoManager().isLogin() && event == LifecycleEvent.invisible) {
          // 如果token失效，回到首页
          context.go("/");
          eventBus.fire(MSXHomeTabSelectEvent(), sticky: true);
          return;
        }
        _mController.onRefresh();
        break;
      default:
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        titleWidth: kJCScreenUtil.screenWidth - 100,
        titleWidget: Column(
          // mainAxisAlignment: MainAxisAlignment.center,
          // crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                    child: Text(widget.stock?.name ?? '',
                        overflow: TextOverflow.ellipsis,
                        style: context
                            .h1()
                            .copyWith(fontWeight: MSXFontWeightXT.medium2))),
                if (widget.stock?.pledgable == true)
                  const SizedBox(width: MSXUIConstants.px_4),
                if (widget.stock?.pledgable == true)
                  Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: MSXUIConstants.px_4,
                          vertical: MSXUIConstants.px_2),
                      decoration: BoxDecoration(
                          color: context
                              .cvColors()
                              .textSuccess
                              .withValues(alpha: 0.08),
                          borderRadius:
                              BorderRadius.circular(MSXUIConstants.px_4)),
                      child: Text(context.l10n().can_stack,
                          style: context.cvColors().textSuccess.s10W500)),
              ],
            ),
            Text(widget.stock?.symbol ?? '',
                style: context.cvColors().textThird.s10W400),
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
                        _mController.onRefresh();
                      },
                      enablePullDown: true,
                      enablePullUp: false,
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: ListView(
                        // crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          getAssetHeader(),
                          const SizedBox(
                            height: MSXUIConstants.px_24,
                          ),
                          getSubHeader(),
                          const SizedBox(
                            height: MSXUIConstants.px_24,
                          ),
                          const MSXCommonDividerLine(),
                          const SizedBox(
                            height: MSXUIConstants.px_12,
                          ),
                          Container(
                            alignment: Alignment.centerLeft,
                            height: MSXUIConstants.px_44,
                            padding: const EdgeInsets.symmetric(
                                horizontal: MSXUIConstants.commonPageMarginPro),
                            child: Text(context.l10n().current_ordering,
                                style: context.cvColors().textFirst.s16W500),
                          ),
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
                        if (widget.stock?.pledgable == true)
                          Expanded(
                            child: InkWell(
                              onTap: () {
                                XCMToast.message(context.l10n().coming_soon);
                              },
                              child: Container(
                                  height: MSXUIConstants.px_40,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(1000),
                                    border: Border.all(
                                        width: MSXUIConstants.px_1,
                                        color: context.cvColors().borderStrong),
                                  ),
                                  child: Center(
                                    child: Text(
                                      context.l10n().finance_stake,
                                      style: context
                                          .cvColors()
                                          .textFirst
                                          .s16W500,
                                    ),
                                  )),
                            ),
                          ),
                        if (widget.stock?.pledgable == true)
                          const SizedBox(
                            width: MSXUIConstants.px_12,
                          ),
                        Expanded(
                          child: InkWell(
                            onTap: () {
                              // 跳转交易
                              pushToStockTrade(symbol: widget.stock?.symbolRow);
                            },
                            child: Container(
                              height: MSXUIConstants.px_40,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(1000),
                                color: context.cvColors().bgInversePrimary,
                              ),
                              child: Center(
                                child: Text(
                                  context.l10n().home_trade,
                                  style: context
                                      .cvColors()
                                      .textInverseMain
                                      .s16W500,
                                ),
                              ),
                            ),
                          ),
                        ),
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
    if (_mController.isLoadBalance.value) {
      List<Widget> list = [];
      for (var i = 0; i < 10; i++) {
        list.add(const MSXWalletSpotBillShimmer());
      }
      return Column(
        children: list,
      );
    } else if (_mController.orderList.isEmptyOrNull) {
      return MSXEmptyDataWidget(
          icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult));
    } else {
      return Column(
        children: _mController.orderList
            .map((e) => MSXStockCurrentOrderItem(
                  spotOrderInfo: e,
                  showArrow: false,
                  orderType: MSXSpotDoOrderModel.market,
                  cancelTap: (value) {
                    // 撤单
                    MSXLoading.show();
                    _stockTradeRepository
                        .cancelOrder(
                            Pair(e.type ?? MSXSpotDoOrderModel.limit, value))
                        .then((value) {
                      XCMToast.success(context.l10n().spot_order_canceled); //订单已撤销
                      MSXLoading.dismiss();
                      _mController.getOpenOrder();
                    }).onError((error, stackTrace) {
                      MSXLoading.dismiss();
                    });
                  },
                ))
            .toList(),
      );
    }
  }

  ///可用/已质押/已冻结资产区域
  Widget getSubHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: MSXUIConstants.commonPageMarginPro),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          SizedBox(
            width: (MediaQuery.of(context).size.width - 40) / 3.0,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _mController.isLoadBalance.value == true
                    ? Container(
                        height: 15,
                        width: 50,
                        color: context.cvColors().inputBackground,
                      ).intoShimmer(context)
                    : Text(context.l10n().flutter_wallet_margin_available,
                        style: context.cvColors().textThird.s12W400),
                const SizedBox(
                  height: MSXUIConstants.px_4,
                ),
                Text(
                  _mController.isShowAsset.value
                      ? widget.stock?.available ?? '0'
                      : getHideAssetText(),
                  style: context.cvColors().textFirst.s14W500,
                )
              ],
            ),
          ),
          SizedBox(
            width: (MediaQuery.of(context).size.width - 40) / 3.0,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n().pledged,
                  style: context.cvColors().textThird.s12W400,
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
                            ? widget.stock?.pledged ?? '0'
                            : getHideAssetText(),
                        style: context.cvColors().textFirst.s14W500,
                      )
              ],
            ),
          ),
          SizedBox(
            width: (MediaQuery.of(context).size.width - 40) / 3.0,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n().frozen,
                  style: context.cvColors().textThird.s12W400,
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
                            ? widget.stock?.frozen ?? '0'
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

  ///头部区域
  Widget getAssetHeader() {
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
              context.l10n().futures_size,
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
                  context.l10n().futures_size,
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
                          index: MSXSpotFundsHistoryTag.MSXTransfer);
                    },
                    child: SvgPicture.asset(
                      context.asset(
                          MsximageAsset.assetSvgMsxWalletsOrderHistory,
                          noDark: true),
                      width: MSXUIConstants.px_20,
                      height: MSXUIConstants.px_20,
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst, BlendMode.srcIn),
                    ))
              ],
            ),
            const SizedBox(
              height: MSXUIConstants.px_6,
            ),
            AutoSizeText(
              minFontSize: 8,
              maxLines: 1,
              _mController.isShowAsset.value
                  ? widget.stock?.position ?? "0"
                  : getHideAssetText(),
              style: context.cvColors().textFirst.s32W600,
            ),
            Padding(
              padding: const EdgeInsets.only(top: MSXUIConstants.px_4),
              child: Text(
                  _mController.isShowAsset.value
                      ? "≈ ${widget.stock?.value} ${widget.stock?.currency ?? ''}"
                      : '≈ ${getHideAssetText()} ${widget.stock?.currency ?? ''}',
                  style: context.cvColors().textThird.s12W400),
            ),
          ],
        ),
      );
    }
  }
}
