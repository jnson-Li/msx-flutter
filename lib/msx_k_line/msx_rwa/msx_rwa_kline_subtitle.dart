import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// RWA K 线标题第二行：交易时段标签和公司名。
/// 打开页面或切换标的时，还没回来的那一项先显示骨架，避免整行晚一拍冒出来。
class MSXRwaKlineSubtitleRow extends StatelessWidget {
  const MSXRwaKlineSubtitleRow({
    super.key,
    required this.sessionLoading,
    required this.session,
    required this.nameLoading,
    required this.name,
  });

  /// 当前标的的时段接口还没结束。
  final bool sessionLoading;

  /// 已解析出的时段标签。加载中或没有时段时为空。
  final Widget? session;

  /// 公司名还在等交易对详情。
  final bool nameLoading;

  /// 加载结束后的公司名。加载中不展示，避免先闪一截兜底文案。
  final String name;

  static const sessionSkeletonKey = Key('rwa_kline_session_skeleton');
  static const nameSkeletonKey = Key('rwa_kline_name_skeleton');

  @override
  Widget build(BuildContext context) {
    final showSession = !sessionLoading && session != null;
    final showName = !nameLoading && name.isNotEmpty;
    if (!sessionLoading && !nameLoading && !showSession && !showName) {
      return const SizedBox.shrink();
    }
    // 和第二行正式内容对齐：左边距 12，时段和公司名间隔 4。
    return Padding(
      padding: const EdgeInsets.only(left: 12),
      child: Row(
        children: [
          if (sessionLoading)
            const _MSXRwaKlineSubtitleSkeleton(
              key: sessionSkeletonKey,
              width: 46,
              height: 16,
            )
          else if (showSession)
            session!,
          if ((sessionLoading || showSession) && (nameLoading || showName))
            const SizedBox(width: 4),
          if (nameLoading)
            const _MSXRwaKlineSubtitleSkeleton(
              key: nameSkeletonKey,
              width: 36,
              height: 12,
            )
          else if (showName)
            Flexible(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.cvColors().textSecond.s10W400,
              ),
            ),
        ],
      ),
    );
  }
}

/// 和行情列表骨架同一套：分割线色圆角条，扫光用 30% / 10% 透明度。
class _MSXRwaKlineSubtitleSkeleton extends StatelessWidget {
  const _MSXRwaKlineSubtitleSkeleton({
    super.key,
    required this.width,
    required this.height,
  });

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final line = context.cvColors().divideSecondLine;
    return Skeletonizer(
      enabled: true,
      effect: ShimmerEffect(
        baseColor: line.withValues(alpha: 0.3),
        highlightColor: line.withValues(alpha: 0.1),
        duration: const Duration(milliseconds: 1200),
      ),
      child: Skeleton.leaf(
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: line,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ),
    );
  }
}
