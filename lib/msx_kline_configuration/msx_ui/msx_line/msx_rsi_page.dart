import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:msx/msx_apis/msx_k_line/msx_kline_settings_local_repository.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_params.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_indicator_settings_scaffold.dart';

import 'package:msx/msx_common/msx_text-input-formatter/msx_formatter.dart';
import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_prefs.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_common_widget.dart';

///RSI 的设置页面
class MSXRsiPage extends ConsumerStatefulWidget {
  const MSXRsiPage({super.key});

  @override
  ConsumerState<MSXRsiPage> createState() {
    return MSX_RsiPageState();
  }
}

class MSX_RsiPageState extends ConsumerState<MSXRsiPage> {
  MSXRsiData? rsiData; //rsi的数据类

  var controllerRSI1 = TextEditingController();
  var controllerRSI2 = TextEditingController();
  var controllerRSI3 = TextEditingController();
  final _key = List.generate(3, (_) => GlobalKey());

  @override
  void initState() {
    super.initState();
    MSXKlineIndicatorPrefs.getRsi().then((value) {
      if (!mounted) return;
      setState(() {
        rsiData = value;
      });
      rsiData?.rsi1Value?.toString().let((self) {
        controllerRSI1.text = self;
      });
      rsiData?.rsi2Value?.toString().let((self) {
        controllerRSI2.text = self;
      });
      rsiData?.rsi3Value?.toString().let((self) {
        controllerRSI3.text = self;
      });
      controllerRSI1.addListener(() {
        if (controllerRSI1.text.toString() == '0') {
          controllerRSI1.text = '';
          rsiData?.rsi1Value = null;
          return;
        }
        if (controllerRSI1.text.toString().isEmpty) {
          rsiData?.rsi1Value = null;
          return;
        }
        rsiData?.rsi1Value = int.parse(controllerRSI1.text.toString());
      });
      controllerRSI2.addListener(() {
        if (controllerRSI2.text.toString() == '0') {
          controllerRSI2.text = '';
          rsiData?.rsi2Value = null;
          return;
        }
        if (controllerRSI2.text.toString().isEmpty) {
          rsiData?.rsi2Value = null;
          return;
        }
        rsiData?.rsi2Value = int.parse(controllerRSI2.text.toString());
      });
      controllerRSI3.addListener(() {
        if (controllerRSI3.text.toString() == '0') {
          controllerRSI3.text = '';
          rsiData?.rsi3Value = null;
          return;
        }
        if (controllerRSI3.text.toString().isEmpty) {
          rsiData?.rsi3Value = null;
          return;
        }
        rsiData?.rsi3Value = int.parse(controllerRSI3.text.toString());
      });
    });
  }

  @override
  void dispose() {
    controllerRSI1.dispose();
    controllerRSI2.dispose();
    controllerRSI3.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MSXIndicatorSettingsScaffold(
      title: 'RSI',
      body: _bollSettingWidget(),
      onReset: () {
        setState(() {
          rsiData = MSXDefaultKlineData.getDefaultRsiData();
        });
        rsiData?.rsi1Value
            ?.toString()
            .let((self) => controllerRSI1.text = self);
        rsiData?.rsi2Value
            ?.toString()
            .let((self) => controllerRSI2.text = self);
        rsiData?.rsi3Value
            ?.toString()
            .let((self) => controllerRSI3.text = self);
        FocusScope.of(context).unfocus();
      },
      onSave: () {
        var rsi = rsiData;
        var defaultRsi = MSXDefaultKlineData.getDefaultRsiData();
        rsi?.rsi1Value ??= defaultRsi.rsi1Value;
        rsi?.rsi2Value ??= defaultRsi.rsi2Value;
        rsi?.rsi3Value ??= defaultRsi.rsi3Value;
        rsi?.let((self) => ref
            .read(klineIndicatorParamsProvider.notifier)
            .updateRsi(self));
      },
    );
  }

  //RSI的主设置页面
  Widget _bollSettingWidget() {
    return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 3, 16, 16),
        child: Column(
          children: [
            getListHeadView(context),
            const SizedBox(height: 6),
            rowTitleInputColorSelect(context, 'RSI1', rsiData?.rsi1Color,
                controller: controllerRSI1,
                inputFormatters: [
                  MSXNumberTextInputFormatter(maxValue: '999', decimalDigits: 0),
                ],
                key: _key[0], onChanged: (value) {
              value?.let((self) {
                setState(() {
                  rsiData?.rsi1Color = value;
                });
              });
            }),
            rowTitleInputColorSelect(context, 'RSI2', rsiData?.rsi2Color,
                controller: controllerRSI2,
                inputFormatters: [
                  MSXNumberTextInputFormatter(maxValue: '999', decimalDigits: 0),
                ],
                key: _key[1], onChanged: (value) {
              value?.let((self) {
                setState(() {
                  rsiData?.rsi2Color = value;
                });
              });
            }),
            rowTitleInputColorSelect(context, 'RSI3', rsiData?.rsi3Color,
                controller: controllerRSI3,
                inputFormatters: [
                  MSXNumberTextInputFormatter(maxValue: '999', decimalDigits: 0),
                ],
                key: _key[2], onChanged: (value) {
              value?.let((self) {
                setState(() {
                  rsiData?.rsi3Color = value;
                });
              });
            }),
          ],
        ));
  }
}
