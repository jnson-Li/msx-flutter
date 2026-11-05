import 'dart:async';

import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_wallet_small_assets_exchange_dialog.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_small_assets_exchange_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_small_assets_exchange_model.dart';

class MSXWalletSmallAssetsExchangePage extends StatefulWidget {
  const MSXWalletSmallAssetsExchangePage({Key? key}) : super(key: key);

  @override
  State<MSXWalletSmallAssetsExchangePage> createState() =>
      MSXWalletSmallAssetsExchangePageState();
}

class MSXWalletSmallAssetsExchangePageState
    extends State<MSXWalletSmallAssetsExchangePage> {
  late MSXWalletSmallAssetsExchangeController controller;
  final RefreshController _refreshController =
      RefreshController(initialRefresh: false);

  late Timer _timer;

  @override
  void initState() {
    super.initState();
    controller = Get.put(MSXWalletSmallAssetsExchangeController());
    controller.updateAssetList(showLoading: true);
    MSXEventsTrackUtil.track(MSXCommonEvent.pageEnter.name, properties: {
      MSXCommonEvent.pageId.name: 'convert_small_asset_page',
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (controller.canTimer) {
        controller.countdown--;
        if (controller.countdown <= 0) {
          controller.updateAssetList();
          controller.countdown = 10;
        }
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    Get.delete<MSXWalletSmallAssetsExchangeController>();
    _refreshController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().wallet_small_assets_to_ju,
        actions: [
          InkWell(
            onTap: () {
              context.push(MSXWalletMainRouters
                  .walletSmallAssetsExchangeHistoryPagePath);
            },
            child: SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxWalletsOrderHistory,
                  noDark: true),
              width: 24,
              height: 24,
              colorFilter: ColorFilter.mode(
                  context.cvColors().textFirst, BlendMode.srcIn),
            ),
          )
        ],
      ),
      body: GetBuilder(
          init: controller,
          builder: (controller) {
            return Column(
              children: [
                Expanded(
                  child: _body(),
                ),
                _buildBottomSection(),
              ],
            );
          }),
    );
  }

  Widget _body() {
    return Column(
      children: [
        _tipWidget(),
        _buildAssetHeader(),
        Expanded(
          child: _buildAssetList(),
        ),
      ],
    );
  }

  Widget _tipWidget() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
          color: context.cvColors().bgOrange,
          borderRadius: BorderRadius.circular(6)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SvgPicture.asset(context.assetNoDark(
              MsximageAsset.assetSvgMsxWalletsWalletSmallAssetsTip)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.l10n().wallet_small_assets_to_ju_tip,
              style: context.cvColors().textFirst.s12W400,
              softWrap: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAssetHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      height: 36,
      width: double.infinity,
      alignment: Alignment.center,
      child: Row(
        children: [
          Expanded(
            flex: 1,
            child: Text(
              context.l10n().wallet_transfrom_coin,
              style: context.cvColors().textThird.s12W400,
            ),
          ),
          const SizedBox(width: 24),
          SizedBox(
            width: 102,
            child: Text(
              context.l10n().wallet_small_assets_max_use,
              style: context.cvColors().textThird.s12W400,
              textAlign: TextAlign.right,
            ),
          ),
          const SizedBox(width: 24),
          SizedBox(
            width: 102,
            child: Text(
              context.l10n().wallet_small_assets_convertible_ju,
              style: context.cvColors().textThird.s12W400,
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAssetList() {
    return SmartRefresher(
      controller: _refreshController,
      enablePullUp: false,
      enablePullDown: true,
      onRefresh: () {
        controller.updateAssetList().whenComplete(() {
          _refreshController.refreshCompleted();
        });
      },
      child: controller.smallAssetExchangeListModel?.balances?.isNotEmpty ==
              true
          ? ListView.builder(
              shrinkWrap: true,
              physics: const ClampingScrollPhysics(),
              itemCount:
                  controller.smallAssetExchangeListModel!.balances!.length,
              itemBuilder: (context, index) {
                final asset =
                    controller.smallAssetExchangeListModel!.balances![index];
                return _buildAssetItem(asset, index);
              },
            )
          : MSXEmptyDataWidget(
              prompt: context.l10n().no_assets,
              icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult)),
    );
  }

  Widget _buildAssetItem(MSXSmallAssetExchangeItemModel asset, int index) {
    final isSelected = controller.selectedAssets
        .any((element) => element.currencyId == asset.currencyId);
    return InkWell(
      onTap: () {
        setState(() {
          if (!controller.selectedAssets.contains(asset) &&
              controller.selectedAssets.length >= controller.maxLimit) {
            XCMToast.error(context
                .l10n()
                .wallet_small_assets_max_limit_to_ju
                .format([controller.maxLimit.toString()]));
            return;
          }
          controller.toSingleSeleted(asset);
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        height: 48,
        child: Row(
          children: [
            Expanded(
              flex: 1,
              child: Row(
                children: [
                  isSelected
                      ? SvgPicture.asset(
                          width: 20,
                          height: 20,
                          context.asset(MsximageAsset
                              .assetSvgMsxIconsCommonCheckedIconV2),
                        )
                      : SvgPicture.asset(
                          width: 20,
                          height: 20,
                          context.assetNoDark(MsximageAsset
                              .assetSvgMsxIconsCommonCircleUnselected),
                          colorFilter: ColorFilter.mode(
                            context.cvColors().borderStrong,
                            BlendMode.srcATop,
                          ),
                        ),
                  const SizedBox(width: 12),
                  Text(
                    asset.currency,
                    style: context.cvColors().textFirst.s16W500,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 24),
            SizedBox(
              width: 102,
              child: Text(
                _limitToNineDigits(asset.availableAmount
                        .toDecimalString(scale: 8, minDigits: 2) ??
                    ''),
                style: context.cvColors().textFirst.s16W500,
                textAlign: TextAlign.right,
              ),
            ),
            const SizedBox(width: 24),
            SizedBox(
              width: 102,
              child: Text(
                '≈${_limitToNineDigits(asset.convertMSXAmount.toDecimalString(scale: 8, minDigits: 2) ?? '')}',
                style: context.cvColors().textFirst.s16W500,
                textAlign: TextAlign.right,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomSection() {
    return SafeArea(
      child: Column(
        children: [
          MSXCommonDividerLine(color: context.cvColors().borderSubtle),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n().wallet_small_assets_expect_get,
                        style: context.cvColors().textSecond.s12W400,
                      ),
                      Text(
                        '${controller.selectedAssetsAmount()} ',
                        style: context.cvColors().textFirst.s16W500,
                      ),
                      Text(
                        context
                            .l10n()
                            .wallet_small_assets_time_refresh
                            .format(['10']),
                        style: context.cvColors().textThird.s10W400,
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 124,
                  child: MSXCommonButton(
                    context.l10n().exchange,
                    enable: controller.selectedAssets.isNotEmpty,
                    onTap: () {
                      if (controller.selectedAssets.length >
                          controller.maxLimit) {
                        XCMToast.error(context
                            .l10n()
                            .wallet_small_assets_max_limit_to_ju
                            .format([controller.maxLimit.toString()]));
                        return;
                      }
                      MSXEventsTrackUtil.track(MSXCommonEvent.clkEvent.name,
                          properties: {
                            MSXCommonEvent.pageId.name:
                                'convert_small_asset_page',
                            MSXCommonEvent.objId.name:
                                'submit_convert_small_asset',
                          });
                      showSmallAssetsExchangeDialog(context, controller);
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 限制数字显示为最多9位（包括小数点前后的所有数字）
  /// 例如：1.123412345 -> 1.12341234
  ///      10.12345678 -> 10.1234567
  ///      123.4567891 -> 123.456789
  String _limitToNineDigits(String value) {
    if (value.isEmpty) return value;

    // 分离整数部分和小数部分
    final parts = value.split('.');
    if (parts.isEmpty) return value;

    final integerPart = parts[0];
    final decimalPart = parts.length > 1 ? parts[1] : '';

    // 计算整数部分的数字位数
    final integerDigits = integerPart.length;

    // 如果整数部分已经有9位或更多，直接返回整数部分
    if (integerDigits >= 9) {
      return integerPart;
    }

    // 计算小数部分可以保留的位数
    final remainingDigits = 9 - integerDigits;

    // 如果没有小数部分或小数部分不超过剩余位数，返回原值
    if (decimalPart.isEmpty || decimalPart.length <= remainingDigits) {
      return value;
    }

    // 截取小数部分到剩余位数
    final truncatedDecimal = decimalPart.substring(0, remainingDigits);
    return '$integerPart.$truncatedDecimal';
  }
}
