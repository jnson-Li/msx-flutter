import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

class MSXDraggableListView<T> extends StatefulWidget {
  final List<T> items;
  final Widget Function(BuildContext, T, bool isDragging) itemBuilder;
  final void Function(int oldIndex, int newIndex) onReorder;

  const MSXDraggableListView({
    super.key,
    required this.items,
    required this.itemBuilder,
    required this.onReorder,
  });

  @override
  State<MSXDraggableListView<T>> createState() => MSX_DraggableListViewState<T>();
}

class MSX_DraggableListViewState<T> extends State<MSXDraggableListView<T>> {
  int? _draggingIndex;

  @override
  Widget build(BuildContext context) {
    return ReorderableListView.builder(
      physics: NeverScrollableScrollPhysics(),
      itemCount: widget.items.length,
      onReorder: (oldIndex, newIndex) {
        setState(() => _draggingIndex = null);
        widget.onReorder(oldIndex, newIndex);
      },
      buildDefaultDragHandles: true,
      itemBuilder: (context, index) {
        final item = widget.items[index];
        return MSX_DragItemWrapper(
          key: ValueKey(index),
          index: index,
          isDragging: _draggingIndex == index,
          onDragStart: () {
            setState(() => _draggingIndex = index);
          },
          onDragCancel: () {
            setState(() => _draggingIndex = null);
          },
          child: widget.itemBuilder(context, item, _draggingIndex == index),
        );
      },
    );
  }
}

class MSX_DragItemWrapper extends StatefulWidget {
  final int index;
  final bool isDragging;
  final VoidCallback onDragStart;
  final VoidCallback onDragCancel;
  final Widget child;

  const MSX_DragItemWrapper({
    super.key,
    required this.index,
    required this.isDragging,
    required this.onDragStart,
    required this.onDragCancel,
    required this.child,
  });

  @override
  State<MSX_DragItemWrapper> createState() => MSX_DragItemWrapperState();
}

class MSX_DragItemWrapperState extends State<MSX_DragItemWrapper> {
  LongPressGestureRecognizer? _longPress;
  Offset? _longPressStartPos;
  Timer? longPressTimer;


  @override
  void initState() {
    super.initState();

    _longPress = LongPressGestureRecognizer()
      ..onLongPressStart = (details) {
        _longPressStartPos = details.globalPosition;
        widget.onDragStart();
        longPressTimer = Timer(const Duration(milliseconds: 300), () {

        });
      }
      ..onLongPressMoveUpdate = (details) {
        final movedDistance = (_longPressStartPos! - details.globalPosition)
            .distance;
        if (movedDistance >= 50) {
          _longPress?.dispose();
        }
      }
      ..onLongPressEnd = (details) {
      };
  }

  @override
  void dispose() {
    super.dispose();

    _longPress?.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      child: ReorderableDelayedDragStartListener(
        index: widget.index,
        child: RawGestureDetector(
          gestures: {
            LongPressGestureRecognizer: GestureRecognizerFactoryWithHandlers<
                LongPressGestureRecognizer>(
              () => _longPress!,
              (LongPressGestureRecognizer instance) {

              },
            ),
          },
          child: widget.child,
        ),
      ),
    );
  }

  void _showItemMenu(BuildContext context, double top) {
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final screenHeight = overlay.size.height;

    showMenu(
      context: context,
      position: RelativeRect.fromLTRB(0, top, 0, screenHeight - top),
      items: [
        const PopupMenuItem(child: Text("编辑")),
        const PopupMenuItem(child: Text("删除")),
      ],
    );
  }
}
