import 'package:msx/msx_performance/msx_performance_page_route.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';

import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_smh_time_axis_list.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCSMHTimeAxisModel {
  //
  String? firstTitle;
  //
  String? secondTitle;
  //
  String? time;
  //
  bool? isSelected;

  MSXJCSMHTimeAxisModel({
    this.firstTitle,
    this.secondTitle,
    this.time,
    this.isSelected,
  });
}

class MSXJCSMHTimeAxisWidget extends ConsumerStatefulWidget {
  const MSXJCSMHTimeAxisWidget({
    super.key,
    this.isShowTitle = true,
    required this.items,
  });

  final bool isShowTitle;
  //
  final List<MSXJCSMHTimeAxisModel> items;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCSMHTimeAxisWidgetState();
  }
}

class MSX_JCSMHTimeAxisWidgetState extends ConsumerState<MSXJCSMHTimeAxisWidget> {
  @override
  Widget build(BuildContext context) {
    return _buildContextWidget();
  }

  Widget _buildContextWidget() {
    List<Widget> columnChildren = [];
    if (widget.isShowTitle) {
      final rightTitleWidget = InkWell(
        onTap: () {
          Navigator.push(
            context,
            MSXPerformancePageRoute(builder: (context) => const MSXJCSmhTimeAxisListPage()),
          );
        },
        child: Row(
          children: [
            Text(
                context.l10n().show_all,
                style: context.h4().copyWith(
                  color: context.cvColors().main,
                  fontWeight: FontWeight.w600,
                  height: 1,
                ),
                strutStyle: const StrutStyle(
                  forceStrutHeight: true,
                )
            ),
            const SizedBox(
              width: 4,
            ),
            SvgPicture.asset(
              MsximageAsset.assetSvgMsxFinanceArrowRight,
              height: 10,
              colorFilter: ColorFilter.mode(
                  context.cvColors().main,
                  BlendMode.srcATop
              ),
            )
          ],
        ),
      );
      columnChildren.add(
        rowTwoTitleWidget(
          context: context,
          leftTitle: context.l10n().time_axis,
          rightWidget: rightTitleWidget,
        ),
      );
      columnChildren.add(
        const SizedBox(
          height: 20,
        ),
      );
    }
    columnChildren.add(
      _timeAxisListWidget(),
    );
    return Container(
      margin: const EdgeInsets.only(top: 24, bottom: 34),
      child: Column(
        children: columnChildren,
      ),
    );
  }

  Widget _timeAxisListWidget() {
    List<Widget> columnChildren = [];
    for (int index = 0; index < widget.items.length; index++) {
      MSXJCSMHTimeAxisModel model = widget.items[index];
      columnChildren.add(
        MSXJCSMHTimeAxisCell(model: model, isLast: index == widget.items.length - 1),
      );
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: columnChildren,
    );
  }
}

// ---------- ----------
class MSXJCSMHTimeAxisCell extends ConsumerStatefulWidget {
  const MSXJCSMHTimeAxisCell({
    super.key,
    required this.model,
    required this.isLast,
    this.padding = 0,
  });

  //
  final MSXJCSMHTimeAxisModel model;
  //
  final bool isLast;
  //
  final double padding;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCSMHTimeAxisCellState();
  }
}

class MSX_JCSMHTimeAxisCellState extends ConsumerState<MSXJCSMHTimeAxisCell> {
  @override
  Widget build(BuildContext context) {
    return _timeAxisCellWidget(
      firstTitle: widget.model.firstTitle,
      secondTitle: widget.model.secondTitle,
      value: widget.model.time,
      isSelected: widget.model.isSelected,
      isLast: widget.isLast,
    );
  }

  Widget _timeAxisCellWidget({
    required String? firstTitle,
    required String? secondTitle,
    required String? value,
    required bool? isSelected,
    bool isLast = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(left: widget.padding, right: widget.padding),
      child: SizedBox(
        width: kJCScreenUtil.screenWidth - 16 * 2,
        height: 10 + 2 + 44 + 2,
        child: Row(
          children: [
            // 左边的图标和线
            Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 10,
                  height: 10,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isSelected == true ? context.cvColors().mainA40 : context.cvColors().textIconCommonAuxiliary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Container(
                    width: 4,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isSelected == true ? context.cvColors().main : context.cvColors().textIconCommonQuaternary,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                Visibility(
                  visible: !isLast,
                  child: Container(
                    width: 2,
                    height: 44,
                    margin: const EdgeInsets.only(top: 2, left: 4),
                    decoration: BoxDecoration(
                      color: isSelected == true ? context.cvColors().mainA40 : context.cvColors().textIconCommonAuxiliary,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(
              width: 10,
            ),
            // 进程和时间
            Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    firstTitle ?? "",
                    style: context.h4().copyWith(
                      color: isSelected == true ? context.cvColors().main : context.cvColors().textDisable,
                      fontWeight: FontWeight.w400,
                      height: 1,
                    ),
                    strutStyle: const StrutStyle(
                      forceStrutHeight: true,
                    )
                ),
                const SizedBox(
                  height: 10,
                ),
                Text(
                    secondTitle ?? "",
                    style: context.h4().copyWith(
                      color: isSelected == true ? context.cvColors().main : context.cvColors().textDisable,
                      fontWeight: FontWeight.w400,
                      height: 1,
                    ),
                    strutStyle: const StrutStyle(
                      forceStrutHeight: true,
                    )
                ),
              ],
            ),
            const Expanded(child: SizedBox()),
            Align(
              alignment: Alignment.topRight,
              child: Text(
                  value ?? "",
                  style: context.h4().copyWith(
                    color: isSelected == true ? context.cvColors().main : context.cvColors().textDisable,
                    fontWeight: FontWeight.w400,
                    height: 1,
                  ),
                  strutStyle: const StrutStyle(
                    forceStrutHeight: true,
                  )
              ),
            ),
          ],
        ),
      ),
    );
  }
}
