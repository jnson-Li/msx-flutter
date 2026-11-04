/// 合伙人申请表单的社媒渠道输入项
///
/// [channel] 仅 Others 渠道需要用户手动填写渠道名称，其余渠道为固定渠道名。
class MSXPartnerApplyChannelInput {
  MSXPartnerApplyChannelInput({
    this.enabled = false,
    this.channel = '',
    this.account = '',
    this.requiresChannel = false,
  });

  /// 是否勾选该渠道
  bool enabled;

  /// 用户手动输入的渠道名称，仅 Others 需要
  String channel;

  /// 该渠道的账号
  String account;

  /// 是否必须填写渠道名称（Others 为 true）
  bool requiresChannel;

  /// 该渠道是否为有效填写项：勾选且账号已填，且需要渠道名时渠道名也已填
  bool get isFilled {
    if (!enabled) return false;
    if (account.trim().isEmpty) return false;
    if (requiresChannel && channel.trim().isEmpty) return false;
    return true;
  }

  /// 提交接口所需的渠道字段值：未勾选传空字符串；
  /// Others 渠道为「渠道名,账户」逗号拼接，其余渠道仅传账号，均去除首尾空格
  String get submitValue {
    if (!enabled) return '';
    if (requiresChannel) return '${channel.trim()},${account.trim()}';
    return account.trim();
  }
}

/// 合伙人申请表单校验错误类型
enum MSXPartnerApplyValidationError {
  /// MSX 账户 PID 未填
  pidRequired,

  /// 绑定邮箱未填
  emailRequired,

  /// 邮箱格式不正确
  emailInvalid,

  /// 名字未填
  nameRequired,

  /// 已勾选的渠道账号未填写
  channelAccountRequired,

  /// 个人信息没有任何一项有效填写
  personalInfoRequired,
}

/// 合伙人申请表单校验器
///
/// 纯逻辑无 UI 依赖，便于单元测试；文案映射由页面层完成。
class MSXPartnerApplyValidator {
  MSXPartnerApplyValidator._();

  static final RegExp _emailRegExp = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');

  /// 校验表单，返回第一个命中的错误；返回 null 表示校验通过
  ///
  /// 校验顺序与页面字段顺序一致：基本信息 -> 已勾选渠道账号完整性 -> 个人信息至少一项。
  static MSXPartnerApplyValidationError? validate({
    required String pid,
    required String email,
    required String name,
    required List<MSXPartnerApplyChannelInput> promoChannels,
    required List<MSXPartnerApplyChannelInput> personalChannels,
  }) {
    if (pid.trim().isEmpty) {
      return MSXPartnerApplyValidationError.pidRequired;
    }
    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty) {
      return MSXPartnerApplyValidationError.emailRequired;
    }
    if (!_emailRegExp.hasMatch(trimmedEmail)) {
      return MSXPartnerApplyValidationError.emailInvalid;
    }
    if (name.trim().isEmpty) {
      return MSXPartnerApplyValidationError.nameRequired;
    }
    // 已勾选的渠道必须填写账号，避免用户勾选后漏填导致提交数据不完整
    final allChannels = [...promoChannels, ...personalChannels];
    for (final input in allChannels) {
      if (input.enabled && input.account.trim().isEmpty) {
        return MSXPartnerApplyValidationError.channelAccountRequired;
      }
      if (input.enabled &&
          input.requiresChannel &&
          input.channel.trim().isEmpty) {
        return MSXPartnerApplyValidationError.channelAccountRequired;
      }
    }
    // 个人信息至少一项有效填写（勾选且账号已填）
    final hasPersonalInfo = personalChannels.any((input) => input.isFilled);
    if (!hasPersonalInfo) {
      return MSXPartnerApplyValidationError.personalInfoRequired;
    }
    return null;
  }
}
