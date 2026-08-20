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

///KDJ 的设置页面
class MSXKdjPage extends ConsumerStatefulWidget {
  const MSXKdjPage({super.key});

  @override
  ConsumerState<MSXKdjPage> createState() {
    return MSX_KdjPageState();
  }
}

class MSX_KdjPageState extends ConsumerState<MSXKdjPage> {
  MSXKdjData? kdjData; //kdj的数据类

  var controllerPeriod = TextEditingController();
  var controllerAvgPeriod1 = TextEditingController();
  var controllerAvgPeriod2 = TextEditingController();
  late List<GlobalKey> _key; //用于获取颜色选择弹窗的位置之用
  @override
  void initState() {
    super.initState();
    MSXKlineIndicatorPrefs.getKdj().then((value) {
      setState(() {
        kdjData = value;
      });
      kdjData?.period?.toString().let((self) {
        controllerPeriod.text = self;
      });
      kdjData?.avgPeriod1?.toString().let((self) {
        controllerAvgPeriod1.text = self;
      });
      kdjData?.avgPeriod2?.toString().let((self) {
        controllerAvgPeriod2.text = self;
      });
      _key = List.generate(3, (index) => GlobalKey());

      controllerPeriod.addListener(() {
        if (controllerPeriod.text.toString() == '0') {
          controllerPeriod.text = '';
          kdjData?.period = null;
          return;
        }
        if (controllerPeriod.text.toString().isEmpty) {
          kdjData?.period = null;
          return;
        }
        kdjData?.period = int.parse(controllerPeriod.text.toString());
      });
      controllerAvgPeriod1.addListener(() {
        if (controllerAvgPeriod1.text.toString() == '0') {
          controllerAvgPeriod1.text = '';
          kdjData?.avgPeriod1 = null;
          return;
        }
        if (controllerAvgPeriod1.text.toString().isEmpty) {
          kdjData?.avgPeriod1 = null;
          return;
        }
        kdjData?.avgPeriod1 = int.parse(controllerAvgPeriod1.text.toString());
      });
      controllerAvgPeriod2.addListener(() {
        if (controllerAvgPeriod2.text.toString() == '0') {
          controllerAvgPeriod2.text = '';
          kdjData?.avgPeriod2 = null;
          return;
        }
        if (controllerAvgPeriod2.text.toString().isEmpty) {
          kdjData?.avgPeriod2 = null;
          return;
        }
        kdjData?.avgPeriod2 = int.parse(controllerAvgPeriod2.text.toString());
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: 'KDJ',
        actions: [
          InkWell(
            onTap: () {
              // 重置
              setState(() {
                kdjData = MSXDefaultKlineData.getDefaultKdjData();
              });
              kdjData?.period
                  ?.toString()
                  .let((self) => controllerPeriod.text = self);
              kdjData?.avgPeriod1
                  ?.toString()
                  .let((self) => controllerAvgPeriod1.text = self);
              kdjData?.avgPeriod2
                  ?.toString()
                  .let((self) => controllerAvgPeriod2.text = self);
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
            var kdj = kdjData;
            var defaultKdj = MSXDefaultKlineData.getDefaultKdjData();
            kdj?.period ??= defaultKdj.period;
            kdj?.avgPeriod1 ??= defaultKdj.avgPeriod1;
            kdj?.avgPeriod2 ??= defaultKdj.avgPeriod2;
            kdj?.let((self) => ref
                .read(klineIndicatorParamsProvider.notifier)
                .updateKdj(self));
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

  //boll的主设置页面
  Widget _bollSettingWidget() {
    return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 3, 16, 16),
        child: Column(
          children: [
            rowTitleInput(
                context: context,
                title: context.l10n().calculation_period, //计算周期
                controller: controllerPeriod,
                inputFormatter: [
                  MSXNumberTextInputFormatter(maxValue: '999', decimalDigits: 0),
                ]),
            rowTitleInput(
                context: context,
                title: context.l10n().moving_average_period_1, //移动平均周期1
                controller: controllerAvgPeriod1,
                inputFormatter: [
                  MSXNumberTextInputFormatter(maxValue: '999', decimalDigits: 0),
                ]),
            rowTitleInput(
                context: context,
                title: context.l10n().moving_average_period_2, //移动平均周期2
                controller: controllerAvgPeriod2,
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
            leftRightTitle(
                context, context.l10n().index_line, context.l10n().color),
            const SizedBox(height: 6),
            titleColorSelect(context, 'K', _key[0], kdjData?.kColor,
                onChanged: (value) {
              value?.let((self) {
                setState(() {
                  kdjData?.kColor = value;
                });
              });
            }),
            titleColorSelect(context, 'D', _key[1], kdjData?.dColor,
                onChanged: (value) {
              value?.let((self) {
                setState(() {
                  kdjData?.dColor = value;
                });
              });
            }),
            titleColorSelect(context, 'J', _key[2], kdjData?.jColor,
                onChanged: (value) {
              value?.let((self) {
                setState(() {
                  kdjData?.jColor = value;
                });
              });
            }),
          ],
        ));
  }
}
