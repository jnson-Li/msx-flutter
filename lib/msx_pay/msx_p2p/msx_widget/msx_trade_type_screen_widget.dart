import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_security_center/msx_softnote_textfield_widget.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/generated/jc_assets.dart';

/// 显示交易方式弹出框
void showP2PTradeTypeWidget(
    {required BuildContext context,
    required List<MSXP2pTradeTypeModel>? tradeTypeList,
    required ValueChanged<MSXP2pTradeTypeModel?> onTap,
    required ValueChanged<double> onRealHeightChange}) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(MSXUIConstants.px_20))),
      builder: (context) {
        return MSXTradeTypeScreenWidget(
          tradeTypeList: tradeTypeList,
          onTap: onTap,
          onRealHeightChange: onRealHeightChange,
        );
      });
}

class MSXTradeTypeScreenWidget extends StatefulWidget {
  const MSXTradeTypeScreenWidget(
      {super.key,
      this.tradeTypeList,
      required this.onTap,
      required this.onRealHeightChange});

  final List<MSXP2pTradeTypeModel>? tradeTypeList;

  final ValueChanged<MSXP2pTradeTypeModel?> onTap;

  final ValueChanged<double> onRealHeightChange;

  @override
  State<MSXTradeTypeScreenWidget> createState() => MSX_TradeTypeScreenWidgetState();
}

class MSX_TradeTypeScreenWidgetState extends State<MSXTradeTypeScreenWidget> {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  Color? _borderColor;
  List<MSXP2pTradeTypeModel>? _tradeTypeList;

