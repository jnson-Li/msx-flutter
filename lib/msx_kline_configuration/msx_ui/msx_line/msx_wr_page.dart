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

///WR 的设置页面
class MSXWrPage extends ConsumerStatefulWidget {
  const MSXWrPage({super.key});

  @override
  ConsumerState<MSXWrPage> createState() {
    return MSX_WrPageState();
  }
}

class MSX_WrPageState extends ConsumerState<MSXWrPage> {
  MSXWrData? wrData; //wr的数据类

  var controllerWr1 = TextEditingController();
  var controllerWr2 = TextEditingController();
  late List<GlobalKey> _key; //用于获取颜色选择弹窗的位置之用

  @override
  void initState() {
    super.initState();
    _key = List.generate(2, (index) => GlobalKey());
    MSXKlineIndicatorPrefs.getWr().then((value) {
      setState(() {
        wrData = value;
      });
      wrData?.wr1Value?.toString().let((self) {
        controllerWr1.text = self;
      });
      wrData?.wr2Value?.toString().let((self) {
        controllerWr2.text = self;
      });
      controllerWr1.addListener(() {
        if (controllerWr1.text.toString() == '0') {
          controllerWr1.text = '';
          wrData?.wr1Value = null;
          return;
        }
        if (controllerWr1.text.toString().isEmpty) {
          wrData?.wr1Value = null;
          return;
        }
        wrData?.wr1Value = int.parse(controllerWr1.text.toString());
      });
      controllerWr2.addListener(() {
        if (controllerWr2.text.toString() == '0') {
          controllerWr2.text = '';
          wrData?.wr2Value = null;
          return;
        }
        if (controllerWr2.text.toString().isEmpty) {
          wrData?.wr2Value = null;
          return;
        }
        wrData?.wr2Value = int.parse(controllerWr2.text.toString());
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: 'WR',
        actions: [
          InkWell(
            onTap: () {
              // 重置
              setState(() {
                wrData = MSXDefaultKlineData.getDefaultWrData();
              });
              wrData?.wr1Value
                  ?.toString()
                  .let((self) => controllerWr1.text = self);
              wrData?.wr2Value
                  ?.toString()
                  .let((self) => controllerWr2.text = self);
              FocusScope.of(context).unfocus();
            },
            child: Text(
              context.l10n().reset, //重置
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
            var wr = wrData;
            var defaultWr = MSXDefaultKlineData.getDefaultWrData();
            wr?.wr1Value ??= defaultWr.wr1Value;
            wr?.wr2Value ??= defaultWr.wr2Value;
            wr?.let((self) =>
                ref.read(klineIndicatorParamsProvider.notifier).updateWr(self));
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
              style: context.h3().copyWith(
                  color: context.cvColors().textWhite,
                  fontWeight: FontWeight.w600),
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
            rowTitleInputColorSelect(context, 'WR1', wrData?.wr1Color,
                controller: controllerWr1,
                inputFormatters: [
                  MSXNumberTextInputFormatter(maxValue: '999', decimalDigits: 0),
                ],
                key: _key[0], onChanged: (value) {
              value?.let((self) {
                setState(() {
                  wrData?.wr1Color = value;
                });
              });
            }),
            rowTitleInputColorSelect(context, 'WR2', wrData?.wr2Color,
                controller: controllerWr2,
                inputFormatters: [
                  MSXNumberTextInputFormatter(maxValue: '999', decimalDigits: 0),
                ],
                key: _key[1], onChanged: (value) {
              value?.let((self) {
                setState(() {
                  wrData?.wr2Color = value;
                });
              });
            }),
          ],
        ));
  }
}
