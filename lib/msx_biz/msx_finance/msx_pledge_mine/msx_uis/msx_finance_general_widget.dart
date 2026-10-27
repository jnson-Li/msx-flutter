import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCFinanceGeneralModel {
  //
  String? title;

  //
  String? value;

  //
  bool isShowInfo = false;

  MSXJCFinanceGeneralModel({
    this.title,
    this.value,
    this.isShowInfo = false,
  });
}

class MSXJCFinanceGeneralWidget extends ConsumerStatefulWidget {
  const MSXJCFinanceGeneralWidget({
    super.key,
    required this.title,
    required this.items,
    this.infoTap,
  });

  //
  final String title;

  //
  final List<MSXJCFinanceGeneralModel> items;

  //
  final Function(MSXJCFinanceGeneralModel)? infoTap;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCFinanceGeneralWidgetState();
  }
}

class MSX_JCFinanceGeneralWidgetState extends ConsumerState<MSXJCFinanceGeneralWidget> {
  @override
  Widget build(BuildContext context) {
    return _buildContextWidget();
  }

  Widget _buildContextWidget() {
    List<Widget> childrens = [
      rowTwoTitleWidget(
          context: context,
          leftTitle: widget.title,
          leftTitleStyle: context.font16().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: FontWeight.w500,
                height: 1,
              )),
    ];
    childrens.add(const SizedBox(
      height: 16,
    ));
    for (int index = 0; index < widget.items.length; index++) {
      MSXJCFinanceGeneralModel model = widget.items[index];
      childrens.add(
        _titleValueWidget(
          title: model.title,
          value: model.value,
          onTap: model.isShowInfo
              ? () {
                  widget.infoTap!(model);
                }
              : null,
        ),
      );
      if (index != widget.items.length - 1) {
        childrens.add(const SizedBox(
          height: 12,
        ));
      }
    }
    return Container(
      margin: const EdgeInsets.only(top: 24),
      child: Column(
        children: childrens,
      ),
    );
  }

  Widget _titleValueWidget({
    String? title,
    String? value,
    GestureTapCallback? onTap,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(title ?? "",
            style: context.font14().copyWith(
                  color: context.cvColors().textThird,
                  fontWeight: FontWeight.w400,
                  height: 1,
                ),
            strutStyle: const StrutStyle(
              forceStrutHeight: true,
            )),
        onTap != null
            ? InkWell(
                onTap: onTap,
                child: Container(
                  margin: const EdgeInsets.only(left: 2),
                  child: getSvgPicture(
                    context: context,
                    imagePath: MsximageAsset.assetSvgMsxFinanceInfo,
                    size: 14,
                  ),
                ),
              )
            : const SizedBox(),
        const Expanded(child: SizedBox()),
        Expanded(
            child: Text(value ?? "",
                textAlign: TextAlign.right,
                overflow: TextOverflow.ellipsis,
                style: context.h3().copyWith(
                      color: context.cvColors().textFirst,
                      fontWeight: FontWeight.w400,
                      height: 1,
                    ),
                strutStyle: const StrutStyle(
                  forceStrutHeight: true,
                ))),
      ],
    );
  }
}
