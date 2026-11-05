import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_common/msx_cexpay_commons.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_feature_item.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_subview/msx_balance/msx_pay_home_balance_view.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_transfer_entry.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_utils.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_placeholder_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_provider.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';
import 'package:msx/msx_pay/msx_card/msx_common/msx_commons_params.dart';
import 'package:msx/msx_pay/msx_card/msx_cexcard_routers.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_pay_home_controller.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_balance_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_main/msx_controller/msx_cexpay_main_assets_detail_controller.dart';

class MSXPayAssetsDetailPage extends ConsumerStatefulWidget {
  const MSXPayAssetsDetailPage({super.key});

  @override
  ConsumerState<MSXPayAssetsDetailPage> createState() =>
      MSXJuPayAssetsDetailPageState();
}

class MSXJuPayAssetsDetailPageState extends ConsumerState<MSXPayAssetsDetailPage> {
  final _ScrollController = ScrollController(keepScrollOffset: false);
  late final MSXpayMainAssetsDetailController _mController;
  late final MSXPayHomeController controller;

  @override
  void initState() {
    if (!Get.isRegistered<MSXpayMainAssetsDetailController>()) {
      _mController = Get.put(MSXpayMainAssetsDetailController());
    } else {
      _mController = Get.find<MSXpayMainAssetsDetailController>();
    }
    if (Get.isRegistered<MSXPayHomeController>()) {
      controller = Get.find<MSXPayHomeController>();
    } else {
      controller = Get.put(MSXPayHomeController(), permanent: true);
    }
    super.initState();
  }

