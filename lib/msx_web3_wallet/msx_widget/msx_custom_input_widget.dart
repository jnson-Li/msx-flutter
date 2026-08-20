import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_row_two_button_widget2.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_one_button_widget.dart';

class MSXCustomInputWidget extends StatefulWidget {
  const MSXCustomInputWidget(
      {super.key,
      this.maxLength = 35,
      this.controller,
      this.onChanged,
      this.confirmCallback,
      this.title,
      this.btnTxt,
      this.initTextfieldTxt});

  final String? title;
  final int maxLength;
  final String? btnTxt;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final Function(String)? confirmCallback;
  final String? initTextfieldTxt;

  @override
  State<MSXCustomInputWidget> createState() => MSX_CustomInputWidgetState();
}

class MSX_CustomInputWidgetState extends State<MSXCustomInputWidget> {
  late TextEditingController _controller;
  late FocusNode _focusNode;

  String inputText = "";

  bool isError = false;

  String errorMsg = "";

  bool hasFocus = false;

  @override
  void initState() {
    super.initState();
    if (widget.initTextfieldTxt != null &&
        widget.initTextfieldTxt!.isNotEmpty) {
      inputText = widget.initTextfieldTxt!;
    }
    _controller = widget.controller ?? TextEditingController(text: inputText);
    _controller.addListener(_updateText);
    _focusNode = FocusNode();
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void dispose() {
    _controller.removeListener(_updateText);
    if (widget.controller == null) {
      _controller.dispose();
    }

    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  void _updateText() {
    setState(() {});
    if (widget.onChanged != null) {
      widget.onChanged!(_controller.text);
    }
  }

  void _handleFocusChange() {
    hasFocus = _focusNode.hasFocus;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
        child: Padding(
            padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom),
            child: Container(
              padding: EdgeInsets.only(left: 20, right: 20, bottom: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: SizedBox(
                      height: 12.0,
                      child: SvgPicture.asset(
                        context
                            .asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
                      ),
                    ),
                  ),
                  const SizedBox(
                    height: 14,
                  ),
                  Visibility(
                      visible: widget.title != null,
                      child: Row(
                        children: [
                          Expanded(
                              child: Center(
                            child: Text(
                              widget.title ?? "",
                              style: context.font18().semiBold(),
                            ),
                          )),
                          // InkWell(
                          //   onTap: () {
                          //     Navigator.pop(context);
                          //   },
                          //   child: Padding(
                          //     padding: EdgeInsets.all(10),
                          //     child: SvgPicture.asset(
                          //       MsximageAsset.assetSvgMsxWeb3IcWeb3TradeClose,
                          //       width: 10,
                          //       height: 10,
                          //     ),
                          //   ),
                          // ),
                        ],
                      )),
                  const SizedBox(
                    height: 24,
                  ),
                  Text(
                    context.l10n().wallet_name,
                    style: context.font14(),
                  ),
                  const SizedBox(
                    height: 8,
                  ),
                  Container(
                    alignment: Alignment.center,
                    height: 44,
                    padding: EdgeInsets.only(left: 16, right: 16),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: isError
                            ? context.cvColors().red
                            : hasFocus
                                ? context.cvColors().borderInput
                                : context.cvColors().divideSecondLine,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: TextField(
                        controller: _controller,
                        maxLines: 1,
                        focusNode: _focusNode,
                        style: context.font14().copyWith(
                              color: context.cvColors().textFirst,
                              fontWeight: FontWeight.w700,
                            ),
                        decoration: InputDecoration(
                          hintText: '',
                          counterText: "",
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          filled: false,
                          contentPadding: EdgeInsets.only(top: 2),
                          isDense: true,
                          suffixIcon: _clearWidget(context),
                          suffixIconConstraints:
                              const BoxConstraints(maxHeight: 20),
                        ),
                        onChanged: (text) async {
                          inputText = text;
                          widget.onChanged?.call(inputText);
                          if (inputText.length > 35) {
                            isError = true;
                            errorMsg = context.l10n().beyond_limit_txt;
                          } else if (inputText.trim().isEmpty) {
                            isError = true;
                            errorMsg = context.l10n().empty_account_name;
                          } else {
                            isError = false;
                          }
                        }),
                  ),
                  const SizedBox(
                    height: 3,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${_controller.text.length}/${widget.maxLength}',
                        style: context.font12().copyWith(
                            fontWeight: FontWeight.w400,
                            color: context.cvColors().textThird),
                      ),
                      Visibility(
                          visible: isError,
                          child: Text(
                            errorMsg,
                            style: context.font12().copyWith(
                                  color: context.cvColors().textError,
                                ),
                          )),
                    ],
                  ),
                  const SizedBox(
                    height: 32,
                  ),
                  MSXOneButtonWidget(
                    click: () {
                      hasSameName(inputText).then((value) {
                        if (value) {
                          isError = true;
                          errorMsg = context.l10n().had_same_name_wallet;
                          setState(() {});
                        } else {
                          widget.confirmCallback == null
                              ? null
                              : widget.confirmCallback!.call(inputText);
                        }
                      });
                    },
                    txt: widget.btnTxt ?? context.l10n().confirm,
                    btnEnable: inputText.trim().isEmpty ? false : !isError,
                  ),
                ],
              ),
            )));
  }

  Future<bool> hasSameName(String input) async {
    var list = await MSXWeb3AccountService.ins.getWalletList();
    for (var item in list) {
      if (MSXCommonUtils.compareTheDaoWalletName(context, item.name) == input) {
        return true;
      }
    }
    return false;
  }

  /// 删除按钮
  Widget _clearWidget(BuildContext context) {
    return Visibility(
        visible: inputText.trim().isNotEmpty,
        child: InkWell(
          onTap: () {
            _controller.clear();
            inputText = "";
            isError = false;
          },
          child: Padding(
            padding: const EdgeInsets.only(
              left: 12.0,
            ),
            child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxIconsSearchCleanIcon),
                width: 20,
                height: 20,
                colorFilter: ColorFilter.mode(
                    context.cvColors().iconFillColor, BlendMode.srcATop)),
          ),
        ));
  }
}
