import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

///图片+横向的button
class MSXOneImageRowBtnWidget extends StatelessWidget {
  const MSXOneImageRowBtnWidget(
      {super.key,
      required this.leftClickCallback,
      required this.rightClickCallback,
      required this.imgPath,
      this.title,
      this.content,
      this.leftTxt,
      this.rightTxt,
      this.leftColor,
      this.rightColor});

  final VoidCallback leftClickCallback;
  final VoidCallback rightClickCallback;
  final String imgPath;
  final String? title;
  final String? content;
  final String? leftTxt;
  final String? rightTxt;
  final Color? leftColor;
  final Color? rightColor;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
        minimum: EdgeInsets.only(bottom: 20),
        maintainBottomViewPadding: true,
        child: SingleChildScrollView(
          child: Container(
            padding: EdgeInsets.only(left: 20, right: 20),
            child: Column(children: [
              Center(
                child: Container(
                  margin: EdgeInsets.only(top: 60),
                  width: 100,
                  height: 120,
                  child: SvgPicture.asset(
                    context.asset(
                      imgPath,
                    ),
                  ),
                ),
              ),
              const SizedBox(
                height: 20,
              ),
              Visibility(
                  visible: title != null,
                  child: Center(
                    child: Text(
                      textAlign: TextAlign.center,
                      title ?? "",
                      style: context
                          .font18()
                          .copyWith(fontWeight: FontWeight.w500),
                    ),
                  )),
              const SizedBox(
                height: 12,
              ),
              Visibility(
                  visible: content != null,
                  child: Center(
                    child: Text(
                      textAlign: TextAlign.center,
                      content ?? "",
                      style: context.font14().copyWith(
                            color: context.cvColors().textIconRebateHints,
                          ),
                    ),
                  )),
              const SizedBox(
                height: 28,
              ),
              _buildButton(context),
            ]),
          ),
        ));
  }

  Widget _buildButton(BuildContext context) {
    return Row(
      children: [
        Expanded(
            child: InkWell(
          onTap: leftClickCallback,
          child: Container(
            alignment: Alignment.center,
            height: 48,
            decoration: BoxDecoration(
                color: leftColor ?? context.cvColors().bgSecond,
                borderRadius: BorderRadius.circular(50)),
            child: Text(leftTxt ?? context.l10n().cancel,
                style: context.h2().copyWith(
                    fontSize: 16,
                    fontWeight: MSXFontWeightXT.medium,
                    color: leftColor ?? context.cvColors().textFirst)),
          ),
        )),
        const SizedBox(
          width: 16,
        ),
        Expanded(
            child: InkWell(
          onTap: rightClickCallback,
          child: Container(
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: rightColor ?? context.cvColors().main,
              borderRadius: BorderRadius.circular(50),
            ),
            child: Text(
              rightTxt ?? context.l10n().confirm,
              style: context.font16().copyWith(
                  fontWeight: FontWeight.w600,
                  color: context.cvColors().textInverseMain),
            ),
          ),
        )),
      ],
    );
  }
}
