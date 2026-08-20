
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_public_widget.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXJCFuturesInforsCellTitle extends StatelessWidget {
  const MSXJCFuturesInforsCellTitle({
    super.key,
    required this.leftTitle,
    required this.rightTitle,
  });

  //
  final String leftTitle;
  //
  final String rightTitle;

  @override
  Widget build(BuildContext context) {
    final borderSide = BorderSide(
      width: 1,
      color: context.cvColors().divideSecondLine,
      style: BorderStyle.solid,
    );
    return Container(
      padding: const EdgeInsets.only(left: 20, right: 20, top: 10, bottom: 12),
      decoration: BoxDecoration(
        border: Border(
          bottom: borderSide,
        ),
      ),
      child: Row(
        children: [
          _titleWidget(context, title: leftTitle, textAlign: TextAlign.left),
          const Expanded(child: SizedBox()),
          _titleWidget(context, title: rightTitle, textAlign: TextAlign.right),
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
      style: context.font14().copyWith(
        color: context.cvColors().textDisable,
        height: 1,
      ),
      strutStyle: const StrutStyle(
        forceStrutHeight: true,
      )
    );
  }

}
