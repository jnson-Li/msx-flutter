import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';

import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_widgets/msx_common_tips_bottom_sheet.dart';

class MSXJCFuturesSheetTitleWidget extends ConsumerStatefulWidget {
  const MSXJCFuturesSheetTitleWidget({
    super.key,
    this.isClose = false,
    this.isOpen = false,
    this.sideValue,
    this.sideColor,
    required this.coinType,
    required this.title,
    required this.singleShowName,
    this.futureType,
    required this.direction,
    required this.leverTypeText,
    this.showExtention,
    this.leverText,
  });

  final MSXKlineMarketType coinType;

  /// 最上面的标题
  final String title;

  final bool? showExtention;

  /// symbol
  final String singleShowName;
  final String? futureType;

  /// 开空 开多
  final MSXLongShortDirection direction;

  /// 全仓 11X
  final String leverTypeText;
  final String? leverText;

  /// 是否是平仓：展示为平多/平空
  final bool isClose;

  /// 是否是开仓：展示为开多/开空
  final bool isOpen;
  //
  final String? sideValue;
  //
  final Color? sideColor;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSXJCFuturesSheetTitleWidgetState();
  }
}

class MSXJCFuturesSheetTitleWidgetState extends ConsumerState<MSXJCFuturesSheetTitleWidget> {
  _showExtention() {
    showCommonTipsBottomSheetDialog(context,
        title: widget.title,
        content: context.l10n().ct_tpsl_dialog_content,
        btnText: context.l10n().learn_more,
        useInverseButtonStyle: true,
        btnCallBack: () {
      // todo, zendesk 链接
      logger.i('[zoe] btnCallBack');
      pushToWebView(url: 'https://www.baidu.com');
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MSXCommonDialogHeaderWidget(
          title: widget.title,
          titleOnLeft: true,
          isShowCloseBtn: false,
          extantionCallBack: (widget.showExtention ?? false) ? _showExtention : null,
        ),
        const SizedBox(
          height: 16,
        ),
        MSXJCFuturesSymbolNameWidget(
          top: 0,
          coinType: widget.coinType,
          singleShowName: widget.singleShowName,
          futureType: widget.futureType,
          direction: widget.direction,
          leverTypeText: widget.leverTypeText,
          leverText: widget.leverText,
          isClose: widget.isClose,
          isOpen: widget.isOpen,
          sideValue: widget.sideValue,
          sideColor: widget.sideColor,
        ),
      ],
    );
  }
}

/// ---------- MSXJCFuturesSymbolNameWidget ----------
class MSXJCFuturesSymbolNameWidget extends ConsumerStatefulWidget {
  const MSXJCFuturesSymbolNameWidget({
    super.key,
    this.top = 0,
    this.isClose = false,
    this.isOpen = false,
    this.sideValue,
    this.sideColor,
    required this.coinType,
    required this.singleShowName,
    this.futureType,
    required this.direction,
    required this.leverTypeText,
    this.leverText,
  });

  final MSXKlineMarketType coinType;

  /// symbol
  final String singleShowName;
  final String? futureType;

  /// 开空 开多
  final MSXLongShortDirection direction;

  /// 全仓 11X
  final String leverTypeText;

  /// 11X
  final String? leverText;

  ///
  final double top;

  /// 是否是仓位（平多、平空）
  final bool isClose;

  /// 是否是开仓：展示为开多/开空
  final bool isOpen;
  //
  final String? sideValue;
  //
  final Color? sideColor;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSXJCFuturesSymbolNameWidgetState();
  }
}

class MSXJCFuturesSymbolNameWidgetState extends ConsumerState<MSXJCFuturesSymbolNameWidget> {
  @override
  Widget build(BuildContext context) {
    /// 多仓/空仓
    String textValue = widget.direction == MSXLongShortDirection.LONG
        ? context.l10n().futures_position_long
        : context.l10n().futures_position_short;
    Color color;
    if (widget.isClose == true) {
      // 平仓：展示为平多/平空
      textValue = widget.direction == MSXLongShortDirection.LONG
          ? context.l10n().futures_close_long
          : context.l10n().futures_close_short;
      color = widget.direction == MSXLongShortDirection.LONG
          ? context.cvColors().tradeSell
          : context.cvColors().tradeBuy;
    } else if (widget.isOpen == true) {
      // 开仓：展示为开多/开空
      textValue = widget.direction == MSXLongShortDirection.LONG
          ? context.l10n().futures_open_long
          : context.l10n().futures_open_short;
      color = widget.direction == MSXLongShortDirection.LONG
          ? context.cvColors().tradeBuy
          : context.cvColors().tradeSell;
    } else {
      MSXPositionDirection orderSide = ref.read(futuresStateProvider(type: widget.coinType)).orderSide;
      if (orderSide == MSXPositionDirection.OPEN) {
        // 开仓：展示为开多/开空
        textValue = widget.direction == MSXLongShortDirection.LONG
            ? context.l10n().futures_open_long
            : context.l10n().futures_open_short;
        color = widget.direction == MSXLongShortDirection.LONG
            ? context.cvColors().tradeBuy
            : context.cvColors().tradeSell;
      } else {
        // 平仓：展示为平多/平空
        textValue = widget.direction == MSXLongShortDirection.LONG
            ? context.l10n().futures_close_long
            : context.l10n().futures_close_short;
        color = widget.direction == MSXLongShortDirection.LONG
            ? context.cvColors().tradeSell
            : context.cvColors().tradeBuy;
      }
    }
    return Container(
      margin: EdgeInsets.only(top: widget.top),
      // 标题行整体按左侧垂直居中，避免币对文字与标签上下错位。
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // 币对名称与合约类型标签共用固定行高，并统一文字行盒的中心线。
          SizedBox(
            height: 24,
            child: Align(
              alignment: Alignment.center,
              child: Text(
                widget.singleShowName,
                style: context.cvColors().textFirst.s16W600.copyWith(height: 1.3),
              ),
            ),
          ),
          if (widget.futureType != null)
            Container(
              height: 24,
              margin: const EdgeInsets.only(
                left: 4,
              ),
              decoration: BoxDecoration(
                color: context.cvColors().bgSecond,
                borderRadius: BorderRadius.circular(4),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.center,
              child: Text(
                widget.futureType!,
                style: context.cvColors().textFirst.s10W500.copyWith(height: 1),
              ),
            ),

          // 方向
          Container(
            margin: const EdgeInsets.only(
              left: 4,
            ),
            decoration: BoxDecoration(
              color: (widget.sideColor ?? color).withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(4),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            alignment: Alignment.center,
            child: Text(widget.sideValue ?? textValue, style: (widget.sideColor ?? color).s10W500),
          ),
          Container(
            margin: const EdgeInsets.only(left: 5),
            decoration: BoxDecoration(
              color: context.cvColors().bgSecond,
              borderRadius: BorderRadius.circular(4),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Text(
              widget.leverTypeText,
              style: context.cvColors().textFirst.s10W500,
            ),
          ),
          if (widget.leverText != null)
            Container(
              margin: const EdgeInsets.only(left: 4),
              decoration: BoxDecoration(
                color: context.cvColors().bgSecond,
                borderRadius: BorderRadius.circular(4),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Text(
                widget.leverText!,
                style: context.cvColors().textFirst.s10W500,
              ),
            ),
        ],
      ),
    );
  }
}
