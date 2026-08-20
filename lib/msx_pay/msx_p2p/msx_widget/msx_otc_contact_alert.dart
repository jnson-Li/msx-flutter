import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';
import 'package:url_launcher/url_launcher.dart';

/// 排序选择
Future otcContactAlert(BuildContext context,
    {required bool isSell, String? name, String? phone}) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return MSXOtcContactDialog(name: name, phone: phone, isSell: isSell);
      });
}

class MSXOtcContactDialog extends StatefulWidget {
  const MSXOtcContactDialog(
      {super.key, this.name, this.phone, required this.isSell});

  final String? name;
  final String? phone;
  final bool isSell;

  @override
  State<MSXOtcContactDialog> createState() => MSX_OtcContactDialogState();
}

class MSX_OtcContactDialogState extends State<MSXOtcContactDialog> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              decoration:
                  BoxDecoration(borderRadius: BorderRadius.circular(20)),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  children: [
                    MSXCommonDialogHeaderWidget(
                      title: widget.isSell
                          ? context.l10n().otc_contact_hint_1
                          : context.l10n().otc_contact_hint_2,
                    ),
                    // Row(
                    //   children: [
                    //     Expanded(
                    //         child: Text(
                    //       widget.isSell
                    //           ? context.l10n().otc_contact_hint_1
                    //           : context.l10n().otc_contact_hint_2,
                    //       style: TextStyle(
                    //           fontSize: 17,
                    //           fontWeight: FontWeight.w600,
                    //           color: context.cvColors().textFirst),
                    //     )),
                    //     InkWell(
                    //       onTap: () {
                    //         Navigator.of(context).pop();
                    //       },
                    //       child: Image.asset(
                    //           width: 20,
                    //           height: 20,
                    //           context.asset(
                    //               MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
                    //     )
                    //   ],
                    // ),
                    const SizedBox(
                      height: 13,
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                            '${widget.isSell ? context.l10n().otc_contact_name_1 : context.l10n().otc_contact_name_2}',
                            style: context.font14().copyWith(
                                color: context
                                    .cvColors()
                                    .textSecond)),
                        // const SizedBox(
                        //   width: 5,
                        // ),
                        Text(
                          widget.name ?? '',
                          style: context.font14().copyWith(
                              color: context.cvColors().textFirst),
                        ),
                      ],
                    ),
                    const SizedBox(
                      height: 20,
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                            '${widget.isSell ? context.l10n().otc_contact_number_1 : context.l10n().otc_contact_number_2}',
                            style: context.font14().copyWith(
                                color: context
                                    .cvColors()
                                    .textSecond)),
                        // const SizedBox(
                        //   width: 5,
                        // ),
                        Text(
                          widget.phone ?? '',
                          style: context.font14().copyWith(
                              color: context.cvColors().textFirst),
                        ),
                      ],
                    ),
                    const SizedBox(
                      height: 40,
                    ),
                    InkWell(
                      onTap: () {
                        _launchPhone(widget.phone ?? '');
                      },
                      child: Container(
                        decoration: BoxDecoration(
                            color: context.cvColors().main,
                            borderRadius: BorderRadius.circular(24)),
                        alignment: Alignment.center,
                        height: 48,
                        child: Text(
                          context.l10n().otc_call_now,
                          style: context.h2().copyWith(
                              color: context.cvColors().textFirstWhiteBlack),
                        ),
                      ),
                    )
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _launchPhone(String phoneNumber) async {
    String url = 'tel:$phoneNumber';
    if (await canLaunch(url)) {
      await launch(url);
    } else {
      throw '${context.l10n().unable_make_call}: $url';
    }
  }
}
