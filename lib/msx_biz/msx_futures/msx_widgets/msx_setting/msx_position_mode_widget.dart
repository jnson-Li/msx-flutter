
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';

enum MSXJCPositionMode {
  // 单向持仓
  oneWay,
  // 双向持仓
  twoWay;

  String title(BuildContext context) {
    switch (this) {
      case MSXJCPositionMode.oneWay:
        return context.l10n().unidirectional_position;
      case MSXJCPositionMode.twoWay:
        return context.l10n().bilateral_position;
    }
  }

  String tips(BuildContext context) {
    switch (this) {
      case MSXJCPositionMode.oneWay:
        return context.l10n().unidirectional_position_tips;
      case MSXJCPositionMode.twoWay:
        return context.l10n().bilateral_position_tips;
    }
  }
}

class MSXJCPositionModeWidget extends StatefulWidget {

  const MSXJCPositionModeWidget({
    super.key,
    required this.positionMode,
  });

  final MSXJCPositionMode positionMode;

  @override
  State<MSXJCPositionModeWidget> createState() => MSX_JCPositionModeWidgetState();
}

class MSX_JCPositionModeWidgetState extends State<MSXJCPositionModeWidget> {

  MSXJCPositionMode get _positionMode {
    return widget.positionMode;
  }

  @override
  Widget build(BuildContext context) {
    // final borderSide = BorderSide(
    //   width: 1,
    //   color: context.cvColors().inputBackground,
    //   style: BorderStyle.solid,
    // );
    return Container(
      padding: const EdgeInsets.only(left: 20, right: 20, top: 23, bottom: 23),
      height: 23 + 74 + 23,
      child: Row(
        children: [
          _leftWidget(context: context),
          const SizedBox(width: 16,),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _positionMode.title(context), // 单向持仓, 双向持仓
                textAlign: TextAlign.left,
              ),
              const SizedBox(height: 6,),
              Expanded(
                child: SizedBox(
                  width: kJCScreenUtil.screenWidth - 32 - 40 - 60 - 6 - 12,
                  child: Text(
                    _positionMode.tips(context), // 单向持仓模式下，一个合约只允许持有一个方向的仓位。
                    textAlign: TextAlign.left,
                  ),
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget _leftWidget({
    required BuildContext context,
  }) {
    List<Widget> childrens = [
      _lineTwoPartView(context: context),
      _lineOnePartView(context: context),
      _lineOnePartView(context: context),
    ];

    if (widget.positionMode == MSXJCPositionMode.oneWay) {
      childrens.addAll([
        _lineOnePartView(context: context),
        _lineOnePartView(context: context),
      ]);
    } else {
      childrens.add(
        _lineOnePartView(
          context: context,
          color: context.cvColors().negative,
          height: 14,
        ),
      );
    }

    childrens.add(
      _lineOnePartView(
        context: context,
        color: context.cvColors().positive,
        height: 14,
      ),
    );

    return SizedBox(
      width: 60,
      height: 74,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: childrens,
      ),
    );
  }

  Widget _lineOnePartView({
    Color? color,
    double? height,
    required BuildContext context,
  }) {
    return Container(
      height: height ?? 6,
      decoration: BoxDecoration(
          color: color ?? context.cvColors().textIconCommonAuxiliary,
          borderRadius: BorderRadius.circular(2)
      ),
    );
  }

  Widget _lineTwoPartView({
    required BuildContext context,
  }) {
    final color = widget.positionMode == MSXJCPositionMode.oneWay ? context.cvColors().positive : context.cvColors().negative;
    return Container(
      height: 14,
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
          color: context.cvColors().textIconCommonAuxiliary,
          borderRadius: BorderRadius.circular(2)
      ),
      child: Container(
        width: 28,
        height: double.infinity,
        decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2)
        ),
      ),
    );
  }

}
