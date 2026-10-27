import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_tick_ring_painter.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'package:msx/msx_common/msx_common_export.dart';

/// 圆形进度指示器控件，安全等级
/// [current] 安全等级 (0-3)，来自 levelNum()：0=无验证, 1=低, 2=中, 3=高
/// [configs] 用户 2FA 配置信息，用于判断绑定状态
/// [authLevel] 实名认证等级：0=未认证，2=初级认证，3=企业认证
class MSXSecurityLevelWidget extends StatelessWidget {
  final int current;
  final MSXUserFaConfigs? configs;
  final int? authLevel;

  const MSXSecurityLevelWidget({
    Key? key,
    required this.current,
    this.configs,
    this.authLevel,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        // color: context.cvColors().bgSecond,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: context.cvColors().borderSubtle, // 边框颜色，按需替换
          width: 0.5,                                // 默认就是 1，可省略
        ),
      ),
      width: double.infinity,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // 左侧内容区：Expanded 确保多语言长文本不溢出，Wrap 标签自动换行
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.l10n().tfa_safe_level,
                    style: context.cvColors().textFirst.s16W500),
                const SizedBox(height: 8),
                // 第二行：标签区域（Wrap 自动处理换行）
                _buildTagsRow(context),
              ],
            ),
          ),

          const SizedBox(width: 8),
          // 刻度线圆环（固定尺寸，不随文本伸缩）
          _buildCircleWidget(context),
        ],
      ),
    );
  }

  /// 构建标签行
  Widget _buildTagsRow(BuildContext context) {
    final tags = _getTags(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: tags.map((tag) => _buildTagWidget(context, tag)).toList(),
    );
  }

  /// 获取标签列表
  List<_TagData> _getTags(BuildContext context) {
    final tags = <_TagData>[];

    // 2FA 标签逻辑
    final isEmailBound = configs?.email.bind == 1;
    final isGaBound = configs?.ga.bind == 1;

    if (isEmailBound && isGaBound) {
      // 已绑定邮箱和谷歌验证器 → 显示"双重身份验证"
      tags.add(_TagData(
        text: context.l10n().tfa_Identity_auth,
        isSuccess: true,
      ));
    } else {
      // 未绑定邮箱 → 显示"邮箱"
      if (!isEmailBound) {
        tags.add(_TagData(
          text: context.l10n().email_auth,
          isSuccess: false,
        ));
      }
      // 未绑定Google验证器 → 显示"谷歌验证器"
      if (!isGaBound) {
        tags.add(_TagData(
          text: context.l10n().tfa_google_auth,
          isSuccess: false,
        ));
      }
    }

    // 身份认证标签
    final isKycPassed = authLevel != null && authLevel! > 0;
    tags.add(_TagData(
      text: context.l10n().personal_verification,
      isSuccess: isKycPassed,
    ));

    return tags;
  }

  /// 构建单个标签
  Widget _buildTagWidget(BuildContext context, _TagData tag) {
    final bgColor = tag.isSuccess
        ? context.cvColors().textSuccess.withValues(alpha: 0.1)
        : context.cvColors().bgCommonQuaternary;
    final textColor = tag.isSuccess
        ? context.cvColors().textSuccess
        : context.cvColors().textSecond;
    final iconColor = tag.isSuccess
        ? context.cvColors().textSuccess
        : context.cvColors().textSecond;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 图标：成功=对勾，失败=叉号
          Icon(
            tag.isSuccess ? Icons.check_circle : Icons.cancel,
            size: 14,
            color: iconColor,
          ),
          const SizedBox(width: 4),
          // 标签文字
          Text(
            tag.text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  /// 根据安全等级获取颜色：0-1=红(低), 2=橙(中), 3=绿(高)
  Color _getLevelColor(BuildContext context) {
    if (current <= 1) {
      return context.cvColors().textError;
    } else if (current == 2) {
      return context.cvColors().textWarning;
    } else {
      return context.cvColors().textSuccess;
    }
  }

  /// 获取安全等级文字：0-1=低, 2=中, 3=高
  String _getLevelText(BuildContext context) {
    if (current <= 1) {
      return context.l10n().tfa_low;
    } else if (current == 2) {
      return context.l10n().tfa_middle;
    } else {
      return context.l10n().tfa_high;
    }
  }

  /// 获取圆环进度：低=1/3, 中=2/3, 高=1.0
  double _getProgress() {
    if (current <= 1) return 1 / 3;
    if (current == 2) return 2 / 3;
    return 1.0;
  }

  Widget _buildCircleWidget(BuildContext context) {
    final color = _getLevelColor(context);
    return SizedBox(
      width: 54,
      height: 54,
      child: CustomPaint(
        painter: TickRingPainter(
          progress: _getProgress(),
          activeColor: color,
          inactiveColor: context.cvColors().textDisable.withValues(alpha: 0.5),
        ),
        child: Center(
          child: Text(
            _getLevelText(context),
            style: TextStyle(
              fontSize: 19.636,
              fontWeight: FontWeight.bold,
              color: color,
              fontFamily: 'Switzer',
              height: 1.3, // 130%
              // fontFeatures: [FontFeature.disable('liga')],
            )
          ),
        ),
      ),
    );
  }
}

/// 标签数据
class _TagData {
  final String text;
  final bool isSuccess;

  const _TagData({required this.text, required this.isSuccess});
}
