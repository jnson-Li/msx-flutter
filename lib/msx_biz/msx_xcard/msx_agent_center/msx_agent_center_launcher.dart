import 'package:msx/msx_biz/msx_xcard/msx_agent_center/msx_agent_center_config.dart';
import 'package:msx/msx_biz/msx_xcard/msx_agent_center/msx_agent_sso_model.dart';
import 'package:msx/msx_biz/msx_xcard/msx_agent_center/msx_agent_sso_repository.dart';

/// 一次进入代理商中心的结果，便于调用方和测试区分各分支。
enum MSXAgentCenterLaunchResult {
  /// 已申请票据并打开免登中转页。
  opened,

  /// 未登录，已转到统一登录流程。
  needLogin,

  /// 上一次申请仍在进行，本次点击被忽略。
  busy,

  /// 当前环境未配置代理商 H5 地址。
  unavailable,

  /// 申请票据失败，已按失败原因提示。
  failed,

  /// 申请完成时页面已销毁，不再跳转。
  cancelled,
}

/// 代理商中心入口：每次点击都申请新的一次性票据并立即打开 H5 中转页。
///
/// 依赖全部通过构造函数注入，页面只负责提供导航、提示和 loading 的实现。
/// 票据不缓存、不重试、不写日志；H5 页面关闭平台凭据注入，平台 JWT 不发往第三方。
class MSXAgentCenterLauncher {
  MSXAgentCenterLauncher({
    required MSXAgentSsoRepository repository,
    required bool Function() isLogin,
    required void Function() toLogin,
    required void Function(String url) openSsoPage,
    required void Function(MSXAgentSsoFailure failure) onFailure,
    String? Function()? resolveBaseUrl,
    void Function()? showLoading,
    void Function()? hideLoading,
  })  : _repository = repository,
        _isLogin = isLogin,
        _toLogin = toLogin,
        _openSsoPage = openSsoPage,
        _onFailure = onFailure,
        _resolveBaseUrl = resolveBaseUrl ?? MSXAgentCenterConfig.h5BaseUrl,
        _showLoading = showLoading,
        _hideLoading = hideLoading;

  final MSXAgentSsoRepository _repository;
  final bool Function() _isLogin;
  final void Function() _toLogin;
  final void Function(String url) _openSsoPage;
  final void Function(MSXAgentSsoFailure failure) _onFailure;
  final String? Function() _resolveBaseUrl;
  final void Function()? _showLoading;
  final void Function()? _hideLoading;

  bool _launching = false;

  /// 是否正在申请票据。
  bool get isLaunching => _launching;

  /// 进入代理商中心。[isActive] 用于异步返回后确认页面仍有效，失效则不跳转、不提示。
  Future<MSXAgentCenterLaunchResult> launch({
    required bool Function() isActive,
  }) async {
    if (_launching) return MSXAgentCenterLaunchResult.busy;
    // 需要登录的入口走统一登录流程，不在此处判断 token。
    if (!_isLogin()) {
      _toLogin();
      return MSXAgentCenterLaunchResult.needLogin;
    }
    final baseUrl = _resolveBaseUrl();
    if (baseUrl == null || baseUrl.isEmpty) {
      _onFailure(MSXAgentSsoFailure.serviceUnavailable);
      return MSXAgentCenterLaunchResult.unavailable;
    }

    _launching = true;
    _showLoading?.call();
    try {
      final ticket = await _repository.requestTicket();
      if (!isActive()) return MSXAgentCenterLaunchResult.cancelled;
      // 票据有效期仅 60 秒，拿到后立即跳转，由 H5 中转页完成换票。
      _openSsoPage(MSXAgentCenterConfig.buildSsoEntryUrl(
        baseUrl: baseUrl,
        ticket: ticket.ticket,
        redirect: ticket.redirect,
      ));
      return MSXAgentCenterLaunchResult.opened;
    } on MSXAgentSsoException catch (e) {
      if (!isActive()) return MSXAgentCenterLaunchResult.cancelled;
      // 登录失效已由请求层统一处理重新登录，这里不再重复提示。
      if (e.failure != MSXAgentSsoFailure.sessionInvalid) {
        _onFailure(e.failure);
      }
      return MSXAgentCenterLaunchResult.failed;
    } finally {
      _launching = false;
      _hideLoading?.call();
    }
  }
}

/// 个人中心是否展示代理商中心入口。
///
/// 仅登录、资料接口确认有效资格（状态 1）且当前环境已配置代理商 H5 地址时展示；
/// 状态 0、2 或缺失时隐藏。展示只代表入口可见，进入时服务端签票会再次核验资格。
bool shouldShowAgentCenterEntry({
  required bool isLogin,
  required int? agentStatus,
  required String? h5BaseUrl,
}) {
  return isLogin &&
      agentStatus == 1 &&
      h5BaseUrl != null &&
      h5BaseUrl.isNotEmpty;
}