  @override
  void initState() {
    super.initState();
    _tradeTypeList = widget.tradeTypeList;
    _controller = TextEditingController();
    _focusNode = FocusNode();
    _focusNode.addListener(() {
      setState(() {
        if (_focusNode.hasFocus) {
          _borderColor = context.cvColors().textFirst;
        } else {
          _borderColor = null;
        }
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _getTradeTypeScreenScreen();
  }

  Widget _getTradeTypeScreenScreen() {
    return Wrap(
      children: [
        Container(
          padding: EdgeInsets.fromLTRB(MSXUIConstants.px_20, 0, MSXUIConstants.px_20,
              MediaQuery.of(context).viewInsets.bottom + 30),
          child: Column(
            children: [
              Column(
                children: [
                  MSXCommonDialogHeaderWidget(
                    title: context.l10n().third_pay_method,
                  ),
                  // MSXTextFieldWidget(
                  //   height: 45,
                  //   backgroundColor: context.cvColors().bgFirst,
                  //   border: Border.all(
                  //       color: context.cvColors().bgStrokeTertiaryLine),
                  //   controller: _controller,
                  //   padding: const EdgeInsets.symmetric(horizontal: 12),
                  //   onChanged: (value) {
                  //     setState(() {
                  //       _tradeTypeList = widget.tradeTypeList
                  //           ?.filter((element) =>
                  //               element.payName
                  //                   ?.toLowerCase()
                  //                   .contains(value.toLowerCase()) ==
                  //               true)
                  //           .toList();
                  //     });
                  //   },
                  //   keyboardType: TextInputType.text,
                  //   hintText: context.l10n().jc_search,
                  //   prefixIcon: Row(
                  //     mainAxisSize: MainAxisSize.min,
                  //     children: [
                  //       SvgPicture.asset(
                  //           width: 16,
                  //           height: 16,
                  //           context.asset(MsximageAsset.assetSvgMsxQuotaSearchIcon)),
                  //       const SizedBox(width: 8)
                  //     ],
                  //   ),
                  // ),
                  const SizedBox(
                    height: MSXUIConstants.px_20,
                  ),
                  MSXTextFieldWidget(
                      height: MSXUIConstants.px_36,
                      backgroundColor: context.cvColors().bgSecond,
                      borderRadius: BorderRadius.circular(18),
                      //              decoration: BoxDecoration(
                      // color: context.cvColors().bgSecond,
                      // borderRadius: BorderRadius.circular(18)),
                      // border:
                      //     Border.all(color: _borderColor ?? Colors.transparent),
                      controller: _controller,
                      focusNode: _focusNode,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      onChanged: (value) {
                        setState(() {
                          _tradeTypeList = widget.tradeTypeList
                              ?.filter((element) =>
                                  element.payName
                                      ?.toLowerCase()
                                      .contains(value.toLowerCase()) ==
                                  true)
                              .toList();
                        });
                      },
                      keyboardType: TextInputType.text,
                      hintText: context.l10n().jc_search,
                      prefixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SvgPicture.asset(
                              width: 16,
                              height: 16,
                              context.asset(MsximageAsset.assetSvgMsxQuotaSearchIcon)),
                          const SizedBox(width: 8)
                        ],
                      )
                      // suffixIcon: Text(
                      //   widget.currentFait ?? '',
                      //   style: context.font16().copyWith(
                      //       fontWeight: FontWeight.w500,
                      //       color: context.cvColors().textFirst),
                      // ),
                      ),
                  const SizedBox(
                    height: 10,
                  ),
                  SizedBox(
                    height: 260,
                    child: ListView.builder(
                      itemBuilder: _getItem,
                      itemCount: _tradeTypeList?.length ?? 0,
                      // shrinkWrap: true,
                      // physics: const NeverScrollableScrollPhysics(),
                    ),

                    //  GridView.builder(
                    //   shrinkWrap: true,
                    //   itemCount: _tradeTypeList?.length ?? 0,
                    //   physics: const AlwaysScrollableScrollPhysics(),
                    //   padding: const EdgeInsets.fromLTRB(0, 0, 0, 10),
                    //   gridDelegate:
                    //       const SliverGridDelegateWithFixedCrossAxisCount(
                    //     crossAxisCount: 2,
                    //     mainAxisSpacing: 10,
                    //     crossAxisSpacing: 10,
                    //     childAspectRatio: 5.5,
                    //   ),
                    //   itemBuilder: _getItem,
                    // ),
                  )
                ],
              ),
            ],
          ),
        )
      ],
    );
  }

  Widget _getItem(BuildContext context, int index) {
    MSXP2pTradeTypeModel? model = _tradeTypeList?[index];
    return InkWell(
      onTap: () {
        _controller.clear();
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
        setState(() {
          _tradeTypeList = widget.tradeTypeList;
        });
        widget.onTap.call(model);
      },
      child: Container(
        // alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: const BoxDecoration(
            // border: model?.select == true
            //     ? Border.all(color: context.cvColors().main)
            //     : null,
            // // borderRadius: BorderRadius.circular(5),
            // color: model?.select == true
            //     ? context.cvColors().bgFirst
            //     : context.cvColors().inputBackground
            ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Visibility(
            //   visible: model?.icon != null,
            //   child: CachedNetworkImage(
            //     imageUrl: model?.icon ?? '',
            //     width: 16,
            //     height: 16,
            //   ),
            // ),
            // const SizedBox(
            //   width: 6,
            // ),

            Text(
              model?.payName ?? '',
              style: context.font16().copyWith(
                  fontWeight: FontWeight.w500,
                  color: context.cvColors().textFirst),
              strutStyle: const StrutStyle(forceStrutHeight: true),
            ),
            Visibility(
              visible: model?.select ?? false,
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxWalletsCurrencySelected,
                    noDark: true),
                colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst, BlendMode.srcIn),
              ),
            )
            // Flexible(
            //   child: Text(model?.payName ?? '',
            //       style: context.h3().copyWith(
            //           overflow: TextOverflow.ellipsis,
            //           color: model?.select == true
            //               ? context.cvColors().main
            //               : context.cvColors().textFirst)),
            // ),
          ],
        ),
      ),
    );
  }
}
