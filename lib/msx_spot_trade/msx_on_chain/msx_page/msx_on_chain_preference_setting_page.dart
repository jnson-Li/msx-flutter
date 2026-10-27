import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_spot_trade/msx_data/msx_on_chain_pres.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_layout_bottom_sheet.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/generated/jc_assets.dart';

/// 链上交易偏好设置页面
class MSXOnChainPreferenceSettingPage extends StatefulWidget {
  const MSXOnChainPreferenceSettingPage({super.key});

  @override
  State<StatefulWidget> createState() => MSXOnChainPreferenceSettingPageState();
}

class MSXOnChainPreferenceSettingPageState
    extends State<MSXOnChainPreferenceSettingPage> {
  late bool limitOrderPopup;
  late bool marketOrderPopup;
  late String onChainTradeLayout;

  @override
  void initState() {
    super.initState();
    MSXOnchainTradePrefs.getLimitOrderPopup().then((value) {
      setState(() {
        limitOrderPopup = value;
      });
    });
    MSXOnchainTradePrefs.getMarketOrderPopup().then((value) {
      setState(() {
        marketOrderPopup = value;
      });
    });
    MSXOnchainTradePrefs.getOnChainOrderLayout().then((value) {
      setState(() {
        onChainTradeLayout = value;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return _getBody();
  }

  Widget _getBody() {
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().futures_preferences),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(
                  height: 13,
                ),
                Text(
                  context.l10n().jc_order_confirmation, //下单确认
                  style: context
                      .font16()
                      .copyWith(fontWeight: MSXFontWeightXT.medium2),
                ),
                const SizedBox(
                  height: 4,
                ),
                Text(
                  context.l10n().order_confirmation_tips,
                  style: context.font12().copyWith(fontWeight: FontWeight.w400),
                ),
                const SizedBox(
                  height: 10,
                ),
                // SizedBox(
                //   height: 48,
                //   child: Row(
                //     children: [
                //       Expanded(
                //         child: Text(
                //           context.l10n().limit_order,
                //           style: context.font16().copyWith(height: 1),
                //         ),
                //       ),
                //       MSXJCToggle(
                //           onChanged: (value) {
                //             if (value != null) {
                //               MSXOnchainTradePrefs.setLimitOrderPopup(value);
                //               setState(() {
                //                 limitOrderPopup = value;
                //               });
                //             }
                //           },
                //           value: limitOrderPopup)
                //     ],
                //   ),
                // ),
                SizedBox(
                  height: 48,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.l10n().market_order,
                          style: context.font16().copyWith(height: 1),
                        ),
                      ),
                      MSXJCToggle(
                          onChanged: (value) {
                            if (value != null) {
                              MSXOnchainTradePrefs.setMarketOrderPopup(value);
                              setState(() {
                                marketOrderPopup = value;
                              });
                            }
                          },
                          value: marketOrderPopup)
                    ],
                  ),
                ),
              ],
            ),
          ),
          const MSXCommonDividerLine(),
          const SizedBox(height: 10),
          InkWell(
            onTap: () {
              showSpotOrderLayoutBottomSheet(
                      context: context, defaultSelectString: onChainTradeLayout)
                  .then((value) {
                if (value == null) {
                  return;
                }
                if (value['indexString'] != null) {
                  setState(() {
                    onChainTradeLayout = value['indexString'];
                  });
                  MSXOnchainTradePrefs.setOnChainOrderLayout(value['indexString']);
                }
              });
            },
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    context.l10n().jc_order_layout_title, //下单布局
                    style: context.font16().copyWith(height: 1),
                  ),
                  Expanded(
                      child: Text(
                    onChainTradeLayout == 'left'
                        ? context.l10n().jc_order_layout_left
                        : context.l10n().jc_order_layout_right,
                    textAlign: TextAlign.end,
                    style: context.font14().copyWith(
                        fontWeight: FontWeight.w400,
                        color: context.cvColors().textSecond,
                        height: 1),
                  )),
                  Container(
                    width: 8,
                    height: 12,
                    margin: const EdgeInsets.only(left: 10),
                    child: SvgPicture.asset(
                      context.asset(MsximageAsset.assetSvgMsxIconsRightArrowIcon, noDark: true),
                      width: 8,
                      height: 12,
                      colorFilter: ColorFilter.mode(
                          context.cvColors().blackWhiteA20, BlendMode.srcATop),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
