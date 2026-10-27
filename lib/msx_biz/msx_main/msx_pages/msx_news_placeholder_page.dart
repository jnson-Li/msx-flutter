import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';

/// 资讯 Tab 暂无内容时，居中展示通用空态图标和本地化提示。
class MSXNewsPlaceholderPage extends StatelessWidget {
  const MSXNewsPlaceholderPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.cvColors().bgFirst,
      child: const SizedBox.expand(
        child: MSXEmptyDataWidget(
          top: 0,
          isCenter: true,
        ),
      ),
    );
  }
}
