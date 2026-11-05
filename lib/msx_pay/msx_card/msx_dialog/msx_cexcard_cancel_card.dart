import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_pay/msx_card/msx_repository/msx_cexcard_repository.dart';

Future showCancelCard(BuildContext context, String? cardId, String faResultId,
    ValueChanged<bool> callBack) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (context) {
        return MSXCancelCard(
            title: context.l10n().msx_card_cancel_card,
            cardId: cardId,
            faResultId: faResultId,
            callBack: callBack);
      });
}

class MSXCancelCard extends StatefulWidget {
  dynamic selectModel;

  ValueChanged<bool> callBack;
  String title;
  String? cardId;
  String faResultId;
  MSXCancelCard(
      {super.key,
      required this.title,
      required this.cardId,
      required this.faResultId,
      required this.callBack});

  @override
  State<StatefulWidget> createState() {
    return MSX_CancelCardState();
  }
}

class MSX_CancelCardState extends State<MSXCancelCard> {
  List<dynamic>? searchFiats;
  bool iAgree = false;
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(
            left: 16.0, right: 16.0, bottom: 8,top: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: context.cvColors().textFirst.s18W600,
            ),
            const SizedBox(
              height: 16,
            ),
            Text(
              context.l10n().msx_card_cancel_card_des,
              style: context.cvColors().textFirst.s14W400,
            ),
            const SizedBox(
              height: 16,
            ),
            InkWell(
              onTap: () {
                setState(() {
                  iAgree = !iAgree;
                });
              },
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 16,
                    width: 16,
                    margin: const EdgeInsets.only(top: 0.5),
                    child: SvgPicture.asset(
                        width: 12,
                        height: 12,
                        colorFilter: ColorFilter.mode(
                            context.cvColors().textSecond, BlendMode.srcIn),
                        iAgree
                            ? context.asset(MsximageAsset.assetSvgMsxJucardJcSelectIcon,
                            noDark: true)
                            : context.asset(MsximageAsset.assetSvgMsxJucardJcUnselectIcon,
                            noDark: true)),
                  ),
                  const SizedBox(
                    width: 5,
                  ),
                  Expanded(
                    child: Text(
                      context.l10n().msx_card_cancel_card_notice,
                      style: context.cvColors().textSecond.s12W400,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(
              height: 10,
            ),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () {
                      if (Navigator.of(context).canPop()) {
                        Navigator.of(context).pop();
                      }
                    },
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                          color: context.cvColors().bgSecond,
                          borderRadius: BorderRadius.circular(1000)),
                      child: Center(
                        child: Text(
                          context.l10n().flutter_cancle,
                          style: context.cvColors().textFirst.s16W500,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(
                  width: 10,
                ),
                Expanded(
                  child: InkWell(
                    onTap: () {
                      if (iAgree) toCancelMSXCard();
                    },
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                          color: iAgree
                              ? context.cvColors().red
                              : context.cvColors().buttonDisabledColor,
                          borderRadius: BorderRadius.circular(1000)),
                      child: Center(
                        child: AutoSizeText(
                          minFontSize: 8,
                          maxLines: 1,
                          context.l10n().msx_card_cancel_confirm,
                          style: context.cvColors().white.s16W500,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }

  void toCancelMSXCard() {
    MSXLoading.show();
    MSXCardRepository()
        .requestCancelMSXCard(widget.cardId, widget.faResultId,
            context.l10n().msx_card_cancel_card_reason)
        .then((value) {
      MSXLoading.dismiss();
      widget.callBack.call(true);
      Navigator.of(context).pop();
    }).onError((error, stackTrree) {
      MSXLoading.dismiss();
    });
  }
}
