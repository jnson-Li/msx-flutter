import 'package:flutter/gestures.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_untils/msx_zendesk_helper.dart';

import 'package:msx/msx_common/msx_request/msx_biz_error.dart';

class MSXOpenFuturesAccountDialog extends StatefulWidget {
  const MSXOpenFuturesAccountDialog({
    super.key,
    required this.coinType,
    required this.needAuthCode,
    this.needReadRiskBook,
    this.onTapOpen,
  });
  final MSXKlineMarketType coinType;
  final bool? needAuthCode;
  final bool? needReadRiskBook;
  final GestureTapCallback? onTapOpen;

  @override
  State<MSXOpenFuturesAccountDialog> createState() =>
      MSX_JcOpenFuturesAccountDialogState();
}

class MSX_JcOpenFuturesAccountDialogState
    extends State<MSXOpenFuturesAccountDialog> {
  final _debounceInputTextTag = "_debounceInputTextTag";
  final _codeController = TextEditingController();
  // 是否显示错误文本
  bool _isShowError = false;
  // 是否可以点击开通合约
  bool _isEnableOpen = false;

  MSXFuturesRepository get _apiServer {
    return MSXFuturesRepository(
        type: widget.coinType.isDemoFutures()
            ? MSXKlineMarketType.simUType
            : MSXKlineMarketType.uType);
  }

  @override
  void initState() {
    super.initState();
    if (widget.needAuthCode != true) {
      _isEnableOpen = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return _body();
  }

  Widget _body() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 20),
          width: double.infinity,
          // color: Colors.red.shade100,
          child: SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxFuturesOpenBg)),
        ),
        const SizedBox(height: 16),
        Center(
          child: Text(
            context.l10n().open_futures_account,
            style: context.cvColors().textFirst.s18W600,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          alignment: Alignment.center,
          child: Text(
            context.l10n().open_futures_account_tip,
            style: context.cvColors().textFirst.s14W500,
          ),
        ),
        const SizedBox(height: 40),
        Visibility(
          visible: widget.needAuthCode ?? false,
          child: Container(
            margin: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _inputWidget(),
                if (_isShowError) const SizedBox(height: 8),
                if (_isShowError)
                  Text(
                    context.l10n().invalid_params_recommend_code,
                    style: context
                        .h4()
                        .copyWith(color: context.cvColors().textIconBrandRed),
                  ),
              ],
            ),
          ),
        ),
        Text.rich(
          style: TextStyle(
            color: context.cvColors().textFirst,
            fontSize: MSXUIConstants.textSize12,
            fontWeight: FontWeight.w400,
            // height: 17 / 12,
          ),
          TextSpan(
            children: [
              TextSpan(
                  text: context.l10n().open_futures_read_and_agree,
                  style: context.cvColors().textSecond.s12W400),
              const TextSpan(text: " "),
              TextSpan(
                text: context.l10n().recharge_contract_rulue_content,
                style: context.cvColors().main.s12W400,
                recognizer: TapGestureRecognizer()
                  ..onTap = () {
                    final url = MSXZendeskHelper.getZendeskPathUrlWith(
                        MSXZendeskHelper.contractOpenAgreement);
                    pushToWebView(url: url);
                  },
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        MSXCommonButton(
          context.l10n().jc_sure,
          enable: _isEnableOpen,
          enableBackgroundColor:context.cvColors().main,
          enableTextColor: context.cvColors().black,
          height: 40,
          onTap: () {
            if (!_isEnableOpen) {
              return;
            }
            _onTapOpenFutures();
          },
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _inputWidget() {
    final border = OutlineInputBorder(
        borderSide:
            BorderSide(color: context.cvColors().blackWhiteA8, width: 1));
    return SizedBox(
      height: 44,
      child: TextField(
        controller: _codeController,
        // keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textAlignVertical: TextAlignVertical.center,
        maxLines: 1,
        keyboardType: TextInputType.emailAddress,
        // inputFormatters: [
        //   LengthLimitingTextInputFormatter(10),
        // ],
        decoration: InputDecoration(
          contentPadding:
              const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          counterText: "",
          hintText: context.l10n().open_account_code,
          hintStyle:
              context.font16().copyWith(color: context.cvColors().textPrompt),
          border: border,
          enabledBorder: border,
          focusedBorder: border,
          disabledBorder: border,
          suffixIconConstraints: const BoxConstraints(maxHeight: 20),
          prefixIconConstraints: const BoxConstraints(maxHeight: 20),
        ),
        onChanged: (value) {
          _inputTextChanged(value);
        },
      ),
    );
  }

  void _inputTextChanged(String text) {
    if (_isShowError == true) {
      setState(() {
        _isShowError = false;
      });
    }
    EasyDebounce.debounce(
        _debounceInputTextTag, const Duration(milliseconds: 300), () {
      setState(() {
        _isEnableOpen = text.isNotEmpty;
      });
    });
  }

  void _onTapOpenFutures() {
    // 点击了开通合约
    _apiServer
        .openFutures(
            recommendCode: _codeController.text,
            apiErrorHandler: (error) => true)
        .then((value) {
      if (value == true) {
        if (widget.needReadRiskBook == true) {
          _fetchReadRiskbook();
          return;
        }
        widget.coinType.setIsOpenFuture(true);
        kGlobalRef
            .read(isNewUserOpenFuturesProvider.notifier)
            .update((state) => true);
        XCMToast.success(context.l10n().jc_open_futures_success);
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      } else {
        XCMToast.error(context.l10n().jc_open_futures_fail);
      }
    }).onError((error, stackTrace) {
      if (error is MSXJCBizError && error.mc == 'user_is_not_whiteList') {
        XCMToast.error(context.l10n().contract_commissioning_error_message);
        return;
      }
      setState(() {
        _isShowError = true;
      });
    });
  }

  void _fetchReadRiskbook() {
    _apiServer.readRiskBook().then((value) {
      if (value == true) {
        //todo 暂时去掉部分埋点
        // FirebaseAnalyticsUtil.logEvent(FireBaseEnum.APP_Futures_Confirm_click);
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
        widget.coinType.setIsOpenFuture(true);
        kGlobalRef
            .read(isNewUserOpenFuturesProvider.notifier)
            .update((state) => true);
        XCMToast.success(context.l10n().jc_open_futures_success);
      } else {
        XCMToast.error(context.l10n().jc_open_futures_fail);
      }
    });
  }
}
