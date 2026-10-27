import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_pay/msx_widget/msx_cexpay_unit_amount_widget.dart';
import 'package:msx/msx_pay/msx_widgets/msx_commonSafeAreaPadding/msx_cexpay_common_safe_area_padding.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_pay/msx_widgets/msx_keyboard/msx_cexpay_custom_numeric_keyword.dart';
import 'package:msx/msx_pay/msx_pay/msx_tool/msx_price_calculator_tool.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_dialog/msx_cexpay_selected_currency_dialog.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_pay_home_controller.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_asset_overview_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_receive/msx_pay_qr_controller.dart';

class MSXPayQrSettingReceivePage extends StatefulWidget {
  final MSXUserInfoModel? userInfo;

  const MSXPayQrSettingReceivePage({Key? key, this.userInfo}) : super(key: key);

  @override
  State<MSXPayQrSettingReceivePage> createState() => MSX_JuPayQrSettingReceivePageState();
}

class MSX_JuPayQrSettingReceivePageState extends State<MSXPayQrSettingReceivePage> {
  bool _enableNextStep = false;
  String _amount = '';
  String _convertCoin = '';
  final payHomeController = Get.find<MSXPayHomeController>();
  final controller = Get.find<MSXPayQrController>();
  final TextEditingController _controller = TextEditingController();
  MSXPayAssetItemModel? _currentAsset;
  int _decimalPlace = 4;

  initState() {
    _currentAsset = controller.defaultQrReceviedAsset;
    if (controller.receiveAmount.value.isNotEmpty) {
      controller.receiveAmount = ''.obs;
      controller.isNeedRefreshQR = true;
    }
    super.initState();
  }

  dispose() {
    super.dispose();
  }

  void _handleInputTextChanged(String val) {
    final result = _isValidAmount(val, _decimalPlace);
    _amount = result ? val : '';
    final tmpConvertAmount = MSXPriceCalculatorTool.converCoin2CurrencyCoin(_amount,
        coin: _currentAsset?.currency ?? 'usdt');
    _convertCoin = tmpConvertAmount ?? '';
    if (result != _enableNextStep) {
      _enableNextStep = result;
    }
    if (_enableNextStep) {
      _enableNextStep = !_amount.endsWith('.');
    }
    if (val.isEmpty) _convertCoin = '';
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    return Scaffold(
        appBar: MSXJCAppBar(
          title: context.l10n().jupay_set_payment_info,
        ),
        body: MSXPayCommonSafeAreaPadding(
          isSupportIOSBottomPadding: true,
          notLeftAndRightPadding: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      MSXPayUnitAmountWidget(
                        width: screenWidth - 32,
                        controller: _controller,
                        decimalPlace: _decimalPlace,
                        onChanged: (val) {
                          _handleInputTextChanged(val);
                        },
                        hintText: '0',
                        unitText: _currentAsset?.currency?.toUpperCase() ?? '',
                      ),
                      Align(
                        alignment: Alignment.center,
                        child: Text('${_convertCoin.isEmpty ? '' : '≈ ${_convertCoin}'}',
                            // 可以动态换算
                            style: context.cvColors().textThird.s14W400),
                      ),
                    ]),
                  ),
                ),
              ),
              // 币种显示
              // const Spacer(),
              InkWell(
                onTap: () {
                  juPayShowSelectedCurrency(
                      context,
                      payHomeController.assetOverviewModel?.assets ?? [],
                      controller.defaultQrReceviedAsset, (item) {
                    Navigator.pop(context);
                    if (_currentAsset?.currency?.toUpperCase() != item.currency?.toUpperCase()) {
                      controller.defaultQrReceviedAsset = item;
                      controller.isNeedRefreshQR = true;
                      setState(() {
                        _currentAsset = item;
                        _decimalPlace = _currentAsset?.currency?.toLowerCase() == 'btc' ? 8 : 4;
                      });
                      _handleInputTextChanged(_controller.text);
                    }
                  });
                },
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(color: context.cvColors().borderSubtle, width: 1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      // 左侧图标
                      Center(
                        child: SizedBox(
                          child: MSXJCNetWorkImage(
                              _currentAsset?.currencyConfig?.logo ?? ''), // 替换为你的 USDT 图标路径
                          width: 32,
                          height: 32,
                        ),
                      ),
                      const SizedBox(width: 12),
                      // 中间标题和副标题
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${_currentAsset?.currencyConfig?.displayName ?? _currentAsset?.currency?.toUpperCase() ?? ''}',
                              style: context.cvColors().textFirst.s14W500,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${_currentAsset?.currencyConfig?.fullName ?? ''}',
                              style: context.cvColors().textThird.s12W400,
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: SvgPicture.asset(
                          context.asset(MsximageAsset.assetSvgMsxJupayRightArrow20x20WithPadding,
                              noDark: true),
                          width: 20,
                          height: 20,
                          colorFilter:
                              ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcIn),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(
                height: 12,
              ),
              Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: MSXCommonButton(context.l10n().confirm,
                      enableTextColor: context.cvColors().white,
                      height: 52,
                      enableBackgroundColor: context.cvColors().main,
                      enable: _enableNextStep, onTap: () async {
                    if (_enableNextStep) {
                      controller.receiveAmount.value = _amount;
                      final value = _amount.replaceAll(',', '');
                      MSXLoading.show();
                      final result = await controller.refreshReceivePaymentQR(
                          receiveAmount: value,
                          receiveCurrency: controller.defaultQrReceviedAsset?.currency ?? 'USDT');
                      MSXLoading.dismiss();
                      if (result == true) {
                        context.pop();
                      }
                    }
                  })),
              const SizedBox(
                height: 12,
              ),
              MSXPayCustomNumericKeyword(
                _controller,
              ),
            ],
          ),
        ));
  }
}

bool _isValidAmount(String val, int decimalPlace) {
  if (val.trim().isEmpty) return false;

  // 去除千分位的逗号
  final raw = val.replaceAll(',', '');

  // 是否是有效数字（正数或小数）
  final number = double.tryParse(raw);
  if (number == null || number <= 0) return false;

  // 检查小数部分是否超过 4 位
  final parts = raw.split('.');
  if (parts.length > 1 && parts[1].length > decimalPlace) return false;

  return true;
}
