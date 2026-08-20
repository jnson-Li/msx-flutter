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

///stochRSI 的设置页面
class MSXStochRSIPage extends ConsumerStatefulWidget {
  const MSXStochRSIPage({super.key});

  @override
  ConsumerState<MSXStochRSIPage> createState() {
    return MSX_StochRSIPageState();
  }
}

class MSX_StochRSIPageState extends ConsumerState<MSXStochRSIPage> {
  MSXStochRSIData? stochRSIData; //stochRSI的数据类

  var controllerRsiPeriod = TextEditingController();
  var controllerStochPeriod = TextEditingController();
  var controllerKValue = TextEditingController();
  var controllerDValue = TextEditingController();
  late List<GlobalKey> _key; //用于获取颜色选择弹窗的位置之用

  @override
  void initState() {
    super.initState();
    MSXKlineIndicatorPrefs.getStochRSI().then((value) {
      setState(() {
        stochRSIData = value;
      });
      stochRSIData?.rsiPeriod?.toString().let((self) {
        controllerRsiPeriod.text = self;
      });
      stochRSIData?.stochPeriod?.toString().let((self) {
        controllerStochPeriod.text = self;
      });
      stochRSIData?.kValue?.toString().let((self) {
        controllerKValue.text = self;
      });
      stochRSIData?.dValue?.toString().let((self) {
        controllerDValue.text = self;
      });
      _key = List.generate(2, (index) => GlobalKey());

      controllerRsiPeriod.addListener(() {
        if (controllerRsiPeriod.text.toString() == '0') {
          controllerRsiPeriod.text = '';
          stochRSIData?.rsiPeriod = null;
          return;
        }
        if (controllerRsiPeriod.text.toString().isEmpty) {
          stochRSIData?.rsiPeriod = null;
          return;
        }
        stochRSIData?.rsiPeriod = int.parse(controllerRsiPeriod.text.toString());
      });
      controllerStochPeriod.addListener(() {
        if (controllerStochPeriod.text.toString() == '0') {
          controllerStochPeriod.text = '';
          stochRSIData?.stochPeriod = null;
          return;
        }
        if (controllerStochPeriod.text.toString().isEmpty) {
          stochRSIData?.stochPeriod = null;
          return;
        }
        stochRSIData?.stochPeriod = int.parse(controllerStochPeriod.text.toString());
      });
      controllerKValue.addListener(() {
        if (controllerKValue.text.toString() == '0') {
          controllerKValue.text = '';
          stochRSIData?.kValue = null;
          return;
        }
        if (controllerKValue.text.toString().isEmpty) {
          stochRSIData?.kValue = null;
          return;
        }
        stochRSIData?.kValue = int.parse(controllerKValue.text.toString());
      });
      controllerDValue.addListener(() {
        if (controllerDValue.text.toString() == '0') {
          controllerDValue.text = '';
          stochRSIData?.dValue = null;
          return;
        }
        if (controllerDValue.text.toString().isEmpty) {
          stochRSIData?.dValue = null;
          return;
        }
        stochRSIData?.dValue = int.parse(controllerDValue.text.toString());
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: 'StochRSI',
        actions: [
          InkWell(
            onTap: () {
              // 重置
              setState(() {
                stochRSIData = MSXDefaultKlineData.getDefaultStochRSIData();
              });
              stochRSIData?.rsiPeriod
                  ?.toString()
                  .let((self) => controllerRsiPeriod.text = self);
              stochRSIData?.stochPeriod
                  ?.toString()
                  .let((self) => controllerStochPeriod.text = self);
              stochRSIData?.kValue
                  ?.toString()
                  .let((self) => controllerKValue.text = self);
              stochRSIData?.dValue
                  ?.toString()
                  .let((self) => controllerDValue.text = self);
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
            var stochRSI = stochRSIData;
            var defaultStochRSI = MSXDefaultKlineData.getDefaultStochRSIData();
            stochRSI?.rsiPeriod ??= defaultStochRSI.rsiPeriod;
            stochRSI?.stochPeriod ??= defaultStochRSI.stochPeriod;
            stochRSI?.kValue ??= defaultStochRSI.kValue;
            stochRSI?.dValue ??= defaultStochRSI.dValue;
            stochRSI?.let((self) => ref
                .read(klineIndicatorParamsProvider.notifier)
                .updateStochRSI(self));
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
                title: context.l10n().rsi_period,//RSI周期
                controller: controllerRsiPeriod,
                inputFormatter: [
                  MSXNumberTextInputFormatter(maxValue: '999', decimalDigits: 0),
                ]),
            rowTitleInput(
                context: context,
                title: context.l10n().stoch_period,//Stoch周期
                controller: controllerStochPeriod,
                inputFormatter: [
                  MSXNumberTextInputFormatter(
                      maxValue: '999', decimalDigits: 0),
                ]),
            rowTitleInput(
                context: context,
                title: context.l10n().smooth_k,//平滑K
                controller: controllerKValue,
                inputFormatter: [
                  MSXNumberTextInputFormatter(
                      maxValue: '999', decimalDigits: 0),
                ]),
            rowTitleInput(
                context: context,
                title: context.l10n().smooth_d,//平滑D
                controller: controllerDValue,
                inputFormatter: [
                  MSXNumberTextInputFormatter(
                      maxValue: '999', decimalDigits: 0),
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
            leftRightTitle(context, context.l10n().index_line,context.l10n().color),
            const SizedBox(height: 6),
            titleColorSelect(context, 'K', _key[0], stochRSIData?.kColor,
                onChanged: (value) {
              value?.let((self) {
                setState(() {
                  stochRSIData?.kColor = value;
                });
              });
            }),
            titleColorSelect(context, 'D', _key[1], stochRSIData?.dColor,
                onChanged: (value) {
              value?.let((self) {
                setState(() {
                  stochRSIData?.dColor = value;
                });
              });
            }),
          ],
        ));
  }
}
