import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_2fa/msx_widget/msx_pinput_example.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_widgets/msx_keyboard/msx_cexpay_custom_numeric_keyword.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_pay/msx_widgets/msx_keyboard/msx_cexpay_three_dots_loader.dart';
import 'package:msx/msx_pay/msx_widgets/msx_keyboard/msx_pinput_pwd_widget.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_common/msx_cexpay_commons.dart';

typedef PaymentCalBack = Function(dynamic model);

Future showPayPassword(BuildContext context,
    GlobalKey<MSXPayPasswordState> payPasswordkey, PaymentCalBack callBack) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom, // 监听键盘高度
          ),
          child: MSXPayPassword(
              key: payPasswordkey,
              title: context.l10n().msx_pay_pelease_pay_password,
              callBack: callBack),
        );
      });
}

class MSXPayPassword extends StatefulWidget {
  PaymentCalBack callBack;
  String title;

  MSXPayPassword({super.key, required this.title, required this.callBack});

  @override
  State<StatefulWidget> createState() {
    return MSXPayPasswordState();
  }
}

class MSXPayPasswordState extends State<MSXPayPassword> {
  String _code = '';
  final _myVerificationCode = GlobalKey<MSXPinputExampleState>();

  String? errorMsg;
  Color? inputErrorBgColor;
  TextEditingController? pinController;
  bool isPaymenting = false;

  @override
  void initState() {
    pinController = TextEditingController();
    _code = '';
    super.initState();
  }

  @override
  void dispose() {
    pinController?.dispose();
    super.dispose();
  }

  void showErrorMsg(String msg) {
    setState(() {
      isPaymenting=false;
      errorMsg = msg;
      inputErrorBgColor = context.cvColors().red;
    });
  }

  void hideErrorMsg() {
    setState(() {
      errorMsg = null;
      inputErrorBgColor = null;
    });
  }

  void closePayDialog() {
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: errorMsg.isNotNullOrEmpty ? 448 : 412,
      child: isPaymenting ? _buildMSXPayLoading() : _buildPayWidget(),
    );
  }

  void _handleKeyPress(String key) {
    setState(() {
      if (_code.length == 6) {
        _handlePinResult();
      }
    });
  }

  void inputCompleted(value) {
    _code = value;
    setState(() {
      isPaymenting = true;
    });
  }

  void inputChanged(value) {
    setState(() {
      _code = value;
      if (_code.length < 6) {
        inputErrorBgColor = null;
        errorMsg = null;
        isPaymenting = false;
      }
    });
  }

  ///支付页面
  Widget _buildPayWidget() {
    return Column(
      children: [
        SizedBox(
          height: 16.0,
          child: SvgPicture.asset(
            context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
          ),
        ),
        Container(
          height: MSXUIConstants.px_48,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.only(left: MSXUIConstants.commonPageMarginPro),
          child:
              Text(widget.title, style: context.cvColors().textFirst.s18W500),
        ),
        _buildCodeTextField(),
        MSXPayCustomNumericKeyword(pinController,keyboardType:JYPAY_KEYBOARD_PASSWORD,onChanged: _handleKeyPress)
      ],
    );
  }

  void _handlePinResult() {
    widget.callBack.call(_code);
  }

  Widget _buildCodeTextField() {
    return SizedBox(
      height: errorMsg.isNotNullOrEmpty ? 136 : 100,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FractionallySizedBox(
            widthFactor: 1,
            alignment: Alignment.center,
            child: MSXPinputPwdWidget(
              pinController,
              key: _myVerificationCode,
              onCompleted: inputCompleted,
              onChanage: inputChanged,
              obscureText: true,
              borderColor: inputErrorBgColor,
            ),
          ),
          Visibility(
              visible: errorMsg.isNotNullOrEmpty,
              child: Padding(
                padding: const EdgeInsets.only(top: 12.0),
                child: Text(
                  errorMsg ?? '',
                  style: context.cvColors().red.s12W400,
                ),
              ))
        ],
      ).intoPadding( padding: const EdgeInsets.only(left: MSXUIConstants.commonPageMarginPro,right: MSXUIConstants.commonPageMarginPro)),
    );
  }

  ///jupay支付中效果
  Widget _buildMSXPayLoading() {
    bool isDark = MSXAppInfoManager().appInfo?.themeMode == "dark";
    return Column(
      children: [
        SizedBox(
          height: 16.0,
          child: SvgPicture.asset(
            context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
          ),
        ),
        Container(
          height: MSXUIConstants.px_48,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.only(left: MSXUIConstants.commonPageMarginPro),
          child:
          Text(context.l10n().msx_pay_processing_payment, style: context.cvColors().textFirst.s18W500),
        ),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Image.asset(
              //   isDark?MsximageAsset.assetPngMsxJupayPaymentLogoDark:MsximageAsset.assetPngMsxJupayPaymentLogo,
              //   width: 99,
              //   height: 22,
              // ),
              SizedBox(
                height: 40,
              ),
              MSXPayThreeDotsLoader()
            ],
          ),
        )
      ],
    );
  }
}
