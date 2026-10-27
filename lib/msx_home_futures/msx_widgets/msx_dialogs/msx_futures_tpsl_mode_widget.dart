import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

void showTpSlModeDialog(
    {required BuildContext context, required bool isShowCheckbox}) {
  showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      transitionDuration: const Duration(milliseconds: 300),
      transitionBuilder: (context, animation1, animation2, child) {
        return ScaleTransition(
            scale: Tween(begin: 0.0, end: 1.0).animate(CurvedAnimation(
                parent: animation1, curve: Curves.linearToEaseOut)),
            child: child);
      },
      pageBuilder: (BuildContext context, Animation<double> animation,
          Animation<double> secondaryAnimation) {
        return Dialog(
          shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(16))),
          backgroundColor: context.cvColors().bgFirst,
          child: Padding(
              padding: const EdgeInsets.all(20),
              child: MSXJCFuturesTpSlModeWidget(isShowCheckbox: isShowCheckbox)),
        );
      });
}

class MSXJCFuturesTpSlModeWidget extends ConsumerStatefulWidget {
  const MSXJCFuturesTpSlModeWidget({
    super.key,
    required this.isShowCheckbox,
  });

  final bool isShowCheckbox;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSXJCFuturesTpSlModeWidgetState();
}

class MSXJCFuturesTpSlModeWidgetState
    extends ConsumerState<MSXJCFuturesTpSlModeWidget> {
  bool _isSelected = false;
  // 获取本地缓存
  // final _localDataStore = LocalDataStore();

  @override
  Widget build(BuildContext context) {
    List<Widget> columnChildren = [
      // 止盈止损模式
      Center(
        child: Text(
          context.l10n().futures_stop_loss_mode,
          textAlign: TextAlign.center,
          style: context.font16().medium(),
        ),
      ),
      const SizedBox(
        height: 28,
      ),
      // 固定数量
      Text(
        context.l10n().futures_partial_positions,
        textAlign: TextAlign.left,
        style: context.font14().medium(),
      ),
      const SizedBox(
        height: 6,
      ),
      // 仅针对仓位的固定数量。当仓位数量发生变化时，止盈止损委托数量不变。该模式下允许设置多个止盈止损。
      Text(
        context.l10n().futures_fixed_quantity_content,
        textAlign: TextAlign.left,
        style: context.font14().regular().copyWith(
            color: context.cvColors().textSecond, height: 1.5),
      ),
      const SizedBox(
        height: 20,
      ),
      // 全部仓位
      Text(
        context.l10n().futures_all_position,
        textAlign: TextAlign.left,
        style: context.font14().medium(),
      ),
      const SizedBox(
        height: 6,
      ),
      // 针对整个仓位。当仓位数量发生变化时，止盈止损委托数量将随之改变。当价格达到触发价时，将以市价平仓。该模式下仅允许设置一个止盈止损。
      Text(
        context.l10n().futures_all_position_content,
        textAlign: TextAlign.left,
        style: context.font14().regular().copyWith(
            color: context.cvColors().textSecond, height: 1.5),
      ),
      const SizedBox(
        height: 10,
      ),
      // 如果仓位数量超过市价委托单笔最大数量限制，或触发时保证金不足，将导致委托失败。
      Text(
        context.l10n().futures_stop_loss_content,
        textAlign: TextAlign.left,
        style: context.font14().regular().copyWith(
            color: context.cvColors().textSecond, height: 1.5),
      ),
      const SizedBox(
        height: 20,
      ),
    ];

    if (widget.isShowCheckbox) {
      columnChildren.add(
        Container(
          height: 24,
          alignment: Alignment.centerLeft,
          child: MSXCheckboxView(
            size: 14,
            value: _isSelected,
            title: context.l10n().futures_no_more_prompts,
            textStyle: context
                .font12()
                .copyWith(color: context.cvColors().textSecond),
            onChanged: (value) {
              setState(() {
                _isSelected = !_isSelected;

                MSXMMKVUtil.setBool(kJCFuturesTpSlModeWidget, _isSelected);
              });
            },
          ),
        ),
      );
      columnChildren.add(
        const SizedBox(
          height: 20,
        ),
      );
    }

    columnChildren.add(
      _bottomButtonWidget(),
    );

    return SizedBox(
      width: 300,
      // color: context.cvColors().bgFirst,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: columnChildren,
      ),
    );
  }

  Widget _bottomButtonWidget() {
    // return InkWell(
    //   onTap: () {
    //     Navigator.of(context).pop();
    //   },
    //   child: Container(
    //     width: double.infinity,
    //     height: 32,
    //     alignment: Alignment.center,
    //     margin: const EdgeInsets.only(bottom: 0.0),
    //     decoration: BoxDecoration(
    //       color: context.cvColors().main,
    //       borderRadius: BorderRadius.circular(5),
    //     ),
    //     child: Text(
    //       context.l10n().i_know,
    //       style: context.h2().copyWith(
    //             fontWeight: FontWeight.w600,
    //             color: context.cvColors().textBlack,
    //             height: 1,
    //           ),
    //     ),
    //   ),
    // );
    return MSXCommonButton(
      context.l10n().i_know,
      btnStyle: MSXCommonButtonStyle.black,
      height: 48,
      borderRadius: 24,
      onTap: () {
        Navigator.of(context).pop();
      },
    );
  }
}
