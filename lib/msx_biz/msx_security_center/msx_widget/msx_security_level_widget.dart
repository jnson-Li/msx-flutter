import '../msx_state/msx_security_level_state.dart';
import 'msx_security_level_builder.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_level_text_widget.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_tick_ring_painter.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'package:msx/msx_common/msx_common_export.dart';

/// 账号安全卡片与个人中心使用同一快照，未加载完成时不展示推测分数。
class MSXAccountSecurityLevelWidget extends StatelessWidget {
  const MSXAccountSecurityLevelWidget({super.key, this.state});
  final MSXSecurityLevelState? state;

  @override
  Widget build(BuildContext context) => MSXSecurityLevelBuilder(
        state: state,
        builder: (context, snapshot) => snapshot == null
            ? const Padding(
                padding: EdgeInsets.all(16), child: Center(child: Text('--')))
            : MSXSecurityLevelWidget(
                current: snapshot.score,
                configs: snapshot.configs,
                authLevel: snapshot.user.authLevel,
                passkeySupported: snapshot.passkeySupported,
                antiPhishingBound: snapshot.user.hasAntiPhishingCode,
              ),
      );
}

/// 圆形进度指示器控件，安全等级
/// [current] 安全等级分数 (0-6)，来自 levelNum()：0~2=低, 3~5=中, 6=高
/// [configs] 用户 2FA 配置信息，用于判断绑定状态
/// [authLevel] 实名认证等级：0=未认证，2=初级认证，3=企业认证
class MSXSecurityLevelWidget extends StatelessWidget {
  final int current;
  final MSXUserFaConfigs? configs;
  final int? authLevel;
  final bool? passkeySupported;
  final bool antiPhishingBound;

  const MSXSecurityLevelWidget({
    Key? key,
    required this.current,
    this.configs,
    this.authLevel,
    this.passkeySupported,
    this.antiPhishingBound = false,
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
    // Wrap 控制标签之间的换行；每个标签另限宽，避免单条长文案撑出卡片。
    return LayoutBuilder(
      builder: (context, constraints) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: tags.map((tag) => ConstrainedBox(
          constraints: BoxConstraints(maxWidth: constraints.maxWidth),
          child: _buildTagWidget(context, tag),
        )).toList(),
      ),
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

    // 通行密钥始终位于身份认证之前，设备能力未知时不标记为不支持。
    tags.add(_TagData(
      text: passkeySupported == false
          ? '${context.l10n().passkey_fido_title} · ${context.l10n().security_passkey_unsupported}'
          : context.l10n().passkey_fido_title,
      isSuccess: passkeySupported == true && configs?.passkey.bind == 1,
    ));

    // 身份认证标签
    final isKycPassed = authLevel == 2 || authLevel == 3;
    tags.add(_TagData(
      text: context.l10n().personal_verification,
      isSuccess: isKycPassed,
    ));

    // 防钓鱼码标签
    tags.add(_TagData(
      text: context.l10n().anti_phishing_code,
      isSuccess: antiPhishingBound,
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
          Flexible(
            child: Text(
              tag.text,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 根据安全等级获取颜色：0~2=红(低), 3~4=橙(中), 5=绿(高)
  Color _getLevelColor(BuildContext context) {
    switch (securityLevelGrade(current)) {
      case MSXSecurityLevelGrade.low:
        return context.cvColors().textError;
      case MSXSecurityLevelGrade.middle:
        return context.cvColors().textWarning;
      case MSXSecurityLevelGrade.high:
        return context.cvColors().textSuccess;
    }
  }

  /// 获取安全等级文字：0~2=低, 3~4=中, 5=高
  String _getLevelText(BuildContext context) {
    switch (securityLevelGrade(current)) {
      case MSXSecurityLevelGrade.low:
        return context.l10n().tfa_low;
      case MSXSecurityLevelGrade.middle:
        return context.l10n().tfa_middle;
      case MSXSecurityLevelGrade.high:
        return context.l10n().tfa_high;
    }
  }

  /// 获取圆环进度：低=2/5，中=3/5 或 4/5，高=满格
  double _getProgress() => securityLevelProgress(current);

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
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                _getLevelText(context),
                style: TextStyle(
                  fontSize: 19.636,
                  fontWeight: FontWeight.bold,
                  color: color,
                  fontFamily: 'Switzer',
                  height: 1.3,
                ),
              ),
            ),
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
