import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_trade_model.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCFuturesSysTipsWidget extends StatefulWidget {
  const MSXJCFuturesSysTipsWidget({super.key, this.tipsData});

  final MSXMaintenanceTips? tipsData;

  @override
  State<MSXJCFuturesSysTipsWidget> createState() => MSXJCFuturesSysTipsWidgetState();
}

class MSXJCFuturesSysTipsWidgetState extends State<MSXJCFuturesSysTipsWidget> {
  //维护提示是否显示，默认显示，不显示需要用户手动关闭
  bool isMainTipsShow = true;

  @override
  Widget build(BuildContext context) {
    return _getMainTipsWarning(context);
  }

  //维护提示组件
  Widget _getMainTipsWarning(BuildContext context) {
    return Offstage(
        offstage: false,
        child: Container(
          margin: const EdgeInsets.only(left: 16, right: 16, top: 10),
          padding: const EdgeInsets.fromLTRB(20, 10, 0, 10),
          decoration: BoxDecoration(
              color: context.cvColors().orangeA10,
              borderRadius: BorderRadius.circular(8)),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                  child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Offstage(
                    offstage: widget.tipsData?.title.isNullOrEmpty == true,
                    child: Text(
                      widget.tipsData?.title ?? "",
                      style: context.font12().copyWith(
                            color: context.cvColors().orange,
                            fontWeight: MSXFontWeightXT.medium,
                          ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Offstage(
                      offstage: widget.tipsData?.title.isNullOrEmpty == true,
                      child: Text(
                        widget.tipsData?.content ?? "",
                        style: context
                            .font12()
                            .copyWith(color: context.cvColors().orange),
                      ))
                ],
              )),
              InkWell(
                onTap: () {
                  setState(() {
                    isMainTipsShow = false;
                  });
                },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                  child: Image.asset(
                    width: 16,
                    height: 16,
                    context.asset(MsximageAsset.assetWebpMsxIconsSearchCleanIcon),
                  ),
                ),
              )
            ],
          ),
        ));
  }
}
