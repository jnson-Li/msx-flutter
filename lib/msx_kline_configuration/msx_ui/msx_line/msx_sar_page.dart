import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:msx/msx_apis/msx_k_line/msx_kline_settings_local_repository.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_params.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_indicator_settings_scaffold.dart';

import 'package:msx/msx_common/msx_text-input-formatter/msx_formatter.dart';
import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_prefs.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_common_widget.dart';

///sar 的设置页面
class MSXSarPage extends ConsumerStatefulWidget {
  const MSXSarPage({super.key});

  @override
  ConsumerState<MSXSarPage> createState() {
    return MSX_SarPageState();
  }
}

class MSX_SarPageState extends ConsumerState<MSXSarPage> {
  MSXSarData? sarData; //sar的数据类

  var controllerStart = TextEditingController();
  var controllerMax = TextEditingController();
  final GlobalKey _key = GlobalKey(); //用于获取颜色选择弹窗的位置之用

  @override
  void initState() {
    super.initState();
    MSXKlineIndicatorPrefs.getSar().then((value) {
      setState(() {
        sarData = value;
      });
      sarData?.startValue?.toString().let((self) {
        controllerStart.text = self;
      });
      sarData?.maxValue?.toString().let((self) {
        controllerMax.text = self;
      });

      controllerStart.addListener(() {
        sarData?.startValue = double.parse(controllerStart.text.toString());
      });
      controllerMax.addListener(() {
        sarData?.maxValue = double.parse(controllerMax.text.toString());
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return MSXIndicatorSettingsScaffold(
      title: 'SAR',
      body: _bollSettingWidget(),
      onReset: () {
        setState(() {
          sarData = MSXDefaultKlineData.getDefaultSarData();
        });
        sarData?.startValue
            ?.toString()
            .let((self) => controllerStart.text = self);
        sarData?.maxValue
            ?.toString()
            .let((self) => controllerMax.text = self);
        FocusScope.of(context).unfocus();
      },
      onSave: () {
        var sar = sarData;
        var defaultSar = MSXDefaultKlineData.getDefaultSarData();
        sar?.startValue ??= defaultSar.startValue;
        sar?.maxValue ??= defaultSar.maxValue;
        sar?.let((self) => ref
            .read(klineIndicatorParamsProvider.notifier)
            .updateSar(self));
      },
    );
  }

  //boll的主设置页面
  Widget _bollSettingWidget() {
    return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 3, 16, 16),
        child: Column(
          children: [
            rowTitleInput(
                context: context,
                title: context.l10n().start,//开始
                controller: controllerStart,
                inputFormatter: [
                  MSXNumberTextInputFormatter(maxValue: '1'),
                ]),
            rowTitleInput(
                context: context,
                title:  context.l10n().maximum,//最大
                controller: controllerMax,
                inputFormatter: [
                  MSXNumberTextInputFormatter(
                      maxValue: '1'),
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
            titleColorSelect(context, 'SAR', _key, sarData?.sarColor,
                onChanged: (value) {
              value?.let((self) {
                setState(() {
                  sarData?.sarColor = value;
                });
              });
            }),
          ],
        ));
  }
}
