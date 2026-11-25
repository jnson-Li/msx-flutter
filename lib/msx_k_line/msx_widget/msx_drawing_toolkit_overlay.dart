import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_k_line/msx_kline_settings_local_repository.dart';
import 'package:msx/msx_k_line/msx_widget/msx_drawing_line_toolkit_widget.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_widgets/msx_measure_size.dart';
import 'package:k_chart/drawing/drawing_line_controller.dart';

class MSXDrawingToolkitOverlay {
  OverlayEntry? _holder;

  late Widget _view;

  Size _viewSize = const Size(300, 40);

  late Size _screenSize;
  late EdgeInsets _safeArea;

  final GlobalKey<MSXDrawingLineToolkitWidgetState> _toolKey = GlobalKey();

  /// 上次移动的位置
  Offset? _lastOffset;

  void remove() {
    _viewSize = const Size(300, 40);
    _toolKey.currentState?.removeSelect();
    if (_holder != null) {
      _holder?.remove();
      _holder = null;
    }
  }

  void show(
    BuildContext context, {
    required DrawingCurrentLineController controller,
    Offset? offset,
  }) {
    _view = MSXMeasureSize(
      onChange: (Size? size) {
        if (size != null) {
          _viewSize = size;
        }
      },
      child: MSXDrawingLineToolkitWidget(key: _toolKey, controller: controller),
    );

    _screenSize = MediaQuery.of(context).size;
    final safePadding = MediaQuery.of(context).padding;
    _safeArea = EdgeInsets.fromLTRB(
        safePadding.left + 10,
        0,
        Platform.isAndroid
            ? 10
            : safePadding.right == 0
                ? 10
                : 24,
        safePadding.bottom);

    remove();
    // 创建一个OverlayEntry对象
    OverlayEntry overlayEntry = OverlayEntry(builder: (context) {
      var top = _lastOffset?.dy ?? offset?.dy ?? _screenSize.height - 110;
      var left = _lastOffset?.dx ??
          offset?.dx ??
          MediaQuery.of(context).size.width * 0.5 - _viewSize.width / 2;
      top = _availableTop(top);
      left = _availableLeft(left);
      _lastOffset = Offset(left, top);

      return Positioned(top: top, left: left, child: _buildDraggable(context));
    });

    // 往Overlay中插入插入OverlayEntry
    Overlay.of(context).insert(overlayEntry);

    _holder = overlayEntry;
  }

  Widget _buildDraggable(BuildContext context) {
    return Draggable(
      feedback: _view,
      onDragStarted: () {
        // onDragStarted
        _toolKey.currentState?.removeSelect();
      },
      onDragEnd: (detail) {
        // onDragEnd:${detail.offset}
        createDragTarget(context, offset: detail.offset);
      },
      childWhenDragging: Container(),
      child: _view,
    );
  }

  void refresh() {
    _holder?.markNeedsBuild();
  }

  void createDragTarget(BuildContext context, {required Offset offset}) {
    if (_holder != null) {
      _holder?.remove();
    }
    final top = _availableTop(offset.dy);
    final left = _availableLeft(offset.dx);
    final lastOffset = Offset(left, top);
    _lastOffset = lastOffset;
    final paramsState = kGlobalRef.read(klineDrawParamsProvider.notifier);
    paramsState.updateToolkitLastOffset(lastOffset);

    _holder = OverlayEntry(builder: (context) {
      return Positioned(
          top: top,
          left: left,
          child: DragTarget(
            onWillAcceptWithDetails: (data) {
              // onWillAccept
              return true;
            },
            onAcceptWithDetails: (data) {
              // onAccept
              // refresh();
            },
            onLeave: (data) {
              // onLeave
            },
            builder: (BuildContext context, List incoming, List rejected) {
              return _buildDraggable(context);
            },
          ));
    },
    );
    if (_holder != null) {
      Overlay.of(context).insert(_holder!);
    }
  }

  double _availableTop(double top) {
    return min(max(_safeArea.top, top),
        _screenSize.height - _safeArea.bottom - _viewSize.height);
  }

  double _availableLeft(double left) {
    return min(max(_safeArea.left, left),
        _screenSize.width - _safeArea.right - _viewSize.width);
  }
}
