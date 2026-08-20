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

///BOLL 布林线的设置页面
class MSXBollPage extends ConsumerStatefulWidget {
  const MSXBollPage({super.key});

  @override
  ConsumerState<MSXBollPage> createState() {
    return MSX_BollPageState();
  }
}

class MSX_BollPageState extends ConsumerState<MSXBollPage> {
  MSXBollData? bollData; //boll的数据类

  var controllerPeriod = TextEditingController();
  var controllerBandwidth = TextEditingController();
  late List<GlobalKey> _key; //用于获取颜色选择弹窗的位置之用

  @override
  void initState() {
    super.initState();
    MSXKlineIndicatorPrefs.getBoll().then((value) {
      setState(() {
        bollData = value;
      });
      bollData?.period?.toString().let((self) {
        controllerPeriod.text = self;
      });
      bollData?.bandwidth?.toString().let((self) {
        controllerBandwidth.text = self;
      });
      _key = List.generate(3, (index) => GlobalKey());

      controllerPeriod.addListener(() {
        if (controllerPeriod.text.toString() == '0') {
          controllerPeriod.text = '';
          bollData?.period = null;
          return;
        }
        if (controllerPeriod.text.toString().isEmpty) {
          bollData?.period = null;
          return;
        }
        bollData?.period = int.parse(controllerPeriod.text.toString());
      });
      controllerBandwidth.addListener(() {
        bollData?.bandwidth = double.parse(controllerBandwidth.text.toString());
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: 'BOLL',
        actions: [
          InkWell(
            onTap: () {
              // 重置
              setState(() {
                bollData = MSXDefaultKlineData.getDefaultBollData();
              });
              bollData?.period
                  ?.toString()
                  .let((self) => controllerPeriod.text = self);
              bollData?.bandwidth
                  ?.toString()
                  .let((self) => controllerBandwidth.text = self);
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
            var boll = bollData;
            var defaultBoll = MSXDefaultKlineData.getDefaultBollData();
            boll?.period ??= defaultBoll.period;
            boll?.bandwidth ??= defaultBoll.bandwidth;
            boll?.let((self) => ref
                .read(klineIndicatorParamsProvider.notifier)
                .updateBoll(self));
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
                title: context.l10n().calculation_period,//计算周期
                controller: controllerPeriod,
                inputFormatter: [
                  MSXNumberTextInputFormatter(maxValue: '999', decimalDigits: 0),
                ]),
            rowTitleInput(
                context: context,
                title: context.l10n().bandwidth,//带宽
                controller: controllerBandwidth,
                inputFormatter: [
                  MSXNumberTextInputFormatter(
                      maxValue: '999.99', decimalDigits: 2),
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
            titleColorSelect(context, 'UP', _key[0], bollData?.upColor,
                onChanged: (value) {
              value?.let((self) {
                setState(() {
                  bollData?.upColor = value;
                });
              });
            }),
            titleColorSelect(context, 'MB', _key[1], bollData?.mbColor,
                onChanged: (value) {
              value?.let((self) {
                setState(() {
                  bollData?.mbColor = value;
                });
              });
            }),
            titleColorSelect(context, 'DN', _key[2], bollData?.dnColor,
                onChanged: (value) {
              value?.let((self) {
                setState(() {
                  bollData?.dnColor = value;
                });
              });
            }),
          ],
        ));
  }
}
