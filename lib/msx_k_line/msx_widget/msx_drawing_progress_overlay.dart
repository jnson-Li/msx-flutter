import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_k_line/msx_widget/msx_draw_tool_widget.dart';
import 'package:k_chart/flutter_k_chart.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXDrawingProgressOverlay {
  OverlayEntry? _holder;

  void show(
    BuildContext context, {
    required DrawingCurrentLineController controller,
  }) {
    remove();
    final entity = controller.entity;
    if (entity == null || entity.isComplete) return;

    // 创建一个OverlayEntry对象
    OverlayEntry overlayEntry = OverlayEntry(builder: (context) {
      return Positioned(
        top: 10,
        left: MediaQuery.of(context).size.width * 0.5 - 150,
        child: MSXDrawingLineProgressWidget(controller: controller),
      );
    },
    );

    // 往Overlay中插入插入OverlayEntry
    Overlay.of(context).insert(overlayEntry);

    _holder = overlayEntry;
  }

  void remove() {
    if (_holder != null) {
      _holder?.remove();
      _holder = null;
    }
  }
}

class MSXDrawingLineProgressWidget extends StatefulWidget {
  const MSXDrawingLineProgressWidget({super.key, required this.controller});

  final DrawingCurrentLineController controller;

  @override
  State<MSXDrawingLineProgressWidget> createState() =>
      MSX_DrawingLineProgressWidgetState();
}

class MSX_DrawingLineProgressWidgetState extends State<MSXDrawingLineProgressWidget> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(() {
      if (widget.controller.isUpdate) {
        setState(() {});
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final entity = widget.controller.entity;
    if (entity == null) {
      return Container();
    } else {
      return Container(
        width: 300,
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          borderRadius: BorderRadius.circular(5),
          boxShadow: [
            BoxShadow(
              color: context.cvColors().blackWhiteA8,
              offset: const Offset(0, 2),
              blurRadius: 8, // 阴影模糊程度
            ),
          ],
        ),
        child: Column(
          children: [
            Text(
              context
                  .l10n()
                  .k_line_draw_line_select
                  .format([entity.style.title(context)]),
              style: context.h4().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: MSXFontWeightXT.medium2,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              context.l10n().k_line_draw_progress_message.format([
                '(${entity.currentPointNumbers}/${entity.totalPointNumbers})'
              ]),
              style: context
                  .h6()
                  .copyWith(color: context.cvColors().textFirst),
            ),
          ],
        ),
      );
    }
  }
}
