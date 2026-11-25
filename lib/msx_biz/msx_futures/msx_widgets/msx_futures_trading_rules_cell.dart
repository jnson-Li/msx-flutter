
import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';

import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_public_widget.dart';

class MSXJCTradingRulesModel {
  String? title;
  String? value;
  String? message;

  MSXJCTradingRulesModel({
    this.title,
    this.value,
    this.message
  });
}

class MSXJCFuturesTradingRulesCell extends ConsumerStatefulWidget {
  const MSXJCFuturesTradingRulesCell({
    super.key,
    required this.model,
  });

  final MSXJCTradingRulesModel model;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCFuturesTradingRulesCellState();
  }
}

class MSX_JCFuturesTradingRulesCellState extends ConsumerState<MSXJCFuturesTradingRulesCell> {

  //
  MSXJCTradingRulesModel get _model {
    return widget.model;
  }

  @override
  Widget build(BuildContext context) {
    return _buildContextWidget();
  }

  Widget _buildContextWidget() {

    return Container(
      padding: const EdgeInsets.only(left: 20, right: 20, top: 16, bottom: 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          InkWell(
            onTap: _model.message.isNotNullOrEmpty ? () {
              showBasicDialog(
                  context: context,
                  title: context.l10n().hint,
                  content: _model.message,
                  positiveText: context.l10n().confirm,
              );
            } : null,
            child: Container(
              decoration: _model.message.isNotNullOrEmpty ? BoxDecoration(
                border: RDottedLineBorder(
                  dottedLength: 3,
                  dottedSpace: 2,
                  bottom: BorderSide(
                    color: context.cvColors().textDisable,
                  ),
                ),
              ) : null,
              child: Text(
                  _model.title ?? "--",
                  style: titleTextStyle2(context),
                  strutStyle: const StrutStyle(
                    forceStrutHeight: true,
                  ),
              ),
            ),
          ),
          const Expanded(child: SizedBox()),
          Text(
              _model.value ?? "--",
              style: valueTextStyle(context),
              strutStyle: const StrutStyle(
                forceStrutHeight: true,
              )
          )
        ],
      ),
    );
  }
}

class MSXJCFuturesTradingRulesCellShimmer extends StatelessWidget {

  const MSXJCFuturesTradingRulesCellShimmer({
    super.key
  });

  @override
  Widget build(BuildContext context) {
    final borderSide = BorderSide(
      width: 1,
      color: context.cvColors().inputBackground,
      style: BorderStyle.solid,
    );
    return Container(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 10, bottom: 10),
      decoration: BoxDecoration(
        border: Border(
          bottom: borderSide,
        ),
      ),
      child: Row(
        children: [
          Container(width: 96, height: 13, color: context.cvColors().white).intoShimmer(context),
          const Expanded(child: SizedBox()),
          Container(width: 67, height: 13, color: context.cvColors().white).intoShimmer(context),
        ],
      ),
    );
  }
}
