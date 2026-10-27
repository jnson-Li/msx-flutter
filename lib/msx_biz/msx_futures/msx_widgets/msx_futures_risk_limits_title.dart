import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_public_widget.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';

class MSXJCFuturesRiskLimitsTitle extends StatefulWidget {
  const MSXJCFuturesRiskLimitsTitle({
    super.key,
    required this.positionUnit,
    required this.coinType,
  });

  //
  final String? positionUnit;
  //
  final MSXKlineMarketType coinType;

  @override
  State<MSXJCFuturesRiskLimitsTitle> createState() {
    return MSX_JCFuturesRiskLimitsTitleState();
  }
}

class MSX_JCFuturesRiskLimitsTitleState extends State<MSXJCFuturesRiskLimitsTitle> {
  //
  String get _positionUnit {
    return widget.positionUnit ?? "USDT";
  }

  // String get _type {
  //   if (_coinType == MSXKlineMarketType.uType ||
  //       _coinType == MSXKlineMarketType.simUType ||
  //       _coinType == MSXKlineMarketType.deUType) {
  //     return "USDT";
  //   } else {
  //
  //   }
  //   return "";
  // }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 20, right: 20, top: 10, bottom: 16),
      decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          border: Border(
              bottom: BorderSide(
                  width: 1,
                  color: context.cvColors().divideSecondLine,
                  style: BorderStyle.solid))),
      child: Column(
        children: [
          Row(
            children: [
              _titleWidget(context,
                  title: context.l10n().futures_fee_list_lever, // "等级",
                  textAlign: TextAlign.left),
              const Expanded(child: SizedBox()),
              _titleWidget(context,
                  title:
                      context.l10n().flutter_futures_max_bracket, // "最高杠杆倍数",
                  textAlign: TextAlign.right, onTap: () {
                showCommonTipsBottomSheetDialog(
                  context,
                  title: context.l10n().flutter_futures_max_bracket,
                  content: context.l10n().flutter_futures_max_bracket_tip,
                  useInverseButtonStyle: true,
                );
              }),
            ],
          ),
          const SizedBox(
            height: 16,
          ),
          Row(
            children: [
              _titleWidget(context,
                  title: context
                      .l10n()
                      .flutter_futures_have_position_value
                      .format([_positionUnit]), //"持仓（USDT名义价值）",
                  textAlign: TextAlign.left, onTap: () {
                showCommonTipsBottomSheetDialog(
                  context,
                  title: context.l10n().hint,
                  content:
                      context.l10n().flutter_futures_have_position_value_tip,
                  useInverseButtonStyle: true,
                );
              }),
              const Expanded(child: SizedBox()),
              _titleWidget(context,
                  title:
                      context.l10n().flutter_futures_main_margin_rate, // 维持保证金率
                  textAlign: TextAlign.right, onTap: () {
                showCommonTipsBottomSheetDialog(context,
                    title: context.l10n().flutter_futures_main_margin_rate,
                    content:
                        context.l10n().flutter_futures_maint_margin_rate_tip,
                    useInverseButtonStyle: true);
              }),
            ],
          )
        ],
      ),
    );
  }

  Widget _titleWidget(
    BuildContext context, {
    required String title,
    required TextAlign textAlign,
    GestureTapCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: onTap != null
            ? BoxDecoration(
                border: RDottedLineBorder(
                  dottedLength: 2,
                  dottedSpace: 2,
                  bottom: BorderSide(
                    color: context.cvColors().textDisable,
                  ),
                ),
              )
            : null,
        child: Text(title,
            textAlign: TextAlign.left,
            style: titleTextStyle(context),
            strutStyle: const StrutStyle(
              forceStrutHeight: true,
            )),
      ),
    );
  }
}
