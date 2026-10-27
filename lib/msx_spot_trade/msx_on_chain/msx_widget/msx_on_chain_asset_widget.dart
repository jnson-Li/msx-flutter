import 'package:cached_network_image/cached_network_image.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_extension/msx_string_extension.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_data/msx_on_chain_risk_notice_manager.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_token_detail_model.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_model/msx_on_chain_asset_model.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_iterable_ext.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';

typedef AssetSymbolChangeCallback = void Function({
  String? symbol,
  String? chain,
  String? address,
});

/// 链上交易页面中的资产页面
class MSXOnChainAssetWidget extends StatefulWidget {
  const MSXOnChainAssetWidget({
    super.key,
    required this.onChainAssetList,
    required this.spotAssetList,
    required this.onChainDetailModel,
    required this.symbolCallback,
  });

  /// 链上持仓资产列表
  final List<MSXOnChainAssetModel>? onChainAssetList;

  /// SOL资产列表
  final List<MSXSpotAssetModel>? spotAssetList;

  /// 币对详情
  final MSXOnChainTokenDetailModel? onChainDetailModel;

  /// 切换市场的点击回调
  final AssetSymbolChangeCallback symbolCallback;

  @override
  State<StatefulWidget> createState() {
    return MSXOnChainAssetWidgetState();
  }
}

class MSXOnChainAssetWidgetState extends State<MSXOnChainAssetWidget> {
  //处理列表数据：排序，筛选等
  List<MSXOnChainAssetModel> dealListData() {
    if (!MSXUserInfoManager().isLogin()) {
      return [];
    }
    var balanceList = <MSXOnChainAssetModel>[];
    final spotList = widget.spotAssetList?.map((e) {
      return MSXOnChainAssetModel.fromJson(e.toJson());
    }).toList() ?? [];
    balanceList.addAll(spotList);

    if (widget.onChainAssetList?.isNotEmpty ?? false) {
      balanceList.addAll(widget.onChainAssetList!);
    }
    return balanceList;
  }

  @override
  Widget build(BuildContext context) {
    int assetCount = widget.spotAssetList?.length ?? 0;
    int positionCount = widget.spotAssetList?.length ?? 0;
    int total = assetCount + positionCount;
    if (!MSXUserInfoManager().isLogin() || total == 0) {
      return SliverList(
        delegate: SliverChildBuilderDelegate(
          (_, __) {
            return MSXEmptyDataWidget(
              prompt: context.l10n().no_data,
              top: 40,
              bottom: 40,
              drawablePadding: 10,
            );
          },
          childCount: 1,
        ),
      );
    }
    return SliverList(
      delegate: SliverChildListDelegate([
        ..._createAssetWidget(),
        ..._createPositionWidget(),
      ]),
    );
  }

