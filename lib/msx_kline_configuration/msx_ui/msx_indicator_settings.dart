import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_setting_item_widget.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

class MSXIndicatorSettings extends StatelessWidget {
  const MSXIndicatorSettings({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().indicator_settings),//指标设置
      body: SafeArea(
          child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(context.l10n().main_image,//主图
                  style: context
                      .h3()
                      .copyWith(color: context.cvColors().textDisable)),
            ),
            const SizedBox(height: 8),
            MSXSettingItemWidget(
              list: [
                MSXItem("ma", context.l10n().ma_moving_average),//MA  移动平均线
                MSXItem("ema", context.l10n().ema_weighted_moving_average),//EMA  加权移动平均线
                MSXItem("boll", context.l10n().boll_bollinger_line),//BOLL  布林线
                MSXItem("sar", context.l10n().sar_turning_point_indicators)//SAR  转向点指标
              ],
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(context.l10n().subplot,//副图
                  style: context
                      .h3()
                      .copyWith(color: context.cvColors().textDisable)),
            ),
            const SizedBox(height: 8),
            MSXSettingItemWidget(
              list: [
                MSXItem("macd", context.l10n().macd_title),//MACD  指数平滑异同异同平均线
                MSXItem("kdj", context.l10n().kdj_title),//KDJ  随机指标
                MSXItem("rsi", context.l10n().rsi_title),//RSI  相对强弱指标
                MSXItem("wr", context.l10n().wr_title),//WR  转向点指标
                MSXItem("obv", context.l10n().obv_title),//OBV  能量潮指标
                MSXItem("stochRsi", context.l10n().stoch_rsi_title)//StochRSI  随机相对强弱指数
              ],  
            )
          ],
        ),
      ),
      ),
    );
  }
}