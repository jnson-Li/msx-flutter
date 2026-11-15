import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:msx/msx_biz/msx_web_game/msx_open_platform_repository.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_models.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_texts.dart';
import 'package:msx/msx_biz/msx_xcard/msx_service/msx_xcard_2fa_service.dart';

/// 测试用文案：直接返回可断言的固定文本，不依赖 BuildContext 与本地化资源。
class FakeWebGameTexts implements MSXWebGameTexts {
  const FakeWebGameTexts();

  @override
  String domainUnauthorized(String hostname) => 'unauthorized:$hostname';
  @override
  String get invalidUrl => 'invalid-url';
  @override
  String get oauthPermOpenId => 'perm-openid';
  @override
  String get oauthPermPrivacy => 'perm-privacy';
  @override
  String get oauthPermDefault => 'perm-default';
  @override
  String get oauthConfigLoadFailed => 'config-load-failed';
  @override
  String get oauthFailed => 'oauth-failed';
  @override
  String get privacyStatusFailed => 'privacy-status-failed';
  @override
  String get privacyAgreeFailed => 'privacy-agree-failed';
  @override
  String get confirmTransfer => 'confirm-transfer';
  @override
  String get transferSubtitle => 'transfer-subtitle';
  @override
  String get confirmRecharge => 'confirm-recharge';
  @override
  String get confirmWithdraw => 'confirm-withdraw';
  @override
  String depositRisk1(String appName) => 'deposit-risk-1:$appName';
  @override
  String get depositRisk2 => 'deposit-risk-2';
  @override
  String withdrawRisk1(String appName) => 'withdraw-risk-1:$appName';
  @override
  String get withdrawRisk2 => 'withdraw-risk-2';
  @override
  String get transferDuplicateRequest => 'duplicate';
  @override
  String get transferPrecheckFailed => 'precheck-failed';
  @override
  String get transferFailed => 'transfer-failed';
  @override
  String get transferFailedRetry => 'transfer-failed-retry';
  @override
  String twoFaExchangeError(MSXXCard2FaExchangeResult result) =>
      result.requiresBindGoogle
          ? '2fa-not-bound'
          : (result.isCodeInvalid ? 'code-invalid' : 'exchange-failed');
}

/// 一次被记录的 HTTP 请求。
class RecordedRequest {
  RecordedRequest(this.method, this.url, this.headers, this.body);

  final String method;
  final String url;
  final Map<String, dynamic> headers;
  final Map<String, dynamic>? body;
}

/// 假的 Dio 适配器：按顺序返回预置响应并记录请求，不发起真实网络请求。
class FakeHttpAdapter implements HttpClientAdapter {
  FakeHttpAdapter(this._responses);

  final List<Object> _responses;
  final List<RecordedRequest> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    Map<String, dynamic>? body;
    final data = options.data;
    if (data is String && data.isNotEmpty) {
      body = jsonDecode(data) as Map<String, dynamic>;
    }
    requests.add(RecordedRequest(
      options.method,
      options.uri.toString(),
      Map<String, dynamic>.from(options.headers),
      body,
    ));
    final next = _responses.removeAt(0);
    if (next is DioException) throw next;
    final response = next as FakeResponse;
    return ResponseBody.fromString(
      response.body,
      response.status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class FakeResponse {
  const FakeResponse(this.status, this.body);

  FakeResponse.json(this.status, Object json) : body = jsonEncode(json);

  final int status;
  final String body;
}

/// 创建走假适配器的仓库，固定开放平台 base，避免触发镜像测速与真实设备信息读取。
MSXOpenPlatformRepository buildFakeRepository(FakeHttpAdapter adapter) {
  final dio = Dio(BaseOptions(
    validateStatus: (_) => true,
    responseType: ResponseType.plain,
  ))
    ..httpClientAdapter = adapter;
  return MSXOpenPlatformRepository(
    dio: dio,
    resolveConfig: () async =>
        const MSXOpenPlatformConfig(baseUrl: 'https://api.test/open-api'),
    buildHeaders: () async => {'my-stonks-lang': 'en'},
  );
}

/// 可编程的仓库替身：每个接口由测试注入实现，并记录调用次数。
class StubOpenPlatformRepository extends MSXOpenPlatformRepository {
  StubOpenPlatformRepository() : super(dio: Dio());

  Future<MSXWebGameAppInfo> Function(String appId)? onFetchAppDetail;
  Future<MSXAuthorizeResult> Function(
      String appId, String session, String? redirectUri)? onAuthorize;
  Future<MSXPrivacyAgreementStatus> Function()? onPrivacyStatus;
  Future<MSXPrivacyAgreementStatus> Function()? onPrivacyAgree;
  Future<MSXTransferPrecheck> Function(MSXTransferRequest request)? onPrecheck;
  Future<MSXTransferResult> Function(
      MSXTransferRequest request, String? verificationCode)? onConfirm;

  int authorizeCalls = 0;
  int confirmCalls = 0;
  int precheckCalls = 0;
  int agreeCalls = 0;
  String? lastSession;

  @override
  Future<MSXWebGameAppInfo> fetchAppDetail(String appId) =>
      onFetchAppDetail!(appId);

  @override
  Future<MSXAuthorizeResult> fetchAuthorizeCode({
    required String appId,
    required String session,
    String? redirectUri,
  }) {
    authorizeCalls++;
    lastSession = session;
    return onAuthorize!(appId, session, redirectUri);
  }

  @override
  Future<MSXPrivacyAgreementStatus> fetchPrivacyAgreementStatus({
    required String appId,
    required String session,
  }) =>
      onPrivacyStatus!();

  @override
  Future<MSXPrivacyAgreementStatus> agreePrivacyAgreement({
    required String appId,
    required String session,
  }) {
    agreeCalls++;
    return onPrivacyAgree!();
  }

  @override
  Future<MSXTransferPrecheck> fetchTransferPrecheck(
    MSXTransferRequest request, {
    required String session,
  }) {
    precheckCalls++;
    return onPrecheck!(request);
  }

  @override
  Future<MSXTransferResult> confirmTransfer(
    MSXTransferRequest request, {
    required String session,
    String? verificationCode,
  }) {
    confirmCalls++;
    lastSession = session;
    return onConfirm!(request, verificationCode);
  }
}

/// 记录回调脚本的 H5 执行器。
class ScriptRecorder {
  final List<String> scripts = [];

  Future<void> call(String script) async {
    scripts.add(script);
  }
}

/// 等待微任务队列清空，让 `then` 链上的状态更新落地。
Future<void> settleAsync() => Future<void>.delayed(Duration.zero);

MSXWebGameAppInfo sampleAppInfo({Map<String, dynamic>? extraInfo}) {
  return MSXWebGameAppInfo(
    appId: 'app1',
    name: 'Quant',
    extraInfo: extraInfo,
  );
}
