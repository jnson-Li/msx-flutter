import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_tag_icon_widget.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCFinancePrizePoolTopModel {
  int? id;

  //
  String? title;

  //
  String? value;

  //
  bool isHot = false;

  //
  bool isSelected = false;

  // 是否不能选择
  bool isDisabled = false;

  // 不可选的提示
  String? disabledTips;

  // 是否为尊享
  bool isEnjoy;

  // 是否为VIP尊享
  bool isVipEnjoy;

  MSXJCFinancePrizePoolTopModel({
    this.id,
    this.title,
    this.value,
    this.isHot = false,
    this.isEnjoy = false,
    this.isVipEnjoy = false,
    this.isSelected = false,
    this.isDisabled = false,
    this.disabledTips,
  });
}

class MSXJCFinancePrizePoolTopWidget extends ConsumerStatefulWidget {
  const MSXJCFinancePrizePoolTopWidget({
    super.key,
    this.leftTitle,
    this.rightTitle,
    this.items,
    this.onTap,
  });

  ///
  final String? leftTitle;

  ///
  final String? rightTitle;

  ///
  final List<MSXJCFinancePrizePoolTopModel>? items;

  //
  final Function(MSXJCFinancePrizePoolTopModel)? onTap;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCFinancePrizePoolTopWidgetState();
  }
}

class MSX_JCFinancePrizePoolTopWidgetState extends ConsumerState<MSXJCFinancePrizePoolTopWidget> {
  @override
  Widget build(BuildContext context) {
    return _buildContextWidget();
  }

  Widget _buildContextWidget() {
    final item = widget.items?.firstOrNullWhere((e) => e.isSelected);
    return Container(
      margin: const EdgeInsets.only(top: 14),
      child: Column(
        children: [
          Row(
            children: [
              rowTwoTitleWidget(
                context: context,
                leftTitle: widget.leftTitle ?? "",
                leftTitleStyle: context.h3().copyWith(
                      color: context.cvColors().textFirst,
                      height: 1,
                    ),
                // rightTitle: widget.rightTitle ?? "",
              ),
              if (item?.isEnjoy == true || item?.isVipEnjoy == true) const SizedBox(width: 4),
              if (item?.isEnjoy == true) const MSXFinanceTagIconWidget(type: MSXFinanceTagIconType.enjoy_left),
              if (item?.isVipEnjoy == true) const MSXFinanceTagIconWidget(type: MSXFinanceTagIconType.vip_enjoy_left),
              const Spacer(),
              Text(widget.rightTitle ?? "",
                  style: context.h3().copyWith(
                        color: context.cvColors().textFirst,
                        // fontWeight: FontWeight.w600,
                        height: 1,
                      ),
                  strutStyle: const StrutStyle(
                    forceStrutHeight: true,
                  )),
            ],
          ),
          const SizedBox(
            height: 10,
          ),
          _prizePoolRowListWidget(),
        ],
      ),
    );
  }

  Widget _prizePoolRowListWidget() {
    if (widget.items == null) {
      return const SizedBox(
        height: 50,
      );
    }
    double childAspectRatio = 110 / 50;
    double prizePoolBtnSpace = 6.0;
    // int columnCount = 4;
    int columnCount = 3;
    double prizePoolBtnWidth =
        (kJCScreenUtil.screenWidth - prizePoolBtnSpace * (columnCount - 1) - 16 * 2) / columnCount;
    if (prizePoolBtnWidth > 95) {
      prizePoolBtnWidth = 110;
    }
    double prizePoolBtnheight = prizePoolBtnWidth / childAspectRatio;
    List<Widget> getData() {
      List<Widget> childrens = [];
      for (int index = 0; index < widget.items!.length; index++) {
        MSXJCFinancePrizePoolTopModel model = widget.items![index];
        childrens.add(
          _prizePoolBtnWidget(
              isSelected: model.isSelected,
              isHot: model.isHot,
              isDisabled: model.isDisabled,
              width: prizePoolBtnWidth,
              height: prizePoolBtnheight,
              title: model.title ?? "",
              value: model.value ?? "",
              disabledTips: model.disabledTips,
              onTap: () {
                widget.onTap!(model);
              }),
        );
      }
      return childrens;
    }

    // 计算有多少行
    int rowCount = (widget.items!.length / columnCount).ceil();
    double height = prizePoolBtnheight * rowCount + prizePoolBtnSpace * (rowCount - 1);
    return SizedBox(
      height: height,
      child: GridView.count(
        scrollDirection: Axis.vertical,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 3,
        //这固定三个
        padding: const EdgeInsets.all(0),
        crossAxisSpacing: prizePoolBtnSpace,
        // mainAxisSpacing: prizePoolBtnSpace,
        childAspectRatio: childAspectRatio,
        children: getData(),
      ),
    );
  }
  Widget _prizePoolBtnWidget({
    required double width,
    required double height,
    required String title,
    required String value,
    bool isSelected = false,
    bool isHot = false,
    bool isDisabled = false,
    GestureTapCallback? onTap,
    String? disabledTips,
  }) {
    return InkWell(
      onTap: () {
        onTap!();
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: width,
            height: 44,
            alignment: Alignment.center,
            // padding: const EdgeInsets.only(left: 5, right: 5),
            decoration: BoxDecoration(
              color: isSelected ? context.cvColors().textFirst : context.cvColors().bgFirst,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                  color: isSelected ? context.cvColors().textFirst : context.cvColors().borderSubtle,
                  width: isSelected ? 0 : 1),
            ),
            child: Container(
                padding: const EdgeInsets.only(left: 12, right: 12, top: 0, bottom: 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 火焰图标
                    if (isHot) ...[
                      SvgPicture.asset(
                        MsximageAsset.assetSvgMsxFinanceHotNew,
                        width: 12,
                        height: 12,
                      ),
                      const SizedBox(width: 4),
                    ],
                    // 文字内容
                    Flexible(
                      child: RichText(
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        text: TextSpan(
                          text: title,
                          style: context.font16().copyWith(
                            color: isSelected ? context.cvColors().textInverseMain : context.cvColors().textFirst,
                            fontWeight: FontWeight.w500,
                            height: 1,
                          ),
                          children: <TextSpan>[
                            TextSpan(
                              text: ' $value',
                              style: context.font12().copyWith(
                                color:
                                isSelected ? context.cvColors().textInverseMain : context.cvColors().textFirst,
                                fontWeight: FontWeight.w400,
                                height: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                )),
          ),
        ],
      ),
    );
  }

  bool _hasChinese(String text) {
    RegExp regExp = RegExp(r'[\u4e00-\u9fa5]'); // 匹配中文字符的正则表达式
    return regExp.hasMatch(text);
  }
}
