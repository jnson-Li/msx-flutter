/// 协议展示页的数据模型
///
/// 结构与 RN 项目（mystks_react_native/src/views/login/components/
/// TermService.jsx / PrivacyProtection.jsx）中的 content 对象保持一致，
/// 每个语言对应一个 [MSXAgreementSection] 列表。
class MSXAgreementSection {
  /// 是否为协议主体信息（主标题 + 更新时间，隐私条款含副标题）
  final bool isMainTitle;

  /// 协议主标题
  final String? mainTitle;

  /// 最近更新时间
  final String? updateTime;

  /// 隐私条款副标题
  final String? subTitle;

  /// 章节标题
  final String? title;

  /// 章节正文
  final List<String> content;

  const MSXAgreementSection({
    this.isMainTitle = false,
    this.mainTitle,
    this.updateTime,
    this.subTitle,
    this.title,
    this.content = const [],
  });
}