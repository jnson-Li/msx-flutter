import 'package:msx/msx_common/msx_common_export.dart';

class MSXJCCountdownWidget extends ConsumerStatefulWidget {
  const MSXJCCountdownWidget({
    super.key,
    required this.values,
    this.themeMode = ThemeMode.system,
    this.isDetailPage = false,
    this.second = 0,
  });

  final List<int> values;
  final bool isDetailPage;
  final ThemeMode themeMode;
  final int second;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCCountdownWidgetState();
  }
}

class MSX_JCCountdownWidgetState extends ConsumerState<MSXJCCountdownWidget> {
  @override
  Widget build(BuildContext context) {
    return _buildContextWidget();
  }

  Widget _buildContextWidget() {
    List<Widget> rowchildren = [];
    List<String> times = [
      context.l10n().k_line_countdown_day,
      context.l10n().k_line_countdown_hour,
      context.l10n().k_line_countdown_minute,
      context.l10n().second
    ];
    int sum = widget.values.reduce((value, element) => value + element);
    if (sum == 0) {
      return const Row(
        children: [],
      );
    }
    for (var index = 0; index < widget.values.length; index++) {
      rowchildren.add(
        _timePartWidget(
          value: zeroFill(widget.values[index], times[index]),
        ),
      );
      if (index != 3) {
        rowchildren.add(
          _timeSeparatorWidget(),
        );
      }
    }
    if (widget.values[0] > 0) {
      List<Widget> subRowchildren = rowchildren.sublist(0, 3);
      return Row(
        children: subRowchildren,
      );
    } else if (widget.values[1] > 0) {
      List<Widget> subRowchildren = rowchildren.sublist(2, 5);
      return Row(
        children: subRowchildren,
      );
    } else {
      List<Widget> subRowchildren = rowchildren.sublist(4, 7);
      return Row(
        children: subRowchildren,
      );
    }
  }

  Widget _timePartWidget({
    required String value,
  }) {
    final Color bgColor = MSXAppInfoManager().appInfo?.themeMode == "dark"
        ? const Color(0XFF2f2f32)
        : const Color(0XFFE0E0E0);
    return Container(
      height: 22,
      constraints: const BoxConstraints(minWidth: 22),
      padding: const EdgeInsets.only(left: 3, right: 3),
      decoration: BoxDecoration(
        color: context.cvColors().bgThird,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Center(
        // 使用Center组件确保垂直居中
        child: Text(
          value,
          textAlign: TextAlign.center,
          style: context.font12().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: FontWeight.w500,
              ),
        ),
      ),
    );
  }

  /// 时间分隔符
  Widget _timeSeparatorWidget() {
    return Container(
      width: 14,
      height: 22,
      // color: context.cvColors().bgButtonGray,
      alignment: Alignment.center,
      child: Text(
        ":",
        textAlign: TextAlign.center,
        style: context.font12().copyWith(
              color: context.cvColors().textFirst,
              height: 1,
            ),
        // strutStyle: const StrutStyle(
        //   forceStrutHeight: true,
        // ),
      ),
    );
  }

  /// 补零 时间单位
  String zeroFill(int i, String time) {
    return i >= 10 ? "$i$time" : "0$i$time";
  }
}

/// 将 Launchpad 剩余秒数拆分成天、时、分、秒。
List<int> launchpadCountdownParts(int seconds) {
  if (seconds <= 0) return [0, 0, 0, 0];
  return [
    seconds ~/ 86400,
    (seconds % 86400) ~/ 3600,
    (seconds % 3600) ~/ 60,
    seconds % 60,
  ];
}
