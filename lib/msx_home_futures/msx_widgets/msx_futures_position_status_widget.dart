import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_common_tips_bottom_sheet.dart';
import 'package:msx/msx_untils/msx_help_center.dart';

class MSXJCFuturesPositionStatusView extends StatefulWidget {
  const MSXJCFuturesPositionStatusView({
    super.key,
    this.adl = 0,
  });

  final int adl;

  @override
  State<MSXJCFuturesPositionStatusView> createState() =>
      MSXJCFuturesPositionStatusViewState();
}

class MSXJCFuturesPositionStatusViewState
    extends State<MSXJCFuturesPositionStatusView> {

  @override
  Widget build(BuildContext context) {
    return _getPositionStatusView(context);
  }

  Widget _getPositionStatusView(BuildContext context) {
    return InkWell(
      onTap: () {
        final url =
        MSXHelpCenter.getZendeskPathUrlWith(
            MSXHelpCenter.adlMoreLink);
        showCommonTipsBottomSheetDialog(
            context,
            title: context.l10n().futures_auto_deleveraging,
            content: context.l10n().futures_auto_deleveraging_tips_2,
            btnText: context.l10n().i_know,
            useInverseButtonStyle: true,
            linkText: context.l10n().learn_more,
            link: url);
      },
      child: Row(
        children: _listView(),
      ),
    );
  }

  List<Widget> _listView() {
    List<Widget> list = [];
    for (int index = 0; index < 5; index++) {
      list.add(_oneLineView(index));
    }
    return list;
  }

  Color getBgColor(int index) {
    final adl = widget.adl;
    Color bgColor = context.cvColors().bgDisable;
    if (adl == 1 || adl == 2) {
      bgColor = context.cvColors().green;
    } else if (adl == 3 || adl == 4) {
      bgColor = context.cvColors().main;
    } else if (adl == 5) {
      bgColor = context.cvColors().red;
    } else {
      bgColor = context.cvColors().bgDisable;
    }
    return bgColor;
  }

  Widget _oneLineView(int index) {
    double leftSpace = index == 0 ? 0 : 2;
    final bgColor = getBgColor(index + 1);
    return Container(
      width: 2,
      height: 10,
      margin: EdgeInsets.only(left: leftSpace),
      color: index < widget.adl ? bgColor : context.cvColors().bgDisable,
    );
  }
}
