import 'package:flutter/widgets.dart';
import 'package:msx/msx_widgets/msx_duo_layout.dart';

/// 顺序始终按行从左到右。改变列数时只更新宽度，卡片及其控制器保留原实例。
class MSXDuoCardFlow extends StatelessWidget {
  const MSXDuoCardFlow({
    super.key,
    required this.children,
    required this.fullWidth,
  }) : assert(children.length == fullWidth.length);

  final List<Widget> children;
  final List<bool> fullWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final scale =
              MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.5);
          final columns =
              constraints.maxWidth >= MSXDuoLayout.mediumWidth * scale ? 2 : 1;
          const gap = 12.0;
          final half = (constraints.maxWidth - gap) / 2;
          return Wrap(
            spacing: gap,
            runSpacing: columns == 2 ? gap : 0,
            children: [
              for (var index = 0; index < children.length; index++)
                SizedBox(
                  key: children[index].key,
                  width: columns == 1 || fullWidth[index]
                      ? constraints.maxWidth
                      : half,
                  child: MSXDuoPane(child: children[index]),
                ),
            ],
          );
        },
      );
}
