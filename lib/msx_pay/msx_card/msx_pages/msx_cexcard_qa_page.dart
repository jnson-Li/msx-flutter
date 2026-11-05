
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_pay/msx_card/msx_model/msx_cexcard_model.dart';
import 'package:msx/msx_pay/msx_card/msx_widget/msx_common_question_widget.dart';

class MSXCardQaPage extends StatelessWidget {
  const MSXCardQaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().recharge_fast_question,),
      backgroundColor: context.cvColors().bgFirst,
      body: Column(
        children: [
          MSXCommonQuestionWidget(quesList: _getWidgetList(context))
        ],
      ),
    );
  }

  List<MSXQuestionBean> _getWidgetList(BuildContext context) {
    List<MSXQuestionBean> widgetList = [
      // MSXQuestionBean(
      //     title: context.l10n().jucard_landing_question_key1,
      //     content: context.l10n().jucard_landing_question_result1),
      MSXQuestionBean(
          title: context.l10n().msx_card_landing_question_key2,
          content: context.l10n().msx_card_landing_question_result2),
      MSXQuestionBean(
          title: context.l10n().msx_card_landing_question_key3,
          content: context.l10n().msx_card_landing_question_result3),
      MSXQuestionBean(
          title: context.l10n().msx_card_landing_question_key4,
          content: context.l10n().msx_card_landing_question_result4),
      MSXQuestionBean(
          title: context.l10n().msx_card_landing_question_key5,
          content: context.l10n().msx_card_landing_question_result5),
    ];
    return widgetList;
  }
}
