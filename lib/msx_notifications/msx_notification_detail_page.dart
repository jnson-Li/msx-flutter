import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';
import 'package:msx/msx_apis/msx_notifications/msx_notifications_repository.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_lang_utils.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_notifications/msx_model/msx_notifications_model.dart';
import 'package:msx/msx_router/msx_route_scheme.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_image.dart';

/// 站内信详情页，支持从服务端拉取详情并渲染 HTML 正文。
class MSXNotificationDetailPage extends StatefulWidget {
  const MSXNotificationDetailPage({
    super.key,
    required this.letterId,
    this.initialLetter,
    this.pageTitle,
    this.repository,
    this.onJumpUri,
    this.imageBuilder,
    this.isLoggedIn,
    this.onNeedLogin,
    this.onShowSuccessToast,
    this.onShowErrorToast,
    this.resolveApiLang,
  });

  final String letterId;
  final MSXUserLetterModel? initialLetter;
  final String? pageTitle;
  final MSXNotificationsRepository? repository;
  final void Function(BuildContext context, String uri)? onJumpUri;
  @visibleForTesting
  final Widget Function(BuildContext context, String imageUrl)? imageBuilder;
  @visibleForTesting
  final bool Function()? isLoggedIn;
  @visibleForTesting
  final VoidCallback? onNeedLogin;
  @visibleForTesting
  final void Function(String message)? onShowSuccessToast;
  @visibleForTesting
  final void Function(String message)? onShowErrorToast;
  @visibleForTesting
  final String Function(BuildContext context)? resolveApiLang;

  /// 仅当正文链接原始 href 严格等于 `sign-up` 或 `/sign-up` 时触发站内信活动报名。
  static bool isSignupHref(String? raw) => raw == 'sign-up' || raw == '/sign-up';

  /// 仅允许合法的 `msxpro://app.com/...` 与 `http(s)://...` 链接，其余格式视为无效。
  static String? resolveValidClickUrl(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty || RegExp(r'\s').hasMatch(trimmed)) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri == null || uri.host.isEmpty) return null;
    if (MSXRouteScheme.isInternalUri(uri) &&
        trimmed.startsWith('${MSXRouteScheme.baseUri}/') &&
        uri.path.length > 1) {
      return trimmed;
    }
    if (uri.scheme == 'http' || uri.scheme == 'https') {
      return trimmed;
    }
    return null;
  }

  @override
  State<MSXNotificationDetailPage> createState() =>
      _MSXNotificationDetailPageState();
}

class _MSXNotificationDetailPageState extends State<MSXNotificationDetailPage> {
  late final _repository = widget.repository ?? MSXNotificationsRepository();
  MSXUserLetterModel? _detail;
  bool _loading = false;
  bool _submittingSignup = false;

  @override
  void initState() {
    super.initState();
    _detail = widget.initialLetter;
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    if (widget.letterId.isEmpty) return;
    setState(() => _loading = _detail == null);
    try {
      final result = await _repository.getUserLetterDetail(id: widget.letterId);
      if (!mounted || result == null) return;
      setState(() => _detail = result);
    } catch (error) {
      logger.e('Notification detail failed: ${error.runtimeType}');
    } finally {
      if (mounted && _loading) setState(() => _loading = false);
    }
  }

  String _formatHtml(String raw) {
    if (raw.isEmpty) return '';
    final hasTag = RegExp(r'<[a-zA-Z][^>]*>').hasMatch(raw);
    return hasTag ? raw : raw.replaceAll('\n', '<br/>');
  }

  String _colorToHex(Color color) {
    final r = (color.r * 255).round().toRadixString(16).padLeft(2, '0');
    final g = (color.g * 255).round().toRadixString(16).padLeft(2, '0');
    final b = (color.b * 255).round().toRadixString(16).padLeft(2, '0');
    return '#$r$g$b';
  }

