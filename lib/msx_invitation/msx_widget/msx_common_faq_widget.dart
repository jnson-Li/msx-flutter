import 'dart:io';

import 'package:collection/collection.dart';
import 'package:easy_rich_text/easy_rich_text.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_divider_line.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_invitation/msx_invitation_main.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXCommonFaqWidget extends StatelessWidget {
  final List<MSXBodyWidgetBean> faqList;
  final String? targetString; //特殊字符，可以产生点击事件

  const MSXCommonFaqWidget({super.key, required this.faqList, this.targetString});

  @override
  Widget build(BuildContext context) {
    return _bodyWidget3(context, faqList, targetString);
  }

  //不同状态的公共widget
  Widget _bodyWidget3(BuildContext context, List<MSXBodyWidgetBean> widgetList,
      String? targetString) {
    List<Widget> widget = [];
    widget.add(Align(
      alignment: Alignment.bottomLeft,
      child: Text("FAQ",
          style: context.cvColors().textFirst.s20W700),),
    );
    widget.add(const SizedBox(height: 16));
    widgetList.forEachIndexed((index, value) {
      widget.add(MSXFAQItemWidget(
          mIndex: index + 1,
          mTitle: value.title,
          mContent: value.content,
          targetString: targetString));
      // 在最后一个项目后不添加分割线
      if (index < widgetList.length - 1) {
        widget.add(const MSXCommonDividerLine());
      }
    });
    return Padding(
        padding: const EdgeInsets.only(left: 20,right: 20,top: 20,bottom: 8), child: Column(children: widget));
  }
}

class MSXFAQItemWidget extends StatefulWidget {
  final int mIndex;
  final String mTitle;
  final String mContent;
  final String? targetString;

  const MSXFAQItemWidget(
      {super.key,
        required this.mIndex,
        required this.mTitle,
        required this.mContent,
        this.targetString});

  @override
  State<MSXFAQItemWidget> createState() => MSX_FAQState();
}

class MSX_FAQState extends State<MSXFAQItemWidget> {
  var faqExpand = false;

  @override
  Widget build(BuildContext context) {
    return _littleWidget3(
        context, widget.mIndex, widget.mTitle, widget.mContent);
  }

  Widget _littleWidget3(
      BuildContext context, int index, String title, String content) {
    var expandIcon = SvgPicture.asset(
      MsximageAsset.assetSvgMsxInvitationInviteFaqAdd,
      width: 20,
      height: 20,
      colorFilter: ColorFilter.mode(
          context.cvColors().textFirst, BlendMode.srcATop),
    );
    var foldIcon = SvgPicture.asset(
      MsximageAsset.assetSvgMsxInvitationInviteFaqSub,
      width: 20,
      height: 20,
      colorFilter: ColorFilter.mode(
          context.cvColors().textFirst, BlendMode.srcATop),
    );
    return AnimatedContainer(
        duration: const Duration(seconds: 5),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.only(bottom: 16, top: 16),
        child: InkWell(
          onTap: () {
            setState(() {
              faqExpand = !faqExpand;
            });
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(title,
                        style:
                        context.cvColors().textFirst.s16W500),
                  ),
                  const SizedBox(width: 16),
                  faqExpand ? foldIcon : expandIcon
                ],
              ),
              _expandWidget(content, widget.targetString)
              // Offstage(offstage: !faqExpand, child: _expandWidget(content))
            ],
          ),
        ));
  }

  Widget _expandWidget(String content, String? targetString) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      child: faqExpand
          ? Column(
        children: [
          const SizedBox(
            height: 12,
          ),
          EasyRichText(content,
              patternList: [
                EasyRichTextPattern(
                    targetString: targetString ?? "",
                    recognizer: TapGestureRecognizer()
                      ..onTap = () {
                        context.push("/invitation-partner");
                      },
                    style: TextStyle(
                        color: context.cvColors().main,
                        fontSize: Platform.isAndroid ? 12 : 13,
                        fontWeight: FontWeight.w400)
                )
              ],
              defaultStyle:
              context.font14().copyWith(
                  fontWeight: FontWeight.w400,
                  height: 1.5,
                  color: context.cvColors().textSecond
              )
          )
        ],
      )
          : Container(),
    );
  }
}
