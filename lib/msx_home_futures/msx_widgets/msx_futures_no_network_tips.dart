import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCFuturesNoNetworkTipsWidget extends StatefulWidget {
  const MSXJCFuturesNoNetworkTipsWidget({super.key});

  @override
  State<MSXJCFuturesNoNetworkTipsWidget> createState() =>
      MSXJCFuturesNoNetworkTipsWidgetState();
}

class MSXJCFuturesNoNetworkTipsWidgetState
    extends State<MSXJCFuturesNoNetworkTipsWidget> {
  @override
  Widget build(BuildContext context) {
    return _getMainTipsWarning(context);
  }

  //维护提示组件
  Widget _getMainTipsWarning(BuildContext context) {
    return Container(
      alignment: Alignment.centerLeft,
      margin: const EdgeInsets.only(left: 16, right: 16, top: 10),
      padding: const EdgeInsets.only(left: 10, top: 4, bottom: 4),
      decoration: BoxDecoration(
        color: context.cvColors().orangeA10,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Image.asset(
              width: 16,
              height: 16,
              context.asset(MsximageAsset.assetPngMsxSpotAlertIcon, noDark: true)),
          const SizedBox(
            width: 6,
          ),
          Container(
            height: 26,
            alignment: Alignment.centerLeft,
            child: Text(
              context.l10n().futures_contract_error,
              style: context.cvColors().orange.s12W400,
            ),
          ),
        ],
      ),
    );
  }
}
