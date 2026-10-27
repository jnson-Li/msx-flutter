

import 'package:msx/msx_k_line/msx_on_chain/msx_tab_page/assets/msx_user_asset_controller.dart';

import '../../../../msx_common/msx_common_export.dart';
import '../../../../msx_extension/msx_string_extension.dart';
import '../../../../msx_market/msx_module/msx_quota_on_chain/msx_data/msx_on_chain_risk_notice_manager.dart';
import '../../../../msx_market/msx_module/msx_quota_on_chain/msx_on_chain_tracker.dart';
import '../../../../msx_widgets/msx_on_chain_symbol_avatar_widget.dart';
import '../../msx_controller/msx_on_chain_k_line_controller.dart';
import 'msx_model/msx_asset_list_model.dart';
import 'msx_model/msx_asset_position_list_model.dart';

class XCMUserAssetWidget extends StatefulWidget {
  const XCMUserAssetWidget({super.key});

  @override
  State<XCMUserAssetWidget> createState() => XCM_UserAssetWidgetState();
}

class XCM_UserAssetWidgetState extends State<XCMUserAssetWidget>
    with AutomaticKeepAliveClientMixin {
  late XCMUserAssetController assetController;
  MSXOnChainKLineController klineController = Get.find<MSXOnChainKLineController>();

  @override
  void initState() {
    assetController = Get.put(XCMUserAssetController());
    assetController.getUserAsset();
    assetController.getUserAssetPosition();
    super.initState();
  }

  @override
  void dispose() {
    Get.delete<XCMUserAssetController>();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: GetBuilder<XCMUserAssetController>(builder: (controller) {
          List<Widget> list = [];
          if (controller.assetList.isNotEmpty) {
            list.add(_buildHeader(context.l10n().on_chain_kline_asset_label));

            for (var e in assetController.assetList) {
              list.add(_buildAllAsset(e));
            }
          }

          if (controller.assetPositionList.isNotEmpty) {
            list.add(_buildHeader(context.l10n().on_chain_kline_hold_position));

            for (var e in controller.assetPositionList) {
              list.add(_buildPosition(e));
            }
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: list,
          );
        }),
      ),
    );
  }

  Widget _buildHeader(String header) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        header,
        style: context.font15().copyWith(
            color: context.cvColors().textSecond,
            fontWeight: MSXFontWeightXT.w500),
      ),
    );
  }

  /// 切换币种
  void jumpToChainKline(XCMAssetPositionListModel position) {
    if (position.isDeleted == true) {
      MSXOnChainRiskNoticeManager.showDeletedtoastContent(context: context);
      return;
    }
    MSXOnChainTracker.trackButtonClick(
      'OnChainK线页点击持仓',
      screenName: 'k线页面',
      extraData: {
        'symbol': position.symbol ?? '',
        'chain': position.chainName?.toLowerCase() ?? '',
        'address': position.address ?? '',
      },
    );
    klineController.changeSymbol(
      newAddress: position.address ?? '',
      newSymbol: position.symbol ?? '',
      newChain: position.chainName?.toLowerCase() ?? '',
    );
    klineController.scrollController.animateTo(
      0.0,
      duration: const Duration(microseconds: 100),
      curve: Curves.easeOut,
    );
  }

  Widget _buildPosition(XCMAssetPositionListModel position) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => jumpToChainKline(position),
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: context.cvColors().buttonBorder, width: 0.5),
          borderRadius: const BorderRadius.all(
            Radius.circular(8),
          ),
        ),
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: MSXOnChainSymbolAvatarWidget(
                name: position.symbol ?? '',
                chainName: position.chainName ?? '',
                symbolImage: position.imageUrl,
                chainImage: position.chainIconUrl,
                width: 24,
                height: 24,
                chainWidth: 11,
                chainHeight: 11,
              ),
            ),
            const SizedBox(
              width: 12,
            ),
            Expanded(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            position.symbol ?? '',
                            style: context.font14().copyWith(
                                color: context.cvColors().textFirst,
                                fontWeight: MSXFontWeightXT.w500),
                          ),
                          const SizedBox(
                            height: 4,
                          ),
                          Text(
                            position.name ?? '',
                            style: context.font11().copyWith(
                                color: context.cvColors().textThird,
                                fontWeight: MSXFontWeightXT.w500),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            position.getAmount,
                            style: context.font14().copyWith(
                                color: context.cvColors().textFirst,
                                fontWeight: MSXFontWeightXT.w500),
                          ),
                          const SizedBox(
                            height: 4,
                          ),
                          Text(
                            position.getValueInUsd,
                            style: context.font11().copyWith(
                                color: context.cvColors().textThird,
                                fontWeight: MSXFontWeightXT.w500),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(
                    height: 12,
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _buildLabelContent(
                          context.l10n().on_chain_kline_asset_cost_price,
                          position.getCostPrice,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildLabelContent(
                          context.l10n().on_chain_kline_latest_price,
                          position.getCurrentPrice,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildLabelContent(
                          '${context.l10n().on_chain_kline_profit}(USDT)',
                          position.getProfitLoss,
                          crossAxisAlignment: CrossAxisAlignment.end,
                        ),
                      ),
                    ],
                  ),
                  // SizedBox(
                  //   height: 12,
                  // ),
                  // Row(
                  //   children: [
                  //     Expanded(
                  //         child: _buildLabelContent(
                  //             context.l10n().on_chain_kline_available,
                  //             position.getBalance)),
                  //     Expanded(
                  //       child: SizedBox.shrink(),
                  //     ),
                  //     Expanded(
                  //       child: SizedBox.shrink(),
                  //     ),
                  //   ],
                  // ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAllAsset(XCMAssetListModel asset) {
    return Container(
      decoration: BoxDecoration(
        color: context.cvColors().bgCommonQuaternary,
        borderRadius: const BorderRadius.all(
          Radius.circular(10),
        ),
      ),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                height: 24,
                width: 24,
                decoration: BoxDecoration(
                  color: context.cvColors().fillThirdColor,
                  borderRadius: const BorderRadius.all(
                    Radius.circular(100),
                  ),
                ),
                child: ClipOval(
                  child: Image.network(
                    asset.imageUrl ?? '',
                    width: 24,
                    height: 24,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              ),
              const SizedBox(
                width: 12,
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    asset.symbol ?? '',
                    style: context.font14().copyWith(
                        color: context.cvColors().textFirst,
                        fontWeight: MSXFontWeightXT.w500),
                  ),
                  const SizedBox(
                    height: 4,
                  ),
                  Text(
                    asset.name ?? '',
                    style: context.font11().copyWith(
                        color: context.cvColors().textThird,
                        fontWeight: MSXFontWeightXT.w500),
                  ),
                ],
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                asset.totalAmount?.onChainQuantityFormat(showK: false) ?? '--',
                style: context.font14().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: MSXFontWeightXT.w500),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLabelContent(
    String label,
    String content, {
    CrossAxisAlignment crossAxisAlignment = CrossAxisAlignment.start,
  }) {
    return Column(
      crossAxisAlignment: crossAxisAlignment,
      children: [
        Text(
          label,
          style: context.font11().copyWith(
              color: context.cvColors().textSecond,
              fontWeight: MSXFontWeightXT.w400),
        ),
        Text(
          content,
          style: context.font13().copyWith(
              color: context.cvColors().textSecond,
              fontWeight: MSXFontWeightXT.w400),
        ),
      ],
    );
  }

  @override
  bool get wantKeepAlive => true;
}
