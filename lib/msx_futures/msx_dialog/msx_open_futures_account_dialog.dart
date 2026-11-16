import 'package:flutter/gestures.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_account_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/main.dart';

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

  static String agreementUrlForMarket(
    MSXKlineMarketType market, {
    String languageCode = 'en',
  }) {
    final serviceType = market == MSXKlineMarketType.rwaFutures
        ? 'rwa-futures-service'
        : 'futures-service';
    final language = languageCode == 'zh' ? 'zh' : 'en';
    return 'https://msx-demo-webstatic-8047924.s3.ap-southeast-1.amazonaws.com/agreements/$serviceType/$language.html';
  }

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
  bool _isSubmitting = false;
  late final MSXFuturesAccountRepository _account;

  @override
  void initState() {
    super.initState();
    _account = MSXFuturesAccountRepository(widget.coinType);
    if (widget.needAuthCode != true) {
      _isEnableOpen = true;
    }
  }

  @override
  void dispose() {
    EasyDebounce.cancel(_debounceInputTextTag);
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _body();
  }

  Widget _body() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 开通合约插图：透明 PNG 居中显示，固定 152 尺寸并保持原图比例。
        Padding(
          padding: const EdgeInsets.only(top: 20),
          child: Center(
            child: Image.asset(
              MsximageAsset.assetPngMsxFuturesOpenLogo,
              width: 152,
              height: 152,
              fit: BoxFit.contain,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: Text(
            widget.coinType == MSXKlineMarketType.rwaFutures
                ? context.l10n().open_rwa_futures_account
                : context.l10n().open_futures_account,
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
        // 普通和 RWA 开户共用固定勾选标识，不提供取消操作；协议文字仍可独立点击。
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              key: const ValueKey('futures-opening-agreement-checkbox'),
              checked: true,
              enabled: false,
              child: const ExcludeSemantics(
                child: IgnorePointer(
                  child: MSXCheckbox(value: true, noWithText: true, size: 14),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text.rich(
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
                            final url = MSXOpenFuturesAccountDialog
                                .agreementUrlForMarket(
                              widget.coinType,
                              languageCode:
                                  Localizations.localeOf(context).languageCode,
                            );
                            pushToWebView(url: url);
                          },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        MSXCommonButton(
          context.l10n().jc_sure,
          btnStyle: MSXCommonButtonStyle.black,
          enable: _isEnableOpen && !_isSubmitting,
          height: 48,
          borderRadius: 24,
          onTap: () {
            if (!_isEnableOpen || _isSubmitting) {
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

  // Open and optional acknowledgement share the same market and login session.
  // Ignore late responses after leaving the page or switching accounts.
  Future<void> _onTapOpenFutures() async {
    if (_isSubmitting || !_account.isCurrentSession) return;
    setState(() => _isSubmitting = true);
    try {
      final opened = await _account.open(recommendCode: _codeController.text);
      if (!mounted || !_account.isCurrentSession) return;
      if (!opened) {
        XCMToast.error(context.l10n().jc_open_futures_fail);
        return;
      }
      if (widget.needReadRiskBook == true) {
        final acknowledged = await _account.readRiskBook();
        if (!mounted || !_account.isCurrentSession) return;
        if (!acknowledged) {
          XCMToast.error(context.l10n().jc_open_futures_fail);
          return;
        }
      }
      widget.coinType.setIsOpenFuture(true);
      widget.coinType.setIsRefuseOpenFuture(false);
      // Keep the ordinary-contract new-user flag independent of RWA opening.
      if (widget.coinType != MSXKlineMarketType.rwaFutures) {
        kGlobalRef.read(isNewUserOpenFuturesProvider.notifier)
            .update((state) => true);
      }
      widget.onTapOpen?.call();
      if (!mounted) return;
      XCMToast.success(context.l10n().jc_open_futures_success);
      if (Navigator.of(context).canPop()) Navigator.of(context).pop();
    } catch (error) {
      logger.w('Futures account opening failed: market=${widget.coinType.name}, error=${error.runtimeType}');
      if (!mounted || !_account.isCurrentSession) return;
      if (error is MSXJCBizError && error.mc == 'user_is_not_whiteList') {
        XCMToast.error(context.l10n().contract_commissioning_error_message);
      } else {
        setState(() => _isShowError = true);
        XCMToast.error(context.l10n().jc_open_futures_fail);
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }
}
