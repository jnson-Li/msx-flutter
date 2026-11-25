import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_wallest/msx_wallets_repository.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

class MSXWalletsRechargeFIOPage extends StatefulWidget {
  final String id;
  final String domain;
  const MSXWalletsRechargeFIOPage(
      {super.key, required this.id, required this.domain});

  @override
  State<StatefulWidget> createState() {
    return MSX_WalletsRechargeFIOPage();
  }
}

class MSX_WalletsRechargeFIOPage extends State<MSXWalletsRechargeFIOPage> {
  bool inputCorrect = true;
  final controller = TextEditingController();
  @override
  Widget build(BuildContext context) {
    double opacity = 0.5;
    if (controller.text.isNotEmpty) {
      String value = controller.text;
      inputCorrect = true;
      if (value.length < 2 || value.length > 63) {
        inputCorrect = false;
      }
      if (!RegExp(r'^[a-z0-9]+$').hasMatch(value)) {
        inputCorrect = false;
      }
      opacity = inputCorrect ? 1.0 : 0.5;
    } else {
      opacity = 0.5;
    }
  
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().wallet_fio_address),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
        child: Column(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n().wallet_fio_address,
                    style:
                        context.h3().copyWith(color: context.cvColors().textDisable),
                  ),
                  const SizedBox(
                    height: 10,
                  ),
                  Container(
                    padding: const EdgeInsets.only(left: 16, right: 16),
                    height: 46,
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(3),
                        color: context.cvColors().inputBackground),
                    child: Row(
                      children: [
                        Expanded(
                            child: TextField(
                          onChanged: (value) {
                            setState(() {});
                          },
                          decoration: const InputDecoration(border: InputBorder.none),
                          style: context.h7().copyWith(fontWeight: FontWeight.w500),
                          controller: controller,
                        ),
                        ),
                        Text(
                          widget.domain,
                          style: context.h7().copyWith(
                              color: context.cvColors().textSecond,
                              fontWeight: FontWeight.w400),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(
                    height: 5,
                  ),
                  inputCorrect
                      ? const SizedBox()
                      : Text(
                          context.l10n().wallet_fio_error_desc,
                          style: context.h5().copyWith(color: context.cvColors().red),
                        ),
                  const SizedBox(
                    height: 10,
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    color: context.cvColors().mainA10,
                    child: Text(
                      context.l10n().wallet_fio_desc,
                      style: context.h4().copyWith(color: context.cvColors().main),
                    ),
                  )
                ],
              ),
            ),
            InkWell(
                onTap: () {
                  logger.i('onTap');
                  if (opacity >= 1.0) {
                    registerFIO();
                  }
                },
                child: Opacity(
                  opacity: opacity,
                  child: Container(
                    height: 40,
                    decoration: BoxDecoration(
                        color: context.cvColors().main,
                        borderRadius:
                            const BorderRadius.all(Radius.circular(5))),
                    child: Center(
                      child: Text(
                        context.l10n().jc_register,
                        style: context.h2().copyWith(
                            color: context.cvColors().textBlack,
                            fontWeight: FontWeight.w400),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void registerFIO() async {
    String domain = controller.text;
    String id = widget.id;
    MSXLoading.show();
    try {
      final address = await MSXWalletsReposity().registerFIO(id, domain);
      MSXLoading.dismiss();
      // ignore: use_build_context_synchronously
      Navigator.pop(context, address.address ?? '');
    } catch (e) {
      MSXLoading.dismiss();
      Navigator.pop(context);
    }
  }
}