  @override
  void dispose() {
    Get.delete<MSXpayMainAssetsDetailController>();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final next = ref.watch(coinCovertDataProvider);
    if (next != _mController.balanceModel.value.coinCovert.value) {
      if (_mController.balanceModel.value.coinCovert.value.isNotEmpty) {
        _mController.balanceModel.value.coinCovert.value = next;
        _mController.getCoinConvertRateList();
      } else {
        _mController.balanceModel.value.coinCovert.value = next;
      }
    }
    final fiatNext = ref.watch(fiatConvertProvider);
    if (fiatNext != _mController.balanceModel.value.fiatConvert.value) {
      if (_mController.balanceModel.value.fiatConvert.value.isNotEmpty) {
        _mController.balanceModel.value.fiatConvert.value = fiatNext;
        _mController.getCoinConvertRateList();
      } else {
        _mController.balanceModel.value.fiatConvert.value = fiatNext;
      }
    }
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().msx_pay_assets_detail,
      ),
      body: LifecycleWrapper(
        onLifecycleEvent: _onLifecycleEvent,
        child: Obx(
          () {
            return GestureDetector(
              onTap: () {
                FocusManager.instance.primaryFocus?.unfocus();
              },
              child: MSXKeepAliveWrapper(
                child: (_mController.isWaitingLoad.value)
                    ? const MSXWalletShimmerWidget(
                        rowNum: 3,
                        type: 1,
                      )
                    : Stack(
                        children: [
                          SmartRefresher(
                              controller: _mController.refreshController,
                              enablePullUp: false,
                              enablePullDown: true,
                              onRefresh: () {
                                _mController.onRefresh();
                              },
                              child: CustomScrollView(
                                controller: _ScrollController,
                                slivers: <Widget>[
                                  SliverToBoxAdapter(child: _fundWidget()),
                                  SliverToBoxAdapter(
                                    child: (_mController.mFunds.value == null ||
                                            _mController.mFunds.value?.assets ==
                                                null ||
                                            ((_mController.mFunds.value?.assets
                                                        ?.length ??
                                                    0) <=
                                                0))
                                        ? MSXEmptyDataWidget(
                                            icon: context.asset(MsximageAsset.assetSvgMsxIconsNoAssetsIcon),
                                          )
                                        : Container(),
                                  ),
                                  SliverList(
                                      delegate: SliverChildBuilderDelegate(
                                          _cryptoItem,
                                          childCount: (_mController.mFunds.value
                                                  ?.assets?.length ??
                                              0)))
                                ],
                              )),
                        ],
                      ),
              ),
            );
          },
        ),
      ),
    );
  }

  ///jucard 记录子项
  Widget _cryptoItem(BuildContext context, int index) {
    MSXAssets? assets = _mController.mFunds.value?.assets?[index];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1.0),
          child: SizedBox(
            width: MSXUIConstants.px_28,
            height: MSXUIConstants.px_28,
            child: MSXJCNetWorkImage(
              assets?.coinLogo ?? '',
              isCircle: true,
              fit: BoxFit.fill,
              placeholderWidget: SvgPicture.asset(MsximageAsset.assetSvgMsxIconsCoinDefault),
            ),
          ),
        ),
        const SizedBox(
          width: MSXUIConstants.px_12,
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              assets?.currency?.toUpperCase() ?? '',
              style:
                  context.cvColors().textFirst.s16W500.copyWith(height: 1.5),
            ),
            Visibility(
                visible: assets?.coinfullName?.isNotNullOrEmpty ?? false,
                child: Padding(
                  padding: const EdgeInsets.only(top: MSXUIConstants.px_1),
                  child: Text(
                    assets?.coinfullName ?? '',
                    style: context
                        .cvColors()
                        .textThird
                        .s12W400
                        .copyWith(height: 1.3),
                  ),
                )),
          ],
        ),
        Expanded(
          child: Container(),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              _mController.balanceModel.value.isShowAsset.value == true
                  ? assets?.totalAmount ?? '0.00'
                  : getHideAssetText(),
              style: context.cvColors().textFirst.s16W500,
            ),
            Visibility(
                visible: assets?.coinConvertAmount?.isNotNullOrEmpty ?? false,
                child: Padding(
                  padding: const EdgeInsets.only(top: MSXUIConstants.px_1),
                  child: Text(
                    '${getFiatSymbol(_mController.balanceModel.value.fiatConvert.value)}${assets?.coinConvertAmount ?? ''}',
                    style: context
                        .cvColors()
                        .textThird
                        .s12W400
                        .copyWith(height: 1.3),
                  ),
                )),
          ],
        )
      ],
    ).intoPadding(
        padding: const EdgeInsets.symmetric(
            vertical: MSXUIConstants.px_12,
            horizontal: MSXUIConstants.commonPageMarginPro));
  }

  void clickButton() {
    ///卡片申请成功跳转卡片主页起他跳转到落地页
    if (_mController.applyState == MSX_CARD_CARD_APPLY_SUCCESS) {
      MSXCardRouters.startMSXCardMainPage(context);
    } else {
      MSXCardRouters.startMSXCardLanding(context);
    }
  }

  ///资产数据
  Widget _fundWidget() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MSXPayHomeBalanceView(
          bgColor: context.cvColors().bgFirst,
          balanceModel: _mController.balanceModel.value,
          type: MSX_PAY_ASSETS_DETAIL,
          topSize: MSXUIConstants.px_12,
          bottomSize: MSXUIConstants.px_12,
          changeAssetStatus: () {
            _mController.changeAssetStatus(
                !_mController.balanceModel.value.isShowAsset.value);
          },
        ),
        _buildFunctionsWidget(),
        const SizedBox(
          height: MSXUIConstants.px_8,
        ),
        MSXCommonDividerLine(
          color: context.cvColors().borderSubtle,
        ),
        Padding(
          padding: const EdgeInsets.only(
              left: MSXUIConstants.commonPageMarginPro,
              top: MSXUIConstants.px_21,
              bottom: MSXUIConstants.px_11),
          child: Text(
            context.l10n().on_chain_kline_asset_label,
            style: context.cvColors().textFirst.s16W700,
          ),
        ),
      ],
    );
  }

  Widget _buildFunctionsWidget() {
    return SizedBox(
      height: MSXUIConstants.px_104,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 充值
          Expanded(
              child: InkWell(
                  onTap: () {
                    final entry = MSXWalletTransferEntry.msxPayDetail;
                    pushToTransfer(
                      from: entry.from,
                      to: entry.to,
                      currency: entry.currency,
                    );
                  },
                  child: _walletFunction(context.l10n().wallet_recharge_f,
                      MsximageAsset.assetSvgMsxJucardJcRecharge))),
          const SizedBox(
            width: MSXUIConstants.px_8,
          ),
          Expanded(
            child:InkWell(
              onTap: () async {
                context.pop(MSXPayFeatureId.transfer);
              },
              child: _walletFunction(context.l10n().msx_pay_transfer,
                  MsximageAsset.assetSvgMsxJupayTransfer),
            ),
          ),
          const SizedBox(
            width: MSXUIConstants.px_8,
          ),
          Expanded(
            child: InkWell(
              onTap: () async {
                context.push(MSXPayRouterManifest.msxPayQrPage);
              },
              child: _walletFunction(
                  context.l10n().receive, MsximageAsset.assetSvgMsxJupayPaymentQr),
            ),
          ),
        ],
      ).intoPadding(
          padding: const EdgeInsets.only(
              top: MSXUIConstants.px_4, bottom: MSXUIConstants.px_12,left: MSXUIConstants.px_8,right: MSXUIConstants.px_8)),
    );
  }

  Widget _walletFunction(String title, String icon) {
    return Container(
      height: MSXUIConstants.px_76,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          const SizedBox(
            height: MSXUIConstants.px_6,
          ),
          SvgPicture.asset(
            context.asset(icon),
            width: MSXUIConstants.px_28,
            height: MSXUIConstants.px_28,
          ),
          const SizedBox(
            height: MSXUIConstants.px_14,
          ),
          AutoSizeText(
            maxLines: 2,
            minFontSize: 8,
            textAlign: TextAlign.center,
            title,
            style: context.cvColors().textFirst.s12W500,
          )
        ],
      ),
    );
  }

  void _onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.visible:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.active:
        _mController.onRefresh();
        break;
      case LifecycleEvent.inactive:
        FocusManager.instance.primaryFocus?.unfocus();
        break;
      default:
    }
  }
}
