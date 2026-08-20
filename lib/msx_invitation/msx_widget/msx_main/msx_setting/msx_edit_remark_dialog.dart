import 'dart:io';

import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:flutter_svg/svg.dart';

import 'package:msx/msx_apis/msx_invitation/msx_invitation_repository.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/generated/jc_assets.dart';

Future showEditRemarkDialog(BuildContext context, String inputString, num? id) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (context) {
        //防止键盘遮挡输入框和dialog
        return WillPopScope(
            child: AnimatedPadding(
              padding: MediaQuery.of(context).viewInsets,
              duration: const Duration(milliseconds: 50),
              child: MSXEditRemarkDialog(initTextString: inputString, id: id),
            ),
            onWillPop: () async => true);
      });
}

class MSXEditRemarkDialog extends StatefulWidget {
  final String initTextString;
  final num? id;

  const MSXEditRemarkDialog(
      {super.key, required this.initTextString, required this.id});

  @override
  State<StatefulWidget> createState() => MSX_EditRemarkCodeState();
}

class MSX_EditRemarkCodeState extends State<MSXEditRemarkDialog> with WidgetsBindingObserver{
  final _invitationRepository = MSXInvitationRepository();

  late final TextEditingController _controller;
  // 创建 FocusNode 用于监听焦点状态
  final FocusNode _focusNode = FocusNode();
  bool isShowKeyboard=false;
  var _textLength = 0;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _controller.text = widget.initTextString;
    _controller.addListener(() {
      setState(() {
        _textLength = _controller.text.length;
      });
    });
    //初始化
    WidgetsBinding.instance.addObserver(this);

  }
  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      setState(() {
        if (MediaQuery
            .of(context)
            .viewInsets
            .bottom == 0) {
          //关闭键盘
          isShowKeyboard=false;
        } else {
          //显示键盘
          isShowKeyboard=true;
        }
      });
    });
  }
  @override
  void dispose() {
    super.dispose();
    _controller.dispose();
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  Widget build(BuildContext context) {
    return _bodyWidget();
  }

  Widget _bodyWidget() {
    return SingleChildScrollView(
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
              child: Column(
                children: [
                  Center(
                    child: SvgPicture.asset(
                      context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
                      width: 33,
                      height: 4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // 标题和关闭按钮
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        context.l10n().remark,
                        style: context.h10().copyWith(
                          color: context.cvColors().textFirst,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      InkWell(
                        onTap: () {
                          Navigator.of(context).pop();
                        },
                        child: Icon(
                          Icons.close,
                          size: 24,
                          color: context.cvColors().textFirst,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(
                    height: 12,
                  ),
                  Container(
                    decoration: BoxDecoration(
                        border: _focusNode.hasFocus? Border.all(
                            width: 2.0,
                            color: context.cvColors().textFirst):null,
                        color: context.cvColors().inputBackground,
                        borderRadius: BorderRadius.circular(8)),
                    child: Row(
                      children: [
                        Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: TextField(
                                controller: _controller,
                                focusNode: _focusNode,
                                style: context.h7().copyWith(
                                  fontWeight: MSXUIConstants.fontWeight500,
                                  color: context.cvColors().textFirst,
                                ),
                                decoration: const InputDecoration(
                                    border: InputBorder.none, counterText: ""),
                                maxLength: 20,
                              ),
                            )),
                        Offstage(
                          offstage: _controller.text.isEmpty,
                          child: InkWell(
                            onTap: () {
                              _controller.text = "";
                            },
                            child: Image.asset(
                                width: 15,
                                height: 15,
                                context.asset(
                                    MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
                          ),
                        ),
                        const SizedBox(
                          width: 16,
                        ),
                        Text("$_textLength/20",
                        style: context.h7().copyWith(
                          fontWeight: MSXUIConstants.fontWeight500,
                          color: context.cvColors().textFirst,
                        ),),
                        const SizedBox(
                          width: 16,
                        )
                      ],
                    ),
                  )
                ],
              ),
            ),
          ),
          const SizedBox(
            height: 30,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                    child: InkWell(
                      onTap: () {
                        Navigator.of(context).pop();
                      },
                      child: Container(
                        height: 48,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            color: context.cvColors().blackWhiteA8),
                        child: Text(
                          context.l10n().cancel,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 16,
                              color: context.cvColors().textFirst,
                              fontWeight: MSXFontWeightXT.medium),
                        ),
                      ),
                    )),
                const SizedBox(width: 10),
                Expanded(
                    child: InkWell(
                      onTap: () {
                        _updateRemark(widget.id);
                      },
                      child: Container(
                        height: 48,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            color: context.cvColors().textFirst),
                        child: Text(
                          context.l10n().save,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 16,
                              color: context.cvColors().textInverseMain,
                              fontWeight: MSXFontWeightXT.medium),
                        ),
                      ),
                    ))
              ],
            ),
          ),
          SizedBox(
            height: Platform.isAndroid?12:(isShowKeyboard?12:24),
          ),
        ],
      ),
    );
  }

  void _updateRemark(num? id) {
    _invitationRepository
        .updateRemark(id, _controller.text.toString())
        .then((value) {
      XCMToast.success(context.l10n().success);
      Navigator.of(context).pop({"needRefresh": true});
    }).onError((error, stackTrace) {});
  }
}
