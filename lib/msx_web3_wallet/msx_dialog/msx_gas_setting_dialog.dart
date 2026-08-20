import 'dart:io';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_gas_fee.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_iterable_ext.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_widget_ext.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_decimal_text_input_formatter.dart';
import 'package:go_router/go_router.dart';
import 'package:web3dart/web3dart.dart';
import 'package:msx/generated/jc_assets.dart';

typedef CallBack = Function();

Future<T?> showGasSetting<T>(BuildContext context, CallBack callBack,
    {required List<MSXEvmFeeConfig> feeConfig, MSXFeeType? selectedType = MSXFeeType.mid}) {
  return showModalBottomSheet<T>(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
      builder: (context) {
        return MSXGasSetting(
          title: context.l10n().web3_gasfee_set,
          callBack: callBack,
          feeConfig: feeConfig,
          selectedType: selectedType,
        );
      });
}

// ignore: must_be_immutable
class MSXGasSetting extends StatefulWidget {
  CallBack callBack;
  String title;
  List<MSXEvmFeeConfig> feeConfig;
  MSXFeeType? selectedType;
  MSXGasSetting(
      {super.key,
      required this.title,
      required this.callBack,
      required this.feeConfig,
      this.selectedType = MSXFeeType.mid});

  @override
  State<StatefulWidget> createState() {
    return MSX_GasSettingState();
  }
}

class MSX_GasSettingState extends State<MSXGasSetting> {
  List<dynamic>? searchCrypto;
  bool showCusSet = false;
  TextEditingController controller = TextEditingController();
  late MSXEvmFeeConfig customFee;
  String? errorMsg;
  bool enabled = true;

