import 'dart:io';

import 'package:easy_rich_text/easy_rich_text.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

import 'package:msx/msx_biz/msx_small_exchange_jc/msx_model/msx_small_exchange_model.dart';
import 'package:msx/generated/jc_assets.dart';

/// 排序选择
Future exchangeJCAlert(
  BuildContext context, {
  MSXSmallExchange? smallExchange,
  required VoidCallback onTap,
}) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
      builder: (context) {
        return MSXExchangeJCDialog(
          smallExchange: smallExchange,
          onTap: onTap,
        );
      });
}

class MSXExchangeJCDialog extends StatefulWidget {
  final MSXSmallExchange? smallExchange;

  final VoidCallback onTap;

  const MSXExchangeJCDialog({super.key, this.smallExchange, required this.onTap});

  @override
  State<MSXExchangeJCDialog> createState() => MSX_ExchangeJCDialogState();
}

class MSX_ExchangeJCDialogState extends State<MSXExchangeJCDialog> {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(10)),
            child: Padding(
              padding:
                  EdgeInsets.fromLTRB(16, 20, 16, Platform.isAndroid ? 20 : 32),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                          child: Text(
                        context.l10n().exchange_detail,
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: context.cvColors().textFirst),
                      )),
                      InkWell(
                        onTap: () {
                          Navigator.of(context).pop();
                        },
                        child: Image.asset(
                            width: 20,
                            height: 20,
                            context
                                .asset(MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
                      )
                    ],
                  ),
                  const SizedBox(
                    height: 17,
                  ),
                  Container(
                    color: context.cvColors().bgStrokePrimaryLine,
                    height: 1,
                    width: double.infinity,
                  ),
                  const SizedBox(
                    height: 30,
                  ),
                  Text(
                    context.l10n().you_will_get,
                    style: context.h3().copyWith(
                        color: context.cvColors().textDisable,
                        fontWeight: MSXFontWeightXT.medium2),
                  ),
                  const SizedBox(
                    height: 10,
                  ),
                  EasyRichText(
                      '${widget.smallExchange?.earnJcAmount ?? '--'} JC',
                      defaultStyle: context.h1().copyWith(
                          fontSize: 32, fontWeight: MSXFontWeightXT.medium2),
                      patternList: [
                        EasyRichTextPattern(
                            targetString: 'JC',
                            style: context
                                .h1()
                                .copyWith(fontWeight: MSXFontWeightXT.medium))
                      ],
                  ),
                  const SizedBox(
                    height: 38,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(context.l10n().assets_total,
                          style: context.h7().copyWith(
                              color:
                                  context.cvColors().textDisable)),
                      Text(
                        '${widget.smallExchange?.totalJcAmount ?? '--'} JC',
                        style: context
                            .h2()
                            .copyWith(fontWeight: MSXFontWeightXT.medium),
                      )
                    ],
                  ),
                  const SizedBox(
                    height: 8,
                  ),
                  Container(
                    color: context.cvColors().bgStrokePrimaryLine,
                    height: 1,
                    width: double.infinity,
                  ),
                  const SizedBox(
                    height: 8,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(context.l10n().exchange_fee,
                          style: context.h7().copyWith(
                              color:
                                  context.cvColors().textDisable)),
                      Text(
                        '${widget.smallExchange?.totalJcFee ?? '--'} JC',
                        style: context
                            .h2()
                            .copyWith(fontWeight: MSXFontWeightXT.medium),
                      )
                    ],
                  ),
                  const SizedBox(
                    height: 47,
                  ),
                  Container(
                      alignment: Alignment.centerLeft,
                      child: Text(context.l10n().exchange_tip,
                          style: context.h4())),
                  const SizedBox(
                    height: 10,
                  ),
                  InkWell(
                    onTap: () {
                      widget.onTap.call();
                    },
                    child: Container(
                      alignment: Alignment.center,
                      height: 40,
                      width: double.infinity,
                      decoration: BoxDecoration(
                          color: context.cvColors().main,
                          borderRadius: BorderRadius.circular(5)),
                      child: Text(
                        context.l10n().sure_exchange,
                        style: context.h2().copyWith(
                            fontWeight: MSXFontWeightXT.medium,
                            color: context.cvColors().textIconStaticButtonText),
                      ),
                    ),
                  )
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
