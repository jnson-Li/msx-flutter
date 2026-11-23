import 'package:dartx/dartx.dart';
import 'package:easy_rich_text/easy_rich_text.dart';
import 'package:flutter/gestures.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_stock_notice_banner.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_trade_model.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXSpotRiskWarningWidget extends StatefulWidget {
  const MSXSpotRiskWarningWidget({
    super.key,
    this.tradeRiskWaringItem,
    this.isClose = false,
    this.isDarkOverride,
    required this.callback,
  });

  //风险提示数据类
  final MSXTradeRiskWaringItem? tradeRiskWaringItem;

  final bool isClose;

  final bool? isDarkOverride;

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

    final bool isDark = MSXKlineStockNoticeBanner.resolveIsDark(
      context,
      isDarkOverride: widget.isDarkOverride,
    );
    final Color backgroundColor = isDark
        ? MSXKlineStockNoticeBanner.darkBackgroundColor
        : MSXKlineStockNoticeBanner.lightBackgroundColor;
    final Color foregroundColor = isDark
        ? MSXKlineStockNoticeBanner.darkTextColor
        : MSXKlineStockNoticeBanner.lightTextColor;
    final TextStyle textStyle = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w400,
      height: 18 / 12,
      color: foregroundColor,
    );

    return Offstage(
      offstage: isClose,
      child: Container(
        key: const ValueKey('msx_spot_risk_warning_banner'),
        margin: const EdgeInsets.fromLTRB(14, 20, 14, 0),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              key: const ValueKey('msx_spot_risk_warning_icon'),
              height: 18,
              child: Center(
                child: SvgPicture.asset(
                  ImagesIconAsset.assetSvgCircleFilledWarning,
                  width: 16,
                  height: 16,
                  colorFilter: const ColorFilter.mode(
                    MSXKlineStockNoticeBanner.warningIconColor,
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: EasyRichText(
                content,
                defaultStyle: textStyle,
                patternList: [
                  EasyRichTextPattern(
                    targetString: context.l10n().learn_more,
                    recognizer: TapGestureRecognizer()
                      ..onTap = () {
                        pushToWebView(url: widget.tradeRiskWaringItem?.link);
                      },
                    style: textStyle.copyWith(
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              key: const ValueKey('msx_spot_risk_warning_close_button'),
              behavior: HitTestBehavior.opaque,
              onTap: () {
                setState(() {
                  isClose = true;
                });
                widget.callback();
              },
              child: SizedBox(
                height: 18,
                child: Center(
                  child: SvgPicture.asset(
                    ImagesIconAsset.assetSvgClose,
                    width: 16,
                    height: 16,
                    colorFilter: ColorFilter.mode(
                      foregroundColor,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