  /// 资产Section
  List<Widget> _createAssetWidget() {
    final spotList = widget.spotAssetList?.map((e) {
      return MSXOnChainAssetModel.fromJson(e.toJson());
    }).toList() ?? [];
    if (spotList.isEmptyOrNull) {
      return [];
    }
    return [
      Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(top: 16, left: 16, right: 16, bottom: 8),
        child: Text(
          context.l10n().home_finance,
          style: context.cvColors().textThird.s14W500,
        ),
      ),
      ...spotList.map((e) {
        return _createAssetItem(e);
      }).toList(),
    ];
  }

  /// 资产Item
  Widget _createAssetItem(MSXOnChainAssetModel? bean) {
    return InkWell(
      onTap: () {
        // String currencyName = bean?.symbol ?? '';
        // context.push(MSXWalletMainRouters.spotBillPage(currency: currencyName));
      },
      child: Container(
        margin: const EdgeInsets.only(
          left: 16,
          right: 16,
          bottom: 8,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: context.cvColors().bgCommonQuaternary,
          borderRadius: const BorderRadius.all(
            Radius.circular(8),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 24,
              width: 24,
              decoration: BoxDecoration(
                color: context.cvColors().bgDisable,
                borderRadius: const BorderRadius.all(
                  Radius.circular(100),
                ),
              ),
              child: ClipOval(
                child: CachedNetworkImage(
                  imageUrl: bean?.imageUrl ?? '',
                  width: 24,
                  height: 24,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Center(
                    child: Text(
                      (bean?.symbol ?? '').isNotEmpty ? bean!.symbol![0] : '',
                      style: context.font12().copyWith(
                          fontWeight: MSXFontWeightXT.regular,
                          color: context.cvColors().textThird),
                    ),
                  ),
                  errorWidget: (context, url, error) => Center(
                    child: Text(
                      (bean?.symbol ?? '').isNotEmpty ? bean!.symbol![0] : '',
                      style: context.font12().copyWith(
                          fontWeight: MSXFontWeightXT.regular,
                          color: context.cvColors().textThird),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(
              width: 6,
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  bean?.symbol ?? '',
                  style: context.cvColors().textFirst.s14W500,
                ),
                const SizedBox(
                  height: 4,
                ),
                Text(
                  bean?.name ?? '',
                  style: context.cvColors().textThird.s10W500,
                ),
              ],
            ),
            const Spacer(),
            Column(
              children: [
                Text(
                  bean?.balance?.onChainQuantityFormat(showK: false) ?? '--',
                  style: context.cvColors().textFirst.s14W500,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 持仓Section
  List<Widget> _createPositionWidget() {
    if (widget.onChainAssetList.isEmptyOrNull) {
      return const [];
    }
    return [
      Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(top: 8, left: 16, right: 16, bottom: 8),
        child: Text(
          context.l10n().futures_position_name,
          style: context.cvColors().textThird.s14W500,
        ),
      ),
      ...widget.onChainAssetList!.map((e) {
        return _createPositionItem(e);
      }).toList(),
    ];
  }

  /// 持仓Item
  Widget _createPositionItem(MSXOnChainAssetModel? bean) {
    return InkWell(
      onTap: () {
        if (bean == null) {
          return;
        }
        if (bean.isDeleted == true) {
          MSXOnChainRiskNoticeManager.showDeletedtoastContent(context: context);
          return;
        }
        widget.symbolCallback(
          symbol: bean.symbol ?? '',
          chain: bean.chainName?.toLowerCase() ?? '',
          address: bean.address ?? '',
        );
      },
      child: Container(
        margin: const EdgeInsets.only(
          left: 16,
          right: 16,
          bottom: 8,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: context.cvColors().bgCommonQuaternary,
          borderRadius: const BorderRadius.all(
            Radius.circular(8),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 24,
              width: 24,
              decoration: BoxDecoration(
                color: context.cvColors().bgDisable,
                borderRadius: const BorderRadius.all(
                  Radius.circular(100),
                ),
              ),
              child: ClipOval(
                child: CachedNetworkImage(
                  imageUrl: bean?.imageUrl ?? '',
                  width: 24,
                  height: 24,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Center(
                    child: Text(
                      (bean?.symbol ?? '').isNotEmpty ? bean!.symbol![0] : '',
                      style: context.font12().copyWith(
                          fontWeight: MSXFontWeightXT.regular,
                          color: context.cvColors().textThird),
                    ),
                  ),
                  errorWidget: (context, url, error) => Center(
                    child: Text(
                      (bean?.symbol ?? '').isNotEmpty ? bean!.symbol![0] : '',
                      style: context.font12().copyWith(
                          fontWeight: MSXFontWeightXT.regular,
                          color: context.cvColors().textThird),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(
              width: 6,
            ),
            Text(
              bean?.symbol ?? '',
              style: context.cvColors().textFirst.s14W500,
            ),
            const Spacer(),
            Column(
              children: [
                Text(
                  bean?.balance?.onChainQuantityFormat(showK: false) ?? '--',
                  style: context.cvColors().textFirst.s14W500,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
