
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_public_widget.dart';

class MSXJCFuturesRiskLimitsCell extends ConsumerStatefulWidget {
  const MSXJCFuturesRiskLimitsCell({
    super.key,
  });

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCFuturesRiskLimitsCellState();
  }
}

class MSX_JCFuturesRiskLimitsCellState extends ConsumerState<MSXJCFuturesRiskLimitsCell> {

  @override
  Widget build(BuildContext context) {
    return _buildContextWidget();
  }

  Widget _buildContextWidget() {
    final borderSide = BorderSide(
      width: 1,
      color: context.cvColors().inputBackground,
      style: BorderStyle.solid,
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(
          bottom: borderSide,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _titleWidget(context, title: "1", textAlign: TextAlign.left),
              const Expanded(child: SizedBox()),
              _titleWidget(context, title: "125x", textAlign: TextAlign.right),
            ],
          ),
          const SizedBox(height: 8,),
          Row(
            children: [
              _titleWidget(context, title: "0-25,000", textAlign: TextAlign.left),
              const Expanded(child: SizedBox()),
              _titleWidget(context, title: "04%", textAlign: TextAlign.right),
            ],
          )
        ],
      ),
    );
  }

  Widget _titleWidget(BuildContext context, {
    required String title,
    required TextAlign textAlign,
  }) {
    return Text(
        title,
        textAlign: TextAlign.left,
        style: valueTextStyle(context),
        strutStyle: const StrutStyle(
          forceStrutHeight: true,
        ),
    );
  }

}

class MSXJCFuturesRiskLimitsCellShimmer extends StatelessWidget {

  const MSXJCFuturesRiskLimitsCellShimmer({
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(
          bottom: borderSide,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(width: 30, height: 13, color: context.cvColors().white).intoShimmer(context),
              const Expanded(child: SizedBox()),
              Container(width: 40, height: 13, color: context.cvColors().white).intoShimmer(context),
            ],
          ),
          const SizedBox(height: 8,),
          Row(
            children: [
              Container(width: 100, height: 13, color: context.cvColors().white).intoShimmer(context),
              const Expanded(child: SizedBox()),
              Container(width: 45, height: 13, color: context.cvColors().white).intoShimmer(context),
            ],
          ),
        ],
      ),
    );
  }
}
