import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

Future showMSXCardDocumentTypeDialog(
  BuildContext context, {
  String? title,
  int? defaultSelect,
  required List<String> actions,
  ValueSetter<int>? itemClicked,
}) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (context) {
        return MSXcardDocumentTypeDialog(
          title: title,
          defaultSelect: defaultSelect,
          itemClicked: itemClicked,
          actions: actions,
        );
      });
}

class MSXcardDocumentTypeDialog extends StatelessWidget {
  const MSXcardDocumentTypeDialog(
      {super.key,
      this.title,
      this.defaultSelect,
      required this.actions,
      this.itemClicked});

  final String? title;
  final int? defaultSelect;
  final List<String> actions;
  final ValueSetter<int>? itemClicked;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
        child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 16.0,
            child: Center(
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
              ),
            ),
          ),
          if (title != null)
            Padding(
              padding: const EdgeInsets.only(top: 12.0),
              child: Text(
                title ?? '',
                style: context.cvColors().textFirst.s18W600,
              ),
            ),
          const SizedBox(height: 12,),
          ...List.generate(
            actions.length,
            (index) => buildItem(context, actions[index], index),
          ),
          const SizedBox(height: 16),
        ],
      ),
    ));
  }

  Widget buildItem(BuildContext context,String title, int index) {
    return InkWell(
      onTap: () {
        itemClicked?.call(index);
        Navigator.of(context).pop();
      },
      child: SizedBox(
        height: 56,
        child: Row(
          children: [

            Text(
              title,
              style: context.cvColors().textFirst.s16W400,
            ),



            const Spacer(),

            SvgPicture.asset(
                context.asset(index == defaultSelect ? MsximageAsset.assetSvgMsxJucardJcSelectCircleIcon :MsximageAsset.assetSvgMsxJucardJcUnselectCircleIcon))
          ],
        ),
      ),
    );
  }



}