  @override
  void initState() {
    customFee = widget.feeConfig.firstWhereOr((it) => it.feeType == widget.selectedType) ?? widget.feeConfig[0];
    controller.text = customFee.uiGasPriceGWeiAmount;
    controller.addListener(() {
      if (controller.text.isEmpty || Decimal.parse(controller.text).toDouble() <= 0) {
        setState(() {
          errorMsg = context.l10n().web3_gassfee_input_error;
          enabled = false;
        });
        return;
      }
      BigInt gasPriceAmount = (Decimal.parse(controller.text) * Decimal.ten.pow(9).toDecimal()).toBigInt();
      setState(() {
        errorMsg = "";
        enabled = true;
        customFee = customFee.copyWith(feeType: MSXFeeType.custom);
        customFee.gasPrice = gasPriceAmount;
      });
    });
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: SizedBox(
              height: 16.0,
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
              ),
            ),
          ),
          SizedBox(
            height: 48,
            child: Center(
              child: Text(
                widget.title,
                style: context
                    .font16()
                    .copyWith(color: context.cvColors().textFirst, fontWeight: FontWeight.w500),
              ),
            ),
          ),
          SizedBox(
            height: 16,
          ),
          Text(
            context.l10n().web3_gasfee_set_title,
            style: context
                .font12()
                .copyWith(color: context.cvColors().textSecond, fontWeight: MSXFontWeightXT.w500),
          ),
          SizedBox(
            height: 8,
          ),
          ...getSettings(),
          SizedBox(
            height: 20,
          ),
          InkWell(
            onTap: () {
              setState(() {
                if (showCusSet) {
                  showCusSet = false;
                } else {
                  showCusSet = true;
                }
              });
            },
            child: SizedBox(
              height: 44.0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Text(context.l10n().web3_gasfee_set_custom),
                  SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxWeb3IcWeb3TradeGasArrowDown))
                ],
              ),
            ),
          ),
          SizedBox(
            height: 8,
          ),
          Visibility(
            visible: showCusSet,
            child: _cusPriceWidget(context, controller),
          ),
          Container(
            height: 48,
            width: double.infinity,
            decoration: BoxDecoration(color: enabled ? context.cvColors().main:context.cvColors().buttonDisabledColor, borderRadius: BorderRadius.circular(1000)),
            child: Center(
              child: Text(
                context.l10n().confirm,
                style: context.font15().copyWith(color: context.cvColors().white),
              ),
            ),
          ).onTap(() {
            if (enabled) {
              context.pop(customFee);
            }
          })
        ],
      ).intoPadding(padding: EdgeInsets.only(left: 20.0, right: 20.0, bottom: Platform.isAndroid ? MediaQuery.of(context).viewInsets.bottom + 20 : MediaQuery.of(context).viewInsets.bottom + 32)),
    ).onTap(() {
      FocusScopeNode currentFocus = FocusScope.of(context);
      if (!currentFocus.hasPrimaryFocus && currentFocus.focusedChild != null) {
        FocusManager.instance.primaryFocus?.unfocus();
      }
    });
  }

  /**
   * 自定义价格
   */
  Widget _cusPriceWidget(BuildContext context, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n().web3_gassfee_set_custom_price,
          style: context.font13().copyWith(fontWeight: MSXFontWeightXT.w500),
        ),
        SizedBox(
          height: 8,
        ),
        Container(
          padding: EdgeInsets.only(left: 16, top: 14, bottom: 14, right: 16),
          height: 48,
          decoration:
              BoxDecoration(color: context.cvColors().bgSecond, borderRadius: BorderRadius.circular(12.0)),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  style: context.font14().copyWith(fontWeight: MSXFontWeightXT.w500),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  textAlign: TextAlign.start,
                  inputFormatters: [MSXWeb3DecimalTextInputFormatter()],
                  controller: controller,
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    isCollapsed: true,
                    hintText: context.l10n().web3_gassfee_input_hint,
                    hintStyle: context.font14().copyWith(
                          color: context.cvColors().textDisable,
                          fontWeight: MSXFontWeightXT.w500,
                        ),
                  ),
                ),
              ),
              Text(
                'GWEI',
                style: context
                    .font14()
                    .copyWith(color: context.cvColors().textDisable, fontWeight: MSXFontWeightXT.w500),
              )
            ],
          ),
        ),
        Visibility(
            visible: errorMsg?.isNotEmpty == true,
            child: Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text(
                errorMsg ?? "",
                style: context.font12().copyWith(color: context.cvColors().negative),
              ),
            )),
        SizedBox(
          height: 32,
        )
      ],
    );
  }

  List<Widget> getSettings() {
    return widget.feeConfig.map((c) {
      return getWidget(c, isSelect: widget.selectedType == c.feeType);
    }).toList();
  }

  Widget getWidget(MSXEvmFeeConfig config, {bool isSelect = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: InkWell(
        onTap: () {
          widget.callBack();
          context.pop(config);
        },
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: isSelect ? context.cvColors().textFirst : context.cvColors().divideSecondLine, // 边框颜色
              width: isSelect ? 2.0 : 1.0, // 边框宽度
            ),
            borderRadius: const BorderRadius.all(Radius.circular(8)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      config.uiSpeedTitle,
                      style: context.font14().copyWith(fontWeight: MSXFontWeightXT.w500),
                    ),
                    SizedBox(
                      height: 4,
                    ),
                    Text(
                      '${config.uiGasPriceGWeiAmount} GWei',
                      style: context
                          .font12()
                          .copyWith(color: context.cvColors().textDisable, fontWeight: MSXFontWeightXT.w500),
                    ),
                  ],
                ).intoPadding(padding: const EdgeInsets.only(left: 16, top: 12, right: 16, bottom: 12)),
              ),
              Text(
                '-${config.uiFeeEtherAmount}${config.uiSymbol}',
                style: context.font14().copyWith(fontWeight: MSXFontWeightXT.w500),
              ).intoPadding(padding: const EdgeInsets.only(left: 0, top: 0, right: 16, bottom: 0))
            ],
          ),
        ),
      ),
    );
  }
}
