import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_countdown_service.dart';

/// 简化的倒计时组件
class MSXCountdownTimerWidget extends StatefulWidget {
  const MSXCountdownTimerWidget({
    super.key,
    required this.targetTime,
    this.onComplete,
    this.showDays = true,
    this.showHours = true,
    this.showMinutes = true,
    this.showSeconds = true,
    this.style,
    this.separatorStyle,
    this.unitStyle,
    this.backgroundColor,
  });

  /// 目标时间
  final DateTime targetTime;

  /// 倒计时完成回调
  final VoidCallback? onComplete;

  /// 是否显示天数
  final bool showDays;

  /// 是否显示小时
  final bool showHours;

  /// 是否显示分钟
  final bool showMinutes;

  /// 是否显示秒数
  final bool showSeconds;

  /// 数字样式
  final TextStyle? style;

  /// 分隔符样式
  final TextStyle? separatorStyle;

  /// 单位样式
  final TextStyle? unitStyle;

  /// 背景色
  final Color? backgroundColor;

  @override
  State<MSXCountdownTimerWidget> createState() => MSX_CountdownTimerWidgetState();
}

class MSX_CountdownTimerWidgetState extends State<MSXCountdownTimerWidget> {
  Duration? _timeRemaining;
  bool _isCompleted = false;
  String? _countdownId;

  @override
  void initState() {
    super.initState();
    _initCountdown();
  }

  @override
  void dispose() {
    _cleanupCountdown();
    super.dispose();
  }

  void _initCountdown() {
    try {
      // 获取或初始化 MSXCountdownService
      MSXCountdownService countdownService;
      try {
        countdownService = Get.find<MSXCountdownService>();
      } catch (e) {
        countdownService = Get.put(MSXCountdownService(), permanent: true);
      }

      // 生成唯一ID
      final uniqueId = 'widget_${DateTime.now().millisecondsSinceEpoch}_${identityHashCode(this)}';
      
      // 添加倒计时到服务
      _countdownId = countdownService.addCountdown(
        targetTime: widget.targetTime,
        onComplete: () {
          if (mounted) {
            setState(() {
              _timeRemaining = Duration.zero;
              _isCompleted = true;
            });
            widget.onComplete?.call();
          }
        },
        customId: uniqueId,
      );

      // 添加更新回调
      countdownService.addCallback(_countdownId!, (duration) {
        if (mounted) {
          setState(() {
            _timeRemaining = duration;
            _isCompleted = false;
          });
        }
      },
      );

      // 计算初始状态
      _calculateTimeRemaining();
      
    } catch (e) {
      _calculateTimeRemaining();
    }
  }

  void _cleanupCountdown() {
    if (_countdownId != null) {
      try {
        final countdownService = Get.find<MSXCountdownService>();
        countdownService.removeCountdown(_countdownId!);
        countdownService.removeCallback(_countdownId!);
      } catch (e) {
      }
      _countdownId = null;
    }
  }

  void _calculateTimeRemaining() {
    final now = DateTime.now();
    if (now.isAfter(widget.targetTime)) {
      _timeRemaining = Duration.zero;
      _isCompleted = true;
      widget.onComplete?.call();
    } else {
      _timeRemaining = widget.targetTime.difference(now);
      _isCompleted = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_timeRemaining == null) {
      return const SizedBox.shrink();
    }

    final duration = _timeRemaining!;

    // 如果时间已到，显示完成状态
    if (_isCompleted || duration.isNegative || duration.inSeconds == 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: context.cvColors().positive.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          'Now',
          style: context.cvColors().positive.s12W500,
        ),
      );
    }

    final days = duration.inDays;
    final hours = widget.showDays ? duration.inHours % 24 : duration.inHours;
    final minutes = duration.inMinutes % 60;
    final seconds = duration.inSeconds % 60;

    final List<Widget> children = [];

    // 添加天数
    if (widget.showDays && days > 0) {
      children.add(_buildTimeUnit(context, days, 'D'));
      if (widget.showHours || widget.showMinutes || widget.showSeconds) {
        children.add(const SizedBox(width: 4));
        children.add(_buildSeparator(context));
        children.add(const SizedBox(width: 4));
      }
    }

    // 添加小时
    if (widget.showHours) {
      children.add(_buildTimeUnit(context, hours, ''));
      if (widget.showMinutes || widget.showSeconds) {
        children.add(const SizedBox(width: 4));
        children.add(_buildSeparator(context));
        children.add(const SizedBox(width: 4));
      }
    }

    // 添加分钟
    if (widget.showMinutes) {
      children.add(_buildTimeUnit(context, minutes, ''));
      if (widget.showSeconds) {
        children.add(const SizedBox(width: 4));
        children.add(_buildSeparator(context));
        children.add(const SizedBox(width: 4));
      }
    }

    // 添加秒数
    if (widget.showSeconds) {
      children.add(_buildTimeUnit(context, seconds, ''));
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }

  /// 构建时间单位组件
  Widget _buildTimeUnit(BuildContext context, int value, String unit) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: widget.backgroundColor ?? context.cvColors().bgSecond,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value.toString().padLeft(unit == "D" ? 1 : 2, '0'),
            style: widget.style ?? context.cvColors().textFirst.s12W500,
          ),
          if (unit.isNotEmpty) ...[
            const SizedBox(height: 1),
            Text(
              unit,
              style: widget.unitStyle ?? context.cvColors().textSecond.s12W500,
            ),
          ],
        ],
      ),
    );
  }

  /// 构建分隔符
  Widget _buildSeparator(BuildContext context) {
    return Text(
      ':',
      style: widget.separatorStyle ?? context.cvColors().textSecond.s16W500,
    );
  }
}
