import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_trade_model.dart';

///现货交易页面中的资产页面
class MSXSpotTradeAssetMargin extends StatefulWidget {
  const MSXSpotTradeAssetMargin(
      {super.key, this.marginCoinAmountBean, this.convertCoin});

  final MSXMarginCoinAmountBean? marginCoinAmountBean;

  //折合价符号
  final String? convertCoin;

  @override
  State<StatefulWidget> createState() {
    return MSXSpotTradeAssetMarginState();
  }
}

class MSXSpotTradeAssetMarginState extends State<MSXSpotTradeAssetMargin> with AutomaticKeepAliveClientMixin{
  @override
  Widget build(BuildContext context) {
    return SliverList(
      delegate: SliverChildBuilderDelegate(_itemBuilder,
          childCount: MSXUserInfoManager().isLogin() ? 2 : 1),
    );
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    if (!MSXUserInfoManager().isLogin()) {
      return MSXEmptyDataWidget(
        prompt: context.l10n().no_data,
        top: 45,
        drawablePadding: 10,
      );
    }

    MSXMarginCoinBean? bean;
    if (index == 0) {
      bean = widget.marginCoinAmountBean?.base;
    }
    if (index == 1) {
      bean = widget.marginCoinAmountBean?.quote;
    }
    return InkWell(
      onTap: () {
        pushMarginSymbolDetail(context, symbol: widget.marginCoinAmountBean?.symbol);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
            border: Border(
                bottom: BorderSide(
                    color: context.cvColors().inputBackground, width: 1))),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: context.cvColors().blackWhiteA8,
                shape: BoxShape.circle,
              ),
              // 统一网络图：支持 SVG，加载失败时露出灰色圆底，避免位图解码失败出现红叉
              child: bean?.coinLogo?.isNullOrEmpty == true
                  ? const SizedBox.shrink()
                  : MSXJCNetWorkImage(
                      bean?.coinLogo ?? '',
                      isCircle: true,
                      fit: BoxFit.cover,
                      placeholderWidget: const SizedBox.shrink(),
                    ),
            ),
            const SizedBox(
              width: 6,
            ),
            Expanded(
                child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                        child: Text(bean?.currency?.toUpperCase() ?? '',
                            style: context.h3().copyWith(
                                  fontWeight: MSXFontWeightXT.regular,
                                ))),
                    Text(
                        bean?.totalAmount?.toDecimalString(
                                minDigits: bean.coinPrecision ?? 18,
                                scale: bean.coinPrecision ?? 18) ??
                            '',
                        style: context.h3().copyWith(
                              fontWeight: MSXFontWeightXT.regular,
                            )),
                  ],
                ),
                const SizedBox(
                  height: 4,
                ),
                Row(
                  children: [
                    Expanded(
                        child: Text(
                      bean?.coinFullName ?? '--',
                      style: context.h5(),
                    )),
                    Text(
                      '${widget.convertCoin} ${bean?.convertAmount ?? ''}',
                      style: context.h5(),
                    ),
                  ],
                ),
                const SizedBox(
                  height: 10,
                ),
                Row(
                  children: [
                    Expanded(
                        child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.l10n().available,
                          style: context.h5(),
                        ),
                        const SizedBox(
                          height: 5,
                        ),
                        Text(
                            bean?.availableAmount?.toDecimalString(
                                    minDigits: bean.coinPrecision ?? 18,
                                    scale: bean.coinPrecision ?? 18) ??
                                '',
                            style: context.h4().copyWith(
                                color: context.cvColors().textFirst))
                      ],
                    )),
                    Expanded(
                        child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.l10n().borrowed,
                          style: context.h5(),
                        ),
                        const SizedBox(
                          height: 5,
                        ),
                        Text(
                            bean?.loanAmount?.toDecimalString(
                                    minDigits: bean.coinPrecision ?? 18,
                                    scale: bean.coinPrecision ?? 18) ??
                                '',
                            style: context.h4().copyWith(
                                color: context.cvColors().textFirst))
                      ],
                    )),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          context.l10n().freeze,
                          style: context.h5(),
                        ),
                        const SizedBox(
                          height: 5,
                        ),
                        Text(
                            bean?.frozenAmount?.toDecimalString(
                                    minDigits: bean.coinPrecision ?? 18,
                                    scale: bean.coinPrecision ?? 18) ??
                                '',
                            style: context.h4().copyWith(
                                color: context.cvColors().textFirst))
                      ],
                    )
                  ],
                )
              ],
            )),
          ],
        ),
      ),
    );
  }

  @override
  bool get wantKeepAlive => true;
}
