import 'package:dartx/dartx_io.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_pay/msx_card/msx_model/msx_cexcard_model.dart';

class MSXCommonQuestionWidget extends StatelessWidget {
  final List<MSXQuestionBean> quesList;

  const MSXCommonQuestionWidget({
    super.key,
    required this.quesList,
  });

  @override
  Widget build(BuildContext context) {
    return _bodyWidget3(context, quesList);
  }

  //不同状态的公共widget
  Widget _bodyWidget3(BuildContext context, List<MSXQuestionBean> widgetList) {
    List<Widget> widget = [];

    widgetList.forEachIndexed((value, index) {
      widget.add(MSXQuesItemWidget(
          mIndex: index, mTitle: value.title, mContent: value.content));
    });
    return Padding(
        padding: const EdgeInsets.only(left: 16, right: 16, bottom: 30),
        child: Column(children: widget));
  }
}

class MSXQuesItemWidget extends StatefulWidget {
  final int mIndex;
  final String mTitle;
  final String mContent;

  const MSXQuesItemWidget(
      {super.key,
      required this.mIndex,
      required this.mTitle,
      required this.mContent});

  @override
  State<MSXQuesItemWidget> createState() => MSX_QuesState();
}

class MSX_QuesState extends State<MSXQuesItemWidget> {
  var expand = false;

  @override
  Widget build(BuildContext context) {
    return _littleWidget3(
        context, widget.mIndex, widget.mTitle, widget.mContent);
  }

  Widget _littleWidget3(
      BuildContext context, int index, String title, String content) {
    return AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: InkWell(
          onTap: () {
            setState(() {
              expand = !expand;
            });
          },
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: context.cvColors().textFirst.s14W500,
                    ),
                  ),
                  const SizedBox(width: 16),
                  expand
                      ? SvgPicture.asset(
                          width: 20,
                          height: 20,
                          context.asset(MsximageAsset.assetSvgMsxJucardJcJucardQaExpand,
                              noDark: true),
                          colorFilter: ColorFilter.mode(
                            context.cvColors().textFirst,
                            BlendMode.srcIn,
                          ),
                        )
                      : SvgPicture.asset(
                          width: 20,
                          height: 20,
                          context.asset(MsximageAsset.assetSvgMsxJucardJcJucardQaUnexpand,
                              noDark: true),
                          colorFilter: ColorFilter.mode(
                            context.cvColors().textFirst,
                            BlendMode.srcIn,
                          ),
                        )
                ],
              ),
              _expandWidget(content)
            ],
          ),
        ));
  }

  Widget _expandWidget(String content) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      child: expand
          ? Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(content,
                  style: context.cvColors().textSecond.s12W400),
            )
          : Container(),
    );
  }
}
