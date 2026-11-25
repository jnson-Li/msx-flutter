import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_params.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXSelectColorDialogWidget extends StatelessWidget {
  final List<MSXProxyData> listData;
  final int selectColor;
  final ValueChanged<int?> onChanged;

  const MSXSelectColorDialogWidget(
      {super.key,
      required this.selectColor,
      required this.listData,
      required this.onChanged});

  @override
  Widget build(BuildContext context) {
    var isDark = MSXAppInfoManager().appInfo?.themeMode == "dark";
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
          boxShadow: _getShadowList(context),
          borderRadius: BorderRadius.circular(3),
          color: isDark
              ? context.cvColors().bgIconBg
              : context.cvColors().bgFirst),
      child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              //设置列数
              crossAxisCount: 5,
              childAspectRatio: 1,
              //设置横向间距
              crossAxisSpacing: 10,
              //设置主轴间距
              mainAxisSpacing: 10),
          itemCount: listData.length,
          itemBuilder: (context, index) {
            return Stack(children: [
              Positioned(
                right: 4,
                top: 3,
                child: InkWell(
                  onTap: () {
                    onChanged.call(listData[index].color);
                    Navigator.of(context).pop();
                  },
                  child: Container(
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        border: Border.all(
                            color: selectColor == listData[index].color
                                ? context.cvColors().main
                                : context.cvColors().blackWhiteA8,
                            width: 1)),
                    padding: const EdgeInsets.all(6),
                    child: Container(
                      width: 14,
                      height: 14,
                      color: Color(listData[index].color),
                    ),
                  ),
                ),
              ),
              Positioned(
                  right: 0,
                  top: 0,
                  child: Offstage(
                    offstage: selectColor != listData[index].color,
                    child: SvgPicture.asset(
                      MsximageAsset.assetSvgMsxIconsColorSelectIcon,
                      width: 10,
                      height: 10,
                    ),
                  )),
            ]);
          },
      ),
    );
  }

  List<BoxShadow> _getShadowList(BuildContext context) {
    return [
      BoxShadow(
          color: context.cvColors().blackShadow,
          offset: const Offset(-2, 0),
          blurRadius: 1,
          spreadRadius: 0.0),
      BoxShadow(
          color: context.cvColors().blackShadow,
          offset: const Offset(0, -2),
          blurRadius: 1,
          spreadRadius: 0.0),
      BoxShadow(
          color: context.cvColors().blackShadow,
          offset: const Offset(0, 2),
          blurRadius: 1,
          spreadRadius: 0.0),
      BoxShadow(
          color: context.cvColors().blackShadow,
          offset: const Offset(2, 0),
          blurRadius: 1,
          spreadRadius: 0.0),
    ];
  }
}