  String? _normalizeImageUrl(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final candidate = trimmed.startsWith('//') ? 'https:$trimmed' : trimmed;
    final uri = Uri.tryParse(candidate);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      return null;
    }
    return candidate;
  }

  void _reportClickAndJump(String url) {
    final validUrl = MSXNotificationDetailPage.resolveValidClickUrl(url);
    if (validUrl == null) return;
    final groupCode = _detail?.groupCode;
    if (groupCode != null && groupCode.isNotEmpty) {
      _repository
          .reportUserLetterClick(groupCode: groupCode)
          .onError((error, stackTrace) {
        logger.w('Report notification detail click failed: ${error.runtimeType}');
        return null;
      });
    }
    if (widget.onJumpUri != null) {
      widget.onJumpUri!(context, validUrl);
    } else {
      pushTo(context, uri: validUrl);
    }
  }

  String _defaultResolveApiLang(BuildContext context) {
    final appLang = MSXAppInfoManager().appInfo?.lang?.trim() ?? '';
    if (appLang.isNotEmpty) {
      return MSXLanguageUtils.getHttpApiLanguageCode(appLang);
    }
    final locale = Localizations.maybeLocaleOf(context);
    if (locale != null && locale.languageCode.isNotEmpty) {
      final country = locale.countryCode;
      final code = (country != null && country.isNotEmpty)
          ? '${locale.languageCode}_$country'
          : locale.languageCode;
      return MSXLanguageUtils.getHttpApiLanguageCode(code);
    }
    return 'en';
  }

  void _showSuccessToast(String message) =>
      (widget.onShowSuccessToast ?? XCMToast.success)(message);

  void _showErrorToast(String message) =>
      (widget.onShowErrorToast ?? XCMToast.error)(message);

  Future<void> _handleActivitySignup() async {
    if (_submittingSignup) return;
    final loggedIn = (widget.isLoggedIn ?? () => MSXUserInfoManager().isLogin())();
    if (!loggedIn) {
      (widget.onNeedLogin ?? pushToLogin)();
      return;
    }
    final detailId = _detail?.id?.trim() ?? '';
    if (detailId.isEmpty) {
      _showErrorToast(context.l10n().notification_activity_signup_failed);
      return;
    }
    final lang = (widget.resolveApiLang ?? _defaultResolveApiLang)(context);
    _submittingSignup = true;
    try {
      final result = await _repository.submitActivitySignup(
        uniqueId: detailId,
        lang: lang,
      );
      if (!mounted) return;
      if (result.success) {
        _showSuccessToast(context.l10n().notification_activity_signup_success);
      } else {
        final message = result.message?.trim() ?? '';
        _showErrorToast(
          message.isNotEmpty
              ? message
              : context.l10n().notification_activity_signup_failed,
        );
      }
    } on MSXJCBizError catch (error) {
      if (error.type == MSXJCErrorType.unauthorized) return;
      if (mounted) {
        _showErrorToast(context.l10n().notification_activity_signup_failed);
      }
    } catch (error) {
      logger.w('Notification activity signup failed: ${error.runtimeType}');
      if (mounted) {
        _showErrorToast(context.l10n().notification_activity_signup_failed);
      }
    } finally {
      _submittingSignup = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = _detail;
    final colors = context.cvColors();
    final content = _formatHtml(detail?.content ?? '');
    final appClickUrl =
        MSXNotificationDetailPage.resolveValidClickUrl(detail?.appClickUrl) ??
            '';
    final headerBgHex = _colorToHex(colors.bgSecond);
    final borderHex = _colorToHex(colors.borderSubtle);
    return Scaffold(
      appBar: MSXJCAppBar(title: widget.pageTitle ?? ''),
      body: SafeArea(
        child: _loading && detail == null
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if ((detail?.title ?? '').isNotEmpty)
                      Text(
                        detail!.title!,
                        style: colors.textFirst.s18W600,
                      ),
                    if ((detail?.subtitle ?? '').isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        detail!.subtitle!,
                        style: colors.textSecond.s14W400,
                      ),
                    ],
                    if ((detail?.createTime ?? 0) > 0) ...[
                      const SizedBox(height: 8),
                      Text(
                        formatTime(detail!.createTime!),
                        style: colors.textThird.s12W400,
                      ),
                    ],
                    if ((detail?.hotActivityImageUrl ?? '').isNotEmpty) ...[
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: MSXJCNetWorkImage(
                          detail!.hotActivityImageUrl!,
                          fit: BoxFit.fitWidth,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    MSXCommonDividerLine(color: colors.borderSubtle),
                    const SizedBox(height: 16),
                    if (content.isNotEmpty)
                      HtmlWidget(
                        content,
                        textStyle: TextStyle(
                          color: colors.textFirst,
                          fontSize: 14,
                          height: 1.6,
                        ),
                        onTapUrl: (url) {
                          if (MSXNotificationDetailPage.isSignupHref(url)) {
                            _handleActivitySignup();
                            return true;
                          }
                          if (url.isNotEmpty) _reportClickAndJump(url);
                          return true;
                        },
                        customStylesBuilder: (element) {
                          switch (element.localName) {
                            case 'p':
                              return const {
                                'margin': '0 0 8px 0',
                                'padding': '0',
                              };
                            case 'a':
                              return const {
                                'color': '#95cd21',
                                'text-decoration': 'none',
                              };
                            case 'table':
                              return {
                                'margin': '12px 0',
                                'width': '100%',
                                'border-collapse': 'collapse',
                                'border': '1px solid $borderHex',
                              };
                            case 'th':
                            case 'td':
                              final row = element.parent;
                              final section = row?.parent;
                              final isHeader = element.localName == 'th' ||
                                  (row?.localName == 'tr' &&
                                      (section?.localName == 'thead' ||
                                          ((section?.localName == 'tbody' ||
                                                  section?.localName ==
                                                      'table') &&
                                              row?.previousElementSibling ==
                                                  null &&
                                              row?.nextElementSibling != null)));
                              return {
                                if (isHeader) 'background-color': headerBgHex,
                                if (isHeader) 'font-weight': '600',
                                'padding': '8px 10px',
                                'border': '1px solid $borderHex',
                                'width': 'auto',
                              };
                            default:
                              return null;
                          }
                        },
                        customWidgetBuilder: (element) {
                          if (element.localName != 'img') return null;
                          final src =
                              _normalizeImageUrl(element.attributes['src']);
                          if (src == null) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: widget.imageBuilder?.call(context, src) ??
                                  MSXJCNetWorkImage(
                                    src,
                                    fit: BoxFit.fitWidth,
                                  ),
                            ),
                          );
                        },
                      ),
                    if (appClickUrl.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _reportClickAndJump(appClickUrl),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Container(
                            key: const ValueKey(
                                'notification-detail-see-more-underline'),
                            padding: const EdgeInsets.only(bottom: 1),
                            decoration: const BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  color: Color(0xFF95CD21),
                                  width: 0.5,
                                ),
                              ),
                            ),
                            child: Text(
                              context.l10n().see_more,
                              style: const Color(0xFF95CD21).s14W500,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
      ),
    );
  }
}
