import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:scrollview_observer/scrollview_observer.dart';

///  代码来自 https://juejin.cn/post/7294884963631497254#heading-8
class MSXAzListIndexBar extends StatefulWidget {
  const MSXAzListIndexBar({
    super.key,
    required this.parentKey,
    required this.symbols,
    this.onSelectionUpdate,
    this.onSelectionEnd,
  });

  final GlobalKey parentKey;

  final List<String> symbols;

  final void Function(int index, Offset cursorOffset)? onSelectionUpdate;

  final void Function()? onSelectionEnd;

  @override
  State<MSXAzListIndexBar> createState() => MSX_AzListIndexBarState();
}

class MSX_AzListIndexBarState extends State<MSXAzListIndexBar> {
  ListObserverController observerController = ListObserverController();

  double observerOffset = 0;

  ValueNotifier<int> selectedIndex = ValueNotifier(-1);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onVerticalDragUpdate: _onGestureHandler,
      onVerticalDragDown: _onGestureHandler,
      onVerticalDragCancel: _onGestureEnd,
      onVerticalDragEnd: _onGestureEnd,
      child: ListViewObserver(
        controller: observerController,
        dynamicLeadingOffset: () => observerOffset,
        child: _buildListView(context),
      ),
    );
  }

  Widget _buildListView(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: selectedIndex,
      builder: (BuildContext context, int value, Widget? child) {
        return ListView.builder(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemCount: widget.symbols.length,
          itemBuilder: (context, index) {
            return Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(left: 5, right: 2),
                child: Container(
                  width: 18,
                  height: 18,
                  alignment: Alignment.center,
                  child: Text(
                    widget.symbols[index],
                    style: context.h6().copyWith(
                        color: context.cvColors().textFirst),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _onGestureHandler(dynamic details) async {
    double offset;
    if (details is DragUpdateDetails || details is DragDownDetails) {
      offset = details.localPosition.dy;
    } else {
      return;
    }
    observerOffset = offset;

    final observation = await observerController.dispatchOnceObserve(
      isDependObserveCallback: false,
    );
    final observeResult = observation.observeResult;
    if (observeResult == null) return;

    final firstChildModel = observeResult.firstChild;
    if (firstChildModel == null) return;
    final firstChildIndex = firstChildModel.index;
    selectedIndex.value = firstChildIndex;

    // 震动反馈
    HapticFeedback.selectionClick();

    final firstChildRenderObj = firstChildModel.renderObject;
    final firstChildRenderObjOffset = firstChildRenderObj.localToGlobal(
      Offset.zero,
      ancestor: widget.parentKey.currentContext?.findRenderObject(),
    );
    final cursorOffset = Offset(
      firstChildRenderObjOffset.dx,
      firstChildRenderObjOffset.dy + firstChildModel.size.width * 0.5,
    );
    widget.onSelectionUpdate?.call(
      firstChildIndex,
      cursorOffset,
    );
  }

  void _onGestureEnd([dynamic details]) {
    selectedIndex.value = -1;
    widget.onSelectionEnd?.call();
  }
}
