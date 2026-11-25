import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_spot_trade/msx_data/msx_spot_trade_prefs.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:intl/intl.dart';

void showCoinTips(BuildContext context, String? coin) {
  showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      transitionDuration: const Duration(milliseconds: 300),
      transitionBuilder: (context, animation1, animation2, child) {
        return ScaleTransition(
            scale: Tween(begin: 0.0, end: 1.0).animate(CurvedAnimation(
                parent: animation1, curve: Curves.linearToEaseOut)),
            child: child);
      },
      pageBuilder: (BuildContext context, Animation<double> animation,
          Animation<double> secondaryAnimation) {
        return Dialog(
          shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(10))),
          child: MSXDialogWidget(
            coin: coin,
          ),
        );
      },
  );
}

class MSXDialogWidget extends StatelessWidget {
  final String? coin;

  const MSXDialogWidget({super.key, this.coin});

  @override
  Widget build(BuildContext context) {
    var showCoin = coin?.toUpperCase() ?? '';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
            margin: const EdgeInsets.only(top: 22),
            padding: const EdgeInsets.symmetric(
              horizontal: 32,
            ),
            child: Text(
              context.l10n().coin_content1.format([showCoin]),
              style: context.h2(),
            )),
        Container(
          height: 250,
          padding: const EdgeInsets.all(16),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n().coin_content2.format([showCoin]),
                  style: context.h3(),
                ),
                const SizedBox(
                  height: 12,
                ),
                Text(
                  context.l10n().coin_content3,
                  style: context.h3().copyWith(fontWeight: MSXFontWeightXT.medium),
                ),
                const SizedBox(
                  height: 10,
                ),
                Text(
                  context
                      .l10n()
                      .coin_content4
                      .format([coin == 'auscm' ? '9:50 ~ 10:30' : '18:00']),
                  style: context.h3(),
                ),
                const SizedBox(
                  height: 4,
                ),
                Text(
                  context.l10n().coin_content5,
                  style: context.h4().copyWith(color: context.cvColors().main),
                ),
                const SizedBox(
                  height: 10,
                ),
                Text(
                  context.l10n().coin_content6.format([
                    showCoin,
                    coin == 'auscm' ? "9:00 ~ 10:50" : "17:00 ~ 18:50"
                  ]),
                  style: context.h3(),
                ),
                const SizedBox(
                  height: 10,
                ),
                Text(
                  context.l10n().coin_content7.format([showCoin]),
                  style: context.h3(),
                ),
                const SizedBox(
                  height: 10,
                ),
                Text(
                  context.l10n().coin_content8.format([showCoin]),
                  style: context.h3(),
                ),
                const SizedBox(
                  height: 10,
                ),
                Text(
                  context.l10n().coin_content9.format([showCoin]),
                  style: context.h3(),
                ),
                const SizedBox(
                  height: 10,
                ),
                Text(
                  context.l10n().coin_content10,
                  style: context.h3(),
                ),
              ],
            ),
          ),
        ),
        InkWell(
          onTap: () {
            Navigator.of(context).pop();
          },
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            width: double.infinity,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: context.cvColors().main,
                borderRadius: const BorderRadius.all(Radius.circular(5))),
            child: Text(context.l10n().confirm, //确认
                style:
                    context.h2().copyWith(color: context.cvColors().textBlack)),
          ),
        ),
        InkWell(
          onTap: () {
            var currentTime = DateFormat('yyyy-MM-dd').format(DateTime.now());
            if (coin == 'auscm') {
              MSXSpotTradePrefs.setAuscmTodayNotShow(true);
              MSXSpotTradePrefs.setAuscmShowTime(currentTime);
            }
            if (coin == 'xfr') {
              MSXSpotTradePrefs.setXfrTodayNotShow(true);
              MSXSpotTradePrefs.setXfrShowTime(currentTime);
            }
            Navigator.of(context).pop();
          },
          child: Container(
              width: double.infinity,
              alignment: Alignment.center,
              margin: const EdgeInsets.all(12),
              child: Text(
                context.l10n().today_no_show, //今日内不再显示
                style: context
                    .h3()
                    .copyWith(color: context.cvColors().textDisable),
              )),
        )
      ],
    );
  }
}
