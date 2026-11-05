import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';

Future showMorePayInfo(BuildContext context) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context
          .cvColors()
          .bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
      builder: (context) {
        return MSXMorePayDescWidget();
      });
}

class MSXMorePayDescWidget extends StatefulWidget {
  MSXMorePayDescWidget({
    super.key,
  });

  @override
  State<StatefulWidget> createState() {
    return MSXMorePayDescWidgetState();
  }
}

class MSXMorePayDescWidgetState extends State<MSXMorePayDescWidget> {
  List<dynamic>? searchFiats;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(left: MSXUIConstants.px_16, right: MSXUIConstants.px_16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              alignment: Alignment.center,
              child: SizedBox(
                height: 12.0,
                child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
                ),
              ),
            ),
            const SizedBox(
              height: MSXUIConstants.px_14,
            ),
            Text(
              context.l10n().msx_pay_tip,
              style: context.cvColors().textFirst.s18W600,
            ),
            const SizedBox(
              height: MSXUIConstants.px_24,
            ),
            Text(
              context.l10n().msx_pay_vnd_pay_desc,
              style: context
                  .cvColors()
                  .textFirst
                  .s14W400,
            ),
            const SizedBox(
              height: MSXUIConstants.px_28,
            ),
            GestureDetector(
              child: Container(
                height: MSXUIConstants.px_48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: context
                        .cvColors()
                        .textFirst,
                    borderRadius: BorderRadius.circular(999)),
                child: Text(
                  context.l10n().confirm,
                  style: context
                      .cvColors()
                      .textInverseMain
                      .s16W500,
                ),
              ),
              onTap: () {
                Navigator.pop(context);
              },
            ),
            const SizedBox(
              height: MSXUIConstants.px_12,
            ),
          ],
        ),
      ),
    );
  }
}
