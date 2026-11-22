import 'package:msx/msx_user_center/msx_repository/msx_user_center_repository.dart';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:flutter_svg/svg.dart';

import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';
import 'package:msx/generated/jc_assets.dart';

Future showEditNickNameDialog(BuildContext context,
    {required String inputString, int? updateTimes}) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
      builder: (context) {
        //防止键盘遮挡输入框和dialog
        return WillPopScope(
            child: AnimatedPadding(
              padding: MediaQuery.of(context).viewInsets,
              duration: const Duration(milliseconds: 50),
              child: MSXEditNickNameDialog(
                  initTextString: inputString, updateTimes: updateTimes),
            ),
            onWillPop: () async => true);
      });
}

class MSXEditNickNameDialog extends StatefulWidget {
  final String initTextString;
  final int? updateTimes;

  const MSXEditNickNameDialog(
      {super.key, required this.initTextString, this.updateTimes});

  @override
  State<StatefulWidget> createState() => MSX_EditNickNameState();
}

class MSX_EditNickNameState extends State<MSXEditNickNameDialog> {
  final _profileRepository = MSXUserCenterRepository();

  late final TextEditingController _controller;

  int textLength = -1;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _controller.text = widget.initTextString;
    _controller.addListener(() {
      setState(() {
        textLength = _controller.text.length;
      });
    });
  }

  @override
  void dispose() {
    super.dispose();
    _controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _bodyWidget();
  }

  Widget _bodyWidget() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(10)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 13),
              child: Column(
                children: [
                  MSXCommonDialogHeaderWidget(
                    title: context.l10n().copytrade_nickname_settings,
                    isShowCloseBtn: true,
                  ),
                  const SizedBox(
                    height: 12,
                  ),
                  Container(
                    decoration: BoxDecoration(
                        color: context.cvColors().bgSecond,
                        borderRadius: BorderRadius.circular(8)),
                    child: Row(
                      children: [
                        Expanded(
                            child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: TextField(
                            controller: _controller,
                            decoration: InputDecoration(
                                hintText:
                                    context.l10n().copytrade_input_nickname,
                                hintStyle: context.font16().copyWith(
                                    color: context
                                        .cvColors()
                                        .textIconCommonQuaternary),
                                border: InputBorder.none,
                                counterText: ""),
                            maxLength: 20,
                            style: context.font16().copyWith(
                                color:
                                    context.cvColors().textFirst),
                          ),
                        )),
                        Offstage(
                          offstage: textLength == 0,
                          child: InkWell(
                            onTap: () {
                              _controller.text = "";
                            },
                            child: SvgPicture.asset(
                                width: 25,
                                height: 25,
                                context.asset(
                                    MsximageAsset.assetSvgMsxIconsSearchCleanIcon,
                                    noDark: true),
                                colorFilter: ColorFilter.mode(
                                    context.cvColors().textFirst,
                                    BlendMode.srcATop)),
                          ),
                        ),
                        const SizedBox(
                          width: 16,
                        ),
                      ],
                    ),
                  )
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              context
                  .l10n()
                  .nickname_update_tips
                  .format([widget.updateTimes.toString()]),
              style: context.font12().copyWith(
                  color: context.cvColors().textSecond,
                  height: 1.5),
            ),
          ),
          const SizedBox(
            height: 14,
          ),
          InkWell(
            onTap: () {
              if ((widget.updateTimes ?? 0) > 0) {
                _updateNickName();
              }
            },
            child: Container(
              height: 48,
              margin: const EdgeInsets.symmetric(horizontal: 20),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  color: (widget.updateTimes ?? 0) > 0
                      ? context.cvColors().main
                      : context.cvColors().mainA40),
              child: Text(
                context.l10n().jc_sure,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 16,
                    color: context.cvColors().textWhite,
                    fontWeight: MSXFontWeightXT.medium2),
              ),
            ),
          ),
          SizedBox(
            height: Platform.isAndroid ? 20 : 32,
          ),
        ],
      ),
    );
  }

  void _updateNickName() {
    MSXLoading.show();
    _profileRepository
        .setNickName(name: _controller.text.toString())
        .then((value) {
      MSXLoading.dismiss();
      XCMToast.success(context.l10n().success);
      Navigator.of(context).pop({"needRefresh": true});
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
    });
  }
}
