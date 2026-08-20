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
  late List<GlobalKey> _key; //用于获取颜色选择弹窗的位置之用

  @override
  void initState() {
    super.initState();
    MSXKlineIndicatorPrefs.getRsi().then((value) {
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
      _key = List.generate(3, (index) => GlobalKey());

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
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: 'RSI',
        actions: [
          InkWell(
            onTap: () {
              // 重置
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
            var rsi = rsiData;
            var defaultRsi = MSXDefaultKlineData.getDefaultRsiData();
            rsi?.rsi1Value ??= defaultRsi.rsi1Value;
            rsi?.rsi2Value ??= defaultRsi.rsi2Value;
            rsi?.rsi3Value ??= defaultRsi.rsi3Value;
            rsi?.let((self) => ref
                .read(klineIndicatorParamsProvider.notifier)
                .updateRsi(self));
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
