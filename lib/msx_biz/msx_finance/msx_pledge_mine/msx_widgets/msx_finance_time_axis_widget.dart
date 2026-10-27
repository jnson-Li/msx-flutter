
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';

import 'package:msx/msx_widgets/msx_vertica_dashed_line.dart';

class MSXJCFinanceTimeAxisModel {
  //
  String? title;
  //
  String? time;

  MSXJCFinanceTimeAxisModel({
    this.title,
    this.time,
  });
}

class MSXJCFinanceTimeAxisWidget extends ConsumerStatefulWidget {
  const MSXJCFinanceTimeAxisWidget({
    super.key,
    this.title,
    required this.items,
  });

  final String? title;
  //
  final List<MSXJCFinanceTimeAxisModel> items;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCFinanceTimeAxisWidgetState();
  }
}

class MSX_JCFinanceTimeAxisWidgetState
    extends ConsumerState<MSXJCFinanceTimeAxisWidget> {
  @override
  Widget build(BuildContext context) {
    return _buildContextWidget();
  }

  Widget _buildContextWidget() {
    List<Widget> columnChildren = [];
    if (widget.title != null) {
      columnChildren.add(
        rowTwoTitleWidget(
            context: context,
            leftTitle: widget.title ?? context.l10n().time_axis,
            leftTitleStyle: context.font16().copyWith(
                  color: context.cvColors().textFirst,
                  fontWeight: FontWeight.w500,
                  height: 1,
                )),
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
      margin: const EdgeInsets.only(top: 24, bottom: 0),
      child: Column(
        children: columnChildren,
      ),
    );
  }

  Widget _timeAxisListWidget() {
    List<Widget> columnChildren = [];
    for (int index = 0; index < widget.items.length; index++) {
      MSXJCFinanceTimeAxisModel model = widget.items[index];
      columnChildren.add(
        _timeAxisCellWidget(
          title: model.title,
          value: model.time,
          isLast: index == widget.items.length - 1,
        ),
      );
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: columnChildren,
    );
  }

  Widget _timeAxisCellWidget({
    String? title,
    String? value,
    bool isLast = false,
  }) {
    return SizedBox(
      height: 10 + 2 + 24 + 2,
      child: Row(
        children: [
          // 左边的图标和线
          Container(
            margin: const EdgeInsets.only(top: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 10,
                  height: 10,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    // color: context.cvColors().mainA40,
                    color: context.cvColors().textFirst,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Container(
                    width: 4,
                    height: 4,
                    decoration: BoxDecoration(
                      // color: context.cvColors().main,
                      color: context.cvColors().textFirst,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                //两个点见的轴线
                // Visibility(
                //   visible: !isLast,
                //   child: Container(
                //     width: 2,
                //     height: 44,
                //     margin: const EdgeInsets.only(top: 2, left: 4),
                //     decoration: BoxDecoration(
                //       color: context.cvColors().textFirst,
                //       borderRadius: BorderRadius.circular(2),
                //     ),
                //   ),
                // ),
                Visibility(
                  visible: !isLast,
                  child: Container(
                    margin: const EdgeInsets.only(top: 5, left: 5),
                    child: MSXVerticalDashedLine(
                      dashWidth: 2, // 每个点的长度
                      dashSpace: 2, // 点之间的间距
                      strokeWidth: 1, // 虚线的粗细
                      height: 17,
                      color: context.cvColors().textFirst,
                    ),
                  ),
                )
              ],
            ),
          )
          ,
          const SizedBox(
            width: 10,
          ),
          // 进程和时间
          Expanded(
              child:
              Container(
                margin: const EdgeInsets.only(bottom: 20),
                child: Row(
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
                    const Expanded(child: SizedBox()),
                    Text(value ?? "",
                        style: context.font14().copyWith(
                          color: context.cvColors().textFirst,
                          fontWeight: FontWeight.w500,
                          height: 1,
                        ),
                        strutStyle: const StrutStyle(
                          forceStrutHeight: true,
                        )),
                  ],
                ),
              )
          ),
        ],
      ),
    );
  }
}
