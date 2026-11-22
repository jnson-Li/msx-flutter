import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:msx/msx_apis/msx_k_line/msx_kline_settings_local_repository.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_params.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_indicator_settings_scaffold.dart';

import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_prefs.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_common_widget.dart';

///OBV的设置页面
class MSXObvPage extends ConsumerStatefulWidget {
  const MSXObvPage({super.key});

  @override
  ConsumerState<MSXObvPage> createState() {
    return MSX_ObvPageState();
  }
}

class MSX_ObvPageState extends ConsumerState<MSXObvPage> {
  MSXObvData? obvData; //obv的数据类

  final GlobalKey _key = GlobalKey(); //用于获取颜色选择弹窗的位置之用

  @override
  void initState() {
    super.initState();
    MSXKlineIndicatorPrefs.getObv().then((value) {
      setState(() {
        obvData = value;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return MSXIndicatorSettingsScaffold(
      title: 'OBV',
      body: _bollSettingWidget(),
      onReset: () {
        setState(() {
          obvData = MSXDefaultKlineData.getDefaultObvData();
        });
        FocusScope.of(context).unfocus();
      },
      onSave: () {
        obvData?.let((self) => ref
            .read(klineIndicatorParamsProvider.notifier)
            .updateObv(self));
      },
    );
  }

  //boll的主设置页面
  Widget _bollSettingWidget() {
    return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 3, 16, 16),
        child: Column(
          children: [
            leftRightTitle(
                context, context.l10n().index_line, context.l10n().color),
            const SizedBox(height: 6),
            titleColorSelect(context, 'OBV', _key, obvData?.obvColor,
                onChanged: (value) {
              value?.let((self) {
                setState(() {
                  obvData?.obvColor = value;
                });
              });
            }),
          ],
        ));
  }
}
