import 'package:decimal/decimal.dart';

/// 一个邀请码。比例为接口下发的小数原始字符串，例如 "0.3" 表示 30%。
class MSXInviteCodeItem {
  const MSXInviteCodeItem({
    required this.id,
    required this.code,
    required this.myRate,
    required this.friendRate,
    required this.link,
    this.remark = '',
    this.isDefault = false,
  });

  final String id;
  final String code;
  final String myRate;
  final String friendRate;
  final String link;
  final String remark;

  /// 默认邀请码不能设为默认或删除，与 Web 一致
  final bool isDefault;

  MSXInviteCodeItem copyWith({String? remark, bool? isDefault}) =>
      MSXInviteCodeItem(
        id: id,
        code: code,
        myRate: myRate,
        friendRate: friendRate,
        link: link,
        remark: remark ?? this.remark,
        isDefault: isDefault ?? this.isDefault,
      );
}

/// 我当前的返佣比例（小数原始字符串，0.45 表示 45%），创建邀请码时作为分配说明展示。
class MSXRebateAllowance {
  const MSXRebateAllowance({required this.contract, required this.spot});

  final String contract;
  final String spot;
}

/// 邀请码返佣分配：与 Web 端一致，按 1% 一档在我和好友之间切分全部返佣。
///
/// [selfPercent] 为我的占比（0–100 的整数档位），好友得到剩余部分；
/// 提交的比例由 Decimal 计算，滑块只使用整数档位。
class MSXInviteCodeSplit {
  MSXInviteCodeSplit([int selfPercent = 0])
      : selfPercent = selfPercent.clamp(0, maxPercent);

  static const maxPercent = 100;

  final int selfPercent;

  int get friendPercent => maxPercent - selfPercent;

  /// 接口的 selfCommissionRate，例如 30% → "0.3"
  String get selfRate =>
      (Decimal.fromInt(selfPercent) / Decimal.fromInt(maxPercent))
          .toDecimal()
          .toString();

  /// 我的占比为 0 时不能创建，与 Web 端一致
  bool get canSubmit => selfPercent > 0;
}

/// 一条短链接。
class MSXShortLinkItem {
  const MSXShortLinkItem({
    required this.name,
    required this.shortUrl,
    required this.targetUrl,
    required this.inviteCode,
    required this.createdAt,
    this.remark = '',
    this.id = '',
  });

  final String id;
  final String name;
  final String shortUrl;
  final String targetUrl;
  final String inviteCode;
  final DateTime createdAt;
  final String remark;
}

/// 创建短链接的表单内容。
class MSXShortLinkDraft {
  const MSXShortLinkDraft({
    this.inviteCode,
    this.name = '',
    this.domain = '',
    this.suffix = '',
    this.targetUrl = '',
    this.remark = '',
  });

  final String? inviteCode;
  final String name;
  final String domain;
  final String suffix;
  final String targetUrl;
  final String remark;

  MSXShortLinkDraft copyWith({
    String? inviteCode,
    String? name,
    String? domain,
    String? suffix,
    String? targetUrl,
    String? remark,
  }) {
    return MSXShortLinkDraft(
      inviteCode: inviteCode ?? this.inviteCode,
      name: name ?? this.name,
      domain: domain ?? this.domain,
      suffix: suffix ?? this.suffix,
      targetUrl: targetUrl ?? this.targetUrl,
      remark: remark ?? this.remark,
    );
  }
}

/// 注册页支持的展示语言。名称使用各语言的自称，不随界面语言翻译。
enum MSXRegisterLanguage {
  en('English'),
  zhCN('简体中文'),
  zhTW('繁體中文'),
  ja('日本語'),
  ko('한국어'),
  vi('Tiếng Việt'),
  th('ภาษาไทย');

  const MSXRegisterLanguage(this.nativeName);

  final String nativeName;
}

/// 某种语言下的档案内容。
class MSXRegisterLanguageProfile {
  const MSXRegisterLanguageProfile({this.intro = '', this.welfare = const []});

  final String intro;

  /// 福利描述，最多 [MSXPromotionRules.maxWelfareItems] 条
  final List<String> welfare;

  MSXRegisterLanguageProfile copyWith({String? intro, List<String>? welfare}) =>
      MSXRegisterLanguageProfile(
        intro: intro ?? this.intro,
        welfare: welfare ?? this.welfare,
      );
}

/// 我的注册页：档案名称、选中的语言以及每种语言的档案。
class MSXRegisterProfile {
  const MSXRegisterProfile({
    this.name = '',
    this.languages = const [],
    this.profiles = const {},
  });

  final String name;

  /// 选中的语言，按选择顺序展示档案卡片
  final List<MSXRegisterLanguage> languages;
  final Map<MSXRegisterLanguage, MSXRegisterLanguageProfile> profiles;

  MSXRegisterLanguageProfile profileOf(MSXRegisterLanguage language) =>
      profiles[language] ?? const MSXRegisterLanguageProfile();

  MSXRegisterProfile copyWith({
    String? name,
    List<MSXRegisterLanguage>? languages,
    Map<MSXRegisterLanguage, MSXRegisterLanguageProfile>? profiles,
  }) {
    return MSXRegisterProfile(
      name: name ?? this.name,
      languages: languages ?? this.languages,
      profiles: profiles ?? this.profiles,
    );
  }
}

/// 注册页预览的路由参数。
class MSXRegisterPreviewArgs {
  const MSXRegisterPreviewArgs({
    required this.profile,
    required this.inviteCode,
  });

  final MSXRegisterProfile profile;
  final String inviteCode;
}

/// 推广工具的输入规则。
class MSXPromotionRules {
  MSXPromotionRules._();

  static const maxRemarkLength = 30;
  static const maxNameLength = 20;
  static const maxIntroLength = 100;
  static const maxWelfareLength = 50;
  static const maxWelfareItems = 5;

  static final RegExp _code = RegExp(r'^[A-Za-z0-9]{4,12}$');

  /// 邀请码和短链接后缀：4–12 位英文字母或数字
  static bool isValidCode(String value) => _code.hasMatch(value.trim());

  /// 目标链接必须是带域名的 HTTPS 地址
  static bool isValidHttpsUrl(String value) {
    final uri = Uri.tryParse(value.trim());
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
  }

  /// 帮助中心域名：只允许带语言参数的文章地址
  static const _supportHost = 'support.jucoin.blog';
  static const _supportLangPaths = ['/hc/en-001', '/hc/zh-cn', '/hc/zh-tw'];

  /// 其他允许作为目标链接的域名
  static const _extraHosts = ['xtsupport.zendesk.com'];

  /// 目标链接规则与 Web 端一致：与短链接同域名，或为白名单域名；
  /// 帮助中心链接必须带语言路径，例如 /hc/zh-cn。
  static bool isAllowedTargetUrl(String value, String domain) {
    if (!isValidHttpsUrl(value)) {
      return false;
    }
    final target = Uri.parse(value.trim());
    if (target.host.contains(_supportHost)) {
      return _supportLangPaths.any(target.path.contains);
    }
    final domainHost = Uri.tryParse(domain)?.host ?? '';
    return _extraHosts.contains(target.host) ||
        (domainHost.isNotEmpty && target.host == domainHost);
  }

  static bool isDraftComplete(MSXShortLinkDraft draft) =>
      draft.inviteCode != null &&
      draft.name.trim().isNotEmpty &&
      draft.domain.isNotEmpty &&
      draft.suffix.trim().isNotEmpty &&
      draft.targetUrl.trim().isNotEmpty;
}
