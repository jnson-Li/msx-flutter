import 'dart:io';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXFinanceOneClickDialog extends StatelessWidget {
  const MSXFinanceOneClickDialog(
      {super.key, required this.enable, required this.onTap});

  final VoidCallback onTap;
  final bool enable;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              decoration:
                  BoxDecoration(borderRadius: BorderRadius.circular(10)),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                    16, 20, 16, Platform.isAndroid ? 20 : 32),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                            child: Text(
                          enable
                              ? context.l10n().close_one_click_financial
                              : context.l10n().open_one_click_financial,
                          style: context.h10().copyWith(
                              color: context.cvColors().textFirst),
                        )),
                        InkWell(
                          onTap: () {
                            Navigator.of(context).pop();
                          },
                          child: Image.asset(
                              width: 20,
                              height: 20,
                              context.asset(
                                  MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
                        )
                      ],
                    ),
                    const SizedBox(height: 20),
                    SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsxWalletsOneClickIcon)),
                    const SizedBox(
                      height: 18,
                    ),
                    Text(
                      context.l10n().utilize_funds_easily_profits,
                      textAlign: TextAlign.center,
                      style: context.h3().copyWith(fontWeight: MSXFontWeightXT.medium2),
                    ),
                    const SizedBox(
                      height: 40,
                    ),
                    Text(
                      enable
                          ? context.l10n().one_click_content1
                          : context.l10n().one_click_content2,
                      textAlign: TextAlign.start,
                      style: context.h3(),
                    ),
                    const SizedBox(
                      height: 18,
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        enable
                            ? context.l10n().one_click_content3
                            : context.l10n().one_click_content4,
                        textAlign: TextAlign.start,
                        style: context.h3(),
                      ),
                    ),
                    const SizedBox(
                      height: 63,
                    ),
                    Row(
                      children: [
                        Expanded(
                            child: _getItem(context,
                                select: false,
                                title: context.l10n().cancel, onTap: () {
                          context.popHybrid();
                        })),
                        const SizedBox(
                          width: 10,
                        ),
                        Expanded(
                            child: _getItem(context,
                                select: true,
                                title: enable
                                    ? context.l10n().confirm_closure
                                    : context.l10n().confirm_activation,
                                onTap: () {
                          context.popHybrid();
                          onTap.call();
                        })),
                      ],
                    ),
                  ],
                ),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _getItem(BuildContext context,
      {required bool select,
      required String title,
      required VoidCallback onTap}) {
    return InkWell(
      onTap: () {
        onTap.call();
      },
      child: Container(
        decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            borderRadius: BorderRadius.circular(5)),
        child: Container(
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: select
                  ? context.cvColors().main
                  : context.cvColors().bgButtonGray,
              borderRadius: BorderRadius.circular(5)),
          child: Text(
            title,
            style: context.h3().copyWith(
                fontWeight: MSXFontWeightXT.medium2,
                color: select
                    ? context.cvColors().textBlack
                    : context.cvColors().textFirst),
          ),
        ),
      ),
    );
  }
}



Future showFinanceOneClickDialog(BuildContext context,
    {required bool enable, required VoidCallback onTap}) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
      builder: (context) {
        return MSXFinanceOneClickDialog(
          enable: enable,
          onTap: onTap,
        );
      });
}

