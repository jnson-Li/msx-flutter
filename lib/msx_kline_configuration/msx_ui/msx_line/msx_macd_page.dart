import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:msx/msx_apis/msx_k_line/msx_kline_settings_local_repository.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_params.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_common/msx_text-input-formatter/msx_formatter.dart';
import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_prefs.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_common_widget.dart';

///MACD 的设置页面
class MSXMacdPage extends ConsumerStatefulWidget {
  const MSXMacdPage({super.key});

  @override
  ConsumerState<MSXMacdPage> createState() {
    return MSX_MacdPageState();
  }
}

class MSX_MacdPageState extends ConsumerState<MSXMacdPage> {
  MSXMacdData? macdData; //macd的数据类

  var controllerShort = TextEditingController();
  var controllerLong = TextEditingController();
  var controllerAvg = TextEditingController();
  late List<GlobalKey> _key; //用于获取颜色选择弹窗的位置之用

  @override
  void initState() {
    super.initState();
    MSXKlineIndicatorPrefs.getMacd().then((value) {
      setState(() {
        macdData = value;
      });
      macdData?.shortPeriod?.toString().let((self) {
        controllerShort.text = self;
      });
      macdData?.longPeriod?.toString().let((self) {
        controllerLong.text = self;
      });
      macdData?.avgPeriod?.toString().let((self) {
        controllerAvg.text = self;
      });
      _key = List.generate(2, (index) => GlobalKey());

      controllerShort.addListener(() {
        if (controllerShort.text.toString() == '0') {
          controllerShort.text = '';
          macdData?.shortPeriod = null;
          return;
        }
        if (controllerShort.text.toString().isEmpty) {
          macdData?.shortPeriod = null;
          return;
        }
        macdData?.shortPeriod = int.parse(controllerShort.text.toString());
      });
      controllerLong.addListener(() {
        if (controllerLong.text.toString() == '0') {
          controllerLong.text = '';
          macdData?.longPeriod = null;
          return;
        }
        if (controllerLong.text.toString().isEmpty) {
          macdData?.longPeriod = null;
          return;
        }
        macdData?.longPeriod = int.parse(controllerLong.text.toString());
      });
      controllerAvg.addListener(() {
        if (controllerAvg.text.toString() == '0') {
          controllerAvg.text = '';
          macdData?.avgPeriod = null;
          return;
        }
        if (controllerAvg.text.toString().isEmpty) {
          macdData?.avgPeriod = null;
          return;
        }
        macdData?.avgPeriod = int.parse(controllerAvg.text.toString());
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: 'MACD',
        actions: [
          InkWell(
            onTap: () {
              // 重置
              setState(() {
                macdData = MSXDefaultKlineData.getDefaultMacdData();
              });
              macdData?.shortPeriod
                  ?.toString()
                  .let((self) => controllerShort.text = self);
              macdData?.longPeriod
                  ?.toString()
                  .let((self) => controllerLong.text = self);
              macdData?.avgPeriod
                  ?.toString()
                  .let((self) => controllerAvg.text = self);
              FocusScope.of(context).unfocus();
            },
            child: Text(
              context.l10n().reset,
              style: context.h3().copyWith(color: context.cvColors().main),
            ),
          )
        ],
      ),
      body: _pageWidget(),
    );
  }

  Widget _pageWidget() {
    return SafeArea(
        child: Column(
      children: [
        Expanded(child: _bollSettingWidget()),
        InkWell(
          onTap: () {
            //确认
            var macd = macdData;
            var defaultMacd = MSXDefaultKlineData.getDefaultMacdData();
            macd?.shortPeriod ??= defaultMacd.shortPeriod;
            macd?.longPeriod ??= defaultMacd.longPeriod;
            macd?.avgPeriod ??= defaultMacd.avgPeriod;
            macd?.let((self) => ref
                .read(klineIndicatorParamsProvider.notifier)
                .updateMacd(self));
            context.popHybrid();
          },
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: context.cvColors().main,
                borderRadius: const BorderRadius.all(Radius.circular(24))),
            width: double.infinity,
            height: 48,
            child: Text(
              context.l10n().confirm,
              style: context.h3().copyWith(color: context.cvColors().textWhite,fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(height: 30)
      ],
    ));
  }

  //boll的主设置页面
  Widget _bollSettingWidget() {
    return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 3, 16, 16),
        child: Column(
          children: [
            rowTitleInput(
                context: context,
                title: context.l10n().short_period, //短周期
                controller: controllerShort,
                inputFormatter: [
                  MSXNumberTextInputFormatter(maxValue: '999', decimalDigits: 0),
                ]),
            rowTitleInput(
                context: context,
                title: context.l10n().long_period, //长周期
                controller: controllerLong,
                inputFormatter: [
                  MSXNumberTextInputFormatter(maxValue: '999', decimalDigits: 0),
                ]),
            rowTitleInput(
                context: context,
                title: context.l10n().moving_average_period, //移动平均周期
                controller: controllerAvg,
                inputFormatter: [
                  MSXNumberTextInputFormatter(maxValue: '999', decimalDigits: 0),
                ]),
            Container(
              margin: const EdgeInsets.only(top: 4),
              height: 1,
              width: double.infinity,
              color: context.cvColors().inputBackground,
            ),
            const SizedBox(
              height: 20,
            ),
            leftRightTitle(context, context.l10n().index_line, context.l10n().color),
            const SizedBox(height: 6),
            titleColorSelect(context, 'DIF', _key[0], macdData?.difColor,
                onChanged: (value) {
              value?.let((self) {
                setState(() {
                  macdData?.difColor = value;
                });
              });
            }),
            titleColorSelect(context, 'DEA', _key[1], macdData?.deaColor,
                onChanged: (value) {
              value?.let((self) {
                setState(() {
                  macdData?.deaColor = value;
                });
              });
            }),
          ],
        ));
  }
}
