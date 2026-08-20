import 'package:dartx/dartx.dart';
import 'package:easy_rich_text/easy_rich_text.dart';
import 'package:flutter/gestures.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_trade_model.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXSpotRiskWarningWidget extends StatefulWidget {
  const MSXSpotRiskWarningWidget({
    super.key,
    this.tradeRiskWaringItem,
    this.isClose = false,
    required this.callback,
  });

  //风险提示数据类
  final MSXTradeRiskWaringItem? tradeRiskWaringItem;

  final bool isClose;

  final VoidCallback callback;

  @override
  State<MSXSpotRiskWarningWidget> createState() => MSXSpotRiskWarningWidgetState();
}

class MSXSpotRiskWarningWidgetState extends State<MSXSpotRiskWarningWidget> {
  late bool isClose;

  @override
  void initState() {
    super.initState();
    isClose = widget.isClose;
  }

  @override
  Widget build(BuildContext context) {
    return _getBody(context);
  }

  Widget _getBody(BuildContext context) {
    String content = '';
    if (widget.tradeRiskWaringItem?.link.isNullOrEmpty == true) {
      widget.tradeRiskWaringItem?.content?.let((self) => content = self);
    } else {
      content =
          '${widget.tradeRiskWaringItem?.content} ${context.l10n().learn_more}';
    }

    return Offstage(
      offstage: isClose,
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 20, 14, 0),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(
            color: context.cvColors().bgSecond,
            borderRadius: const BorderRadius.all(Radius.circular(12))),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxIconsCommonWarningIcon,
                  noDark: true),
              width: 16,
              height: 16,
              colorFilter: ColorFilter.mode(
                  context.cvColors().iconFillColor, BlendMode.srcIn),
            ),
            const SizedBox(
              width: 6,
            ),
            Expanded(
              child: EasyRichText(content,
                  defaultStyle: context.font14().copyWith(
                      color: context.cvColors().textFirst),
                  patternList: [
                    EasyRichTextPattern(
                        targetString: context.l10n().learn_more,
                        recognizer: TapGestureRecognizer()
                          ..onTap = () {
                            pushToWebView(
                                url: widget.tradeRiskWaringItem?.link);
                          },
                        style: context.font14().copyWith(
                            color: context.cvColors().textFirst,
                            decoration: TextDecoration.underline))
                  ]),
            ),
            const SizedBox(
              width: 6,
            ),
            InkWell(
              onTap: () {
                setState(() {
                  isClose = true;
                });
                widget.callback();
              },
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxIconsClose, noDark: true),
                  width: 20,
                  height: 20,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().iconFillColor, BlendMode.srcIn),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}
