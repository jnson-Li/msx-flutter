import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_config/msx_etf_market_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_history_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_quota/msx_quota_utils.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';

class MSXSpotSearchHistoryWidget extends StatefulWidget {
  const MSXSpotSearchHistoryWidget(
      {super.key,
      required this.data,
      required this.onClear,
      this.clickSymbolCallback,
      this.bizType = MSXBizType.spot,
      this.isPopClick = false});

  final List<MSXHomeSearchHistoryItem> data;
  final VoidCallback onClear;
  final bool isPopClick;
  final MSXBizType bizType;

  ///点击条目返回市场名称和bizType
  final ValueChanged<Map<String, dynamic>>? clickSymbolCallback;

  @override
  State<MSXSpotSearchHistoryWidget> createState() =>
      MSX_JuSpotSearchHistoryWidgetState();
}

class MSX_JuSpotSearchHistoryWidgetState extends State<MSXSpotSearchHistoryWidget> {
  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 16),
      Row(
        children: [
          Expanded(
            child: Text(
              context.l10n().lasted_look,
              style: context.cvColors().textFirst.s16W500,
            ),
          ),
          InkWell(
            onTap: widget.onClear,
            child: SvgPicture.asset(
              width: 20,
              height: 20,
              context.assetNoDark(MsximageAsset.assetSvgMsxQuotaSearchHistoryDelete),
              colorFilter: ColorFilter.mode(
                context.cvColors().textThird,
                BlendMode.srcATop,
              ),
            ),
          )
        ],
      ),
      const SizedBox(height: 8),
      Wrap(
          spacing: 6,
          runSpacing: 8,
          children: widget.data
              .map((e) => MSX_HistoryItemWidget(
                    data: e,
                    isPopClick: widget.isPopClick,
                    bizType: widget.bizType,
                    clickSymbolCallback: widget.clickSymbolCallback,
                  ))
              .toList()),
      const SizedBox(height: 16),
    ]);
  }
}

class MSX_HistoryItemWidget extends StatelessWidget {
  const MSX_HistoryItemWidget(
      {super.key,
      required this.data,
      required this.isPopClick,
      required this.bizType,
      this.clickSymbolCallback});

  final MSXHomeSearchHistoryItem data;
  final bool isPopClick;
  final MSXBizType bizType;

  ///点击条目返回市场名称和bizType
  final ValueChanged<Map<String, dynamic>>? clickSymbolCallback;

  @override
  Widget build(BuildContext context) {
    String? titleLeft = data.symbol;
    String? titleLeft2 = data.rightText;
    bool isMargin = (data.marketType == MSXKlineMarketType.margin);
    if (data.marketType == MSXKlineMarketType.spot ||
        data.marketType == MSXKlineMarketType.margin) {
      final config = MSXSpotMarketConfigRepository()
          .getSpotMarketConfig(symbol: data.symbol ?? '');
      titleLeft = config?.displayName ?? data.symbol?.toUpperCase();
    } else if (data.marketType == MSXKlineMarketType.cType ||
        data.marketType == MSXKlineMarketType.uType) {
      titleLeft = data.symbol?.replaceAll("_", "").toUpperCase();
      titleLeft2 = context.l10n().market_future_swap_short;
    } else if (data.marketType == MSXKlineMarketType.deCType ||
        data.marketType == MSXKlineMarketType.deUType) {
      titleLeft = data.leftText?.replaceAll("_", "").toUpperCase();
      titleLeft2 = data.rightText ?? "";
    } else if (data.marketType == MSXKlineMarketType.onChainType) {
      titleLeft = data.symbol?.toUpperCase();
    }
    return InkWell(
      onTap: () {
        if (isPopClick) {
          ///切换市场的点击事件
          var config = MSXEtfMarketConfigRepository()
              .getEtfMarketConfig(symbol: data.symbol ?? '');
          var mapModel = MSXSymbolCallbackModel().get(
              bizType: bizType,
              isEtf: config != null,
              symbol: data.symbol ?? '');
          clickSymbolCallback?.call(mapModel);
        } else if (data.marketType == MSXKlineMarketType.onChainType) {
          context.push(MSXRouterManifest.onChainKLineMainPage(
            symbol: data.symbol ?? '',
            chain: data.chain ?? '',
            address: data.address ?? '',
          ));
        } else {
          context.push(MSXRouterManifest.kLineMainPageV2(
              type: data.marketType!, symbol: data.symbol!));
        }
      },
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 12,),
        decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          border: Border.all(color: context.cvColors().borderSubtle, width: 1),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _leftWidget(context, titleLeft),
            //_rightWidget(context, titleLeft2),
            Container(),
          ],
        ),
      ),
    );
  }

  Widget _leftWidget(BuildContext context, String? text) {
    return Text(
      text ?? "",
      style: context.cvColors().textFirst.s12W500,
    );
  }

  Widget _rightWidget(BuildContext context, String? text) {
    if (data.marketType == MSXKlineMarketType.cType ||
        data.marketType == MSXKlineMarketType.uType) {
      return Row(
        children: [
          Container(
            height: 28,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(3),
              color: context.cvColors().bgSecond,
            ),
            child: Text(
              text ?? "",
              style: context.cvColors().textFirst.s12W500,
            ),
          ),
        ],
      );
    }
    return Text(
      text ?? "",
      style: context.cvColors().textThird.s10W400,
    );
  }
}
