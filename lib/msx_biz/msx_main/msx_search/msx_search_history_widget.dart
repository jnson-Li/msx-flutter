import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_future_perpetual_tag_widget.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_apis/msx_config/msx_etf_market_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_repository.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_quota/msx_quota_utils.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXSearchHistoryWidget extends StatefulWidget {
  const MSXSearchHistoryWidget(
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
  State<MSXSearchHistoryWidget> createState() => MSXSearchHistoryWidgetState();
}

class MSXSearchHistoryWidgetState extends State<MSXSearchHistoryWidget> {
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
              width: 16,
              height: 16,
              context.assetNoDark(MsximageAsset.assetSvgMsxQuotaSearchHistoryDelete),
              colorFilter: ColorFilter.mode(
                context.cvColors().textThird,
                BlendMode.srcATop,
              ),
            ),
          )
        ],
      ),
      const SizedBox(height: 12),
      Wrap(
          spacing: 6,
          runSpacing: 8,
          children: widget.data
              .map((e) => MSXSearchHistoryItemWidget(
                    data: e,
                    isPopClick: widget.isPopClick,
                    bizType: widget.bizType,
                    clickSymbolCallback: widget.clickSymbolCallback,
                  ))
              .toList()),
      const SizedBox(height: 12),
    ]);
  }
}

class MSXSearchHistoryItemWidget extends StatelessWidget {
  const MSXSearchHistoryItemWidget(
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
        } else if(data.marketType == MSXKlineMarketType.stock) {
          data.symbol?.let((self) => context.push(
            MSXRouterManifest.stockKLineMainPage(symbol: self),
          ));
        } else {
          context.push(MSXRouterManifest.kLineMainPageV2(
              type: data.marketType!, symbol: data.symbol!));
        }
      },
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          border: Border.all(color: context.cvColors().borderSubtle, width: 1),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _nameWidget(context, titleLeft, titleLeft2),
            isMargin
                ? Row(
                  children: [
                    const SizedBox(width: 2),
                    Container(
                        padding: EdgeInsets.symmetric(horizontal: 2, vertical: 1),
                        decoration: ShapeDecoration(
                          color: context.cvColors().mainA10,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        child: Text(
                          "${data.marginNum}X",
                          style: context.cvColors().textFirst.s10W400,
                        ),
                      ),
                  ],
                )
                : Container(),
          ],
        ),
      ),
    );
  }

  Widget _nameWidget(BuildContext context, String? titleLeft, String? titleLeft2) {
    if (data.marketType == MSXKlineMarketType.cType ||
        data.marketType == MSXKlineMarketType.uType) {
      return MSXPerpetualTagWidget(
        leftTitle: titleLeft ?? "",
        leftTextStyle: context.cvColors().textFirst.s12W500,
        rightTitle: titleLeft2 ?? "",
      );
    } else {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _leftWidget(context, titleLeft),
          _rightWidget(context, titleLeft2),
        ],
      );
    }
  }

  Widget _leftWidget(BuildContext context, String? text) {
    return Text(
      text ?? "",
      style: context.cvColors().textFirst.s12W500,
      strutStyle: const StrutStyle(forceStrutHeight: true),
    );
  }

  Widget _rightWidget(BuildContext context,String? text) {
    return Text(
      text ?? "",
      style: context.cvColors().textThird.s10W400,
    );
  }
}
