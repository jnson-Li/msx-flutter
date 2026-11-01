import 'dart:typed_data';
import 'dart:ui' show PlatformDispatcher;
import 'package:dio/dio.dart' show DioMediaType, FormData, MultipartFile;
import 'package:msx/msx_biz/msx_xcard/msx_service/msx_xcard_2fa_service.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_lang_utils.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

/// 全球速汇接口 GET 请求执行器签名，支持在单元测试中注入无网络桩函数以验证路径与查询参数契约
typedef MSXGlobalTransferGetHandler = Future<dynamic> Function({
  required String path,
  Map<String, dynamic>? queryParameters,
  Map<String, dynamic>? headers,
});

/// 全球速汇接口 POST 请求执行器签名，支持在单元测试中注入无网络桩函数以验证路径与请求体契约
typedef MSXGlobalTransferPostHandler = Future<dynamic> Function({
  required String path,
  Map<String, dynamic>? data,
  Map<String, dynamic>? headers,
});

/// XCard/全球速汇文件上传执行器签名，默认通过 [MSXRequest.upload] 调用 `/ex/user/file/upload`，支持单测注入桩函数隔离网络
typedef MSXGlobalTransferUploadHandler = Future<dynamic> Function({
  required String path,
  required FormData formData,
  ApiErrorHandler? apiErrorHandler,
});

/// XCard/全球速汇文件上传业务异常
///
/// 承载预校验失败或后端 `POST /ex/user/file/upload` 返回的 `msg` / `msgInfo.template` 提示，
/// 便于 UI 层优先映射本地化多语言 key（[trKey]）或展示后端明确业务错误文案（[backendMessage]）。
class MSXXCardFileUploadException implements Exception {
  final String message;
  final String? trKey;
  final String? backendMessage;
  final String? code;

  const MSXXCardFileUploadException({
    required this.message,
    this.trKey,
    this.backendMessage,
    this.code,
  });

  @override
  String toString() =>
      'MSXXCardFileUploadException(code: $code, trKey: $trKey, message: $message)';
}

/// 全球速汇 (Global Transfer) 接口层
///
/// 封装所有 `/api/xcard/gt/*`、资金账户可用余额 `/ex/spot/balance/fundAccount/balances` 及网关文件上传 `/ex/user/file/upload`（`type=XCARD`），
/// 供 Controller 与页面统一调度，遵守架构分层原则，Widget 不直接调用 Dio/MSXRequest。
class MSXGlobalTransferRepository {
  /// 资金账户资产余额接口路径（`GET /ex/spot/balance/fundAccount/balances`，读取 `assets[usdt].walletBalance`）
  static const String fundAccountBalancesPath =
      '/ex/spot/balance/fundAccount/balances';

  /// App 网关用户中心统一文件上传路径（服务 `biz-user` `FileController`：`POST /ex/user/file/upload`）
  static const String xcardFileUploadPath = '/ex/user/file/upload';

  /// XCard/全球速汇文件上传业务类型（对应 S3 目录 `{tenantId}/user/xcard/`，未部署该分支的环境自动回退至 `common` 目录）
  static const String xcardFileUploadBizType = 'XCARD';

  /// 单文件大小上限 50MB（对齐后端 `File size is not allowed to exceed 50M` 限制）
  static const int maxUploadFileBytes = 50 * 1024 * 1024;

  /// 后端扩展名白名单（不区分大小写：图片/文档与视频）
  static const Set<String> allowedUploadExtensions = <String>{
    'bmp',
    'jpg',
    'jpeg',
    'png',
    'gif',
    'webp',
    'pdf',
    'mp4',
    'ogg',
    'webm',
    '3gp',
    'mov',
  };

  final MSXGlobalTransferGetHandler _getHandler;
  final MSXGlobalTransferPostHandler _postHandler;
  final MSXGlobalTransferUploadHandler _uploadHandler;

  /// 构造全球速汇仓储实例：默认委托 [MSXRequest] 发起业务请求与 multipart 文件上传，支持注入桩函数用于隔离测试
  MSXGlobalTransferRepository({
    MSXRequest? request,
    MSXGlobalTransferGetHandler? getHandler,
    MSXGlobalTransferPostHandler? postHandler,
    MSXGlobalTransferUploadHandler? uploadHandler,
  })  : _getHandler = getHandler ??
            ((
                {required String path,
                Map<String, dynamic>? queryParameters,
                Map<String, dynamic>? headers}) async {
              // 若测试仅注入了无网络 postHandler 且未显式提供 request/getHandler，则拦截真实网络调用返回 null
              if (postHandler != null && request == null) {
                return null;
              }
              final client = request ?? MSXRequest();
              return client.get(
                path: path,
                queryParameters: queryParameters,
                headers: headers,
              );
            }),
        _postHandler = postHandler ??
            ((
                {required String path,
                Map<String, dynamic>? data,
                Map<String, dynamic>? headers}) {
              final client = request ?? MSXRequest();
              return client.post(path: path, data: data, headers: headers);
            }),
        _uploadHandler = uploadHandler ??
            ((
                {required String path,
                required FormData formData,
                ApiErrorHandler? apiErrorHandler}) {
              final client = request ?? MSXRequest();
              return client.upload(
                path: path,
                formData: formData,
                apiErrorHandler: apiErrorHandler,
              );
            });

  /// 解析当前应用语言并转换为 XCard 服务识别的 `my-stonks-lang` 请求头值
  /// 优先读取 `MSXAppInfoManager().appInfo?.lang`，未注入时回退系统 `PlatformDispatcher` 语言环境，不依赖具体状态管理方案。
  static String resolveXCardRequestLanguage() {
    final appLang = MSXAppInfoManager().appInfo?.lang?.trim() ?? '';
    if (appLang.isNotEmpty) {
      return MSXLanguageUtils.getMyStonksLanguageCode(appLang);
    }
    final locale = PlatformDispatcher.instance.locale;
    final country = (locale.countryCode ?? '').toUpperCase();
    final script = (locale.scriptCode ?? '').toLowerCase();
    if (country == 'TW' ||
        country == 'HK' ||
        country == 'MO' ||
        script == 'hant') {
      return 'zh_TW';
    }
    return MSXLanguageUtils.getMyStonksLanguageCode(locale.languageCode);
  }

  /// 为 `/api/xcard/` 业务接口自动补充 `my-stonks-lang` 语言头（保留调用方显式传入的覆盖值，非 XCard 网关路径原样透传）
  Map<String, dynamic>? _resolveHeadersForPath(
    String path,
    Map<String, dynamic>? headers,
  ) {
    if (!path.startsWith('/api/xcard/')) {
      return headers;
    }
    if (headers != null && headers.containsKey('my-stonks-lang')) {
      return headers;
    }
    return <String, dynamic>{
      if (headers != null) ...headers,
      'my-stonks-lang': resolveXCardRequestLanguage(),
    };
  }

  Future<dynamic> _get(String path,
          [Map<String, dynamic>? queryParameters,
          Map<String, dynamic>? headers]) =>
      _getHandler(
          path: path,
          queryParameters: queryParameters,
          headers: _resolveHeadersForPath(path, headers));

  Future<dynamic> _post(String path,
          [Map<String, dynamic>? data, Map<String, dynamic>? headers]) =>
      _postHandler(
          path: path,
          data: data ?? const <String, dynamic>{},
          headers: _resolveHeadersForPath(path, headers));

  /// 获取资金账户资产余额列表 (GET /ex/spot/balance/fundAccount/balances)
  Future<dynamic> getFundAccountBalances([
    Map<String, dynamic>? queryParameters,
  ]) =>
      _get(fundAccountBalancesPath, queryParameters);

  /// 通过统一安全中心 `faBizType=21` 校验 6 位谷歌验证码并换取 32 位一次性 `faResultId`
  Future<MSXXCard2FaExchangeResult> exchangeGoogle2FaCode(
    String googleCode, {
    String? faBizType,
  }) {
    return MSXXCard2FaService(
      getHandler: (
              {required String path, Map<String, dynamic>? queryParameters}) =>
          _get(path, queryParameters),
    ).exchangeGoogleCode(
      googleCode,
      faBizType: faBizType,
    );
  }

  /// 获取支持的币种 (POST /api/xcard/gt/availableCurrencies)
  Future<dynamic> getAvailableCurrencies([Map<String, dynamic>? data]) =>
      _post('/api/xcard/gt/availableCurrencies', data);

  /// 获取法币汇率与手续费 (POST /api/xcard/gt/exchangeRate)
  Future<dynamic> getExchangeRate(Map<String, dynamic> data) =>
      _post('/api/xcard/gt/exchangeRate', data);

  /// 获取币种字段参数/汇款目的等动态表单 (POST /api/xcard/gt/availableFieldParams)
  Future<dynamic> getAvailableFieldParams([Map<String, dynamic>? data]) =>
      _post('/api/xcard/gt/availableFieldParams', data);

  /// 获取国家/州列表 (POST /api/xcard/gt/states)
  Future<dynamic> getGtStates([Map<String, dynamic>? data]) =>
      _post('/api/xcard/gt/states', data);

  /// 获取银行城市列表 (POST /api/xcard/gt/availableBankCities)
  Future<dynamic> getAvailableBankCities([Map<String, dynamic>? data]) =>
      _post('/api/xcard/gt/availableBankCities', data);

  /// 获取汇款人列表 (POST /api/xcard/gt/kyc/clientSenders)
  Future<dynamic> getClientSenders([Map<String, dynamic>? data]) =>
      _post('/api/xcard/gt/kyc/clientSenders', data);

  /// 获取汇款人详情 (POST /api/xcard/gt/kyc/getClientSender)
  Future<dynamic> getClientSender([Map<String, dynamic>? data]) =>
      _post('/api/xcard/gt/kyc/getClientSender', data);

  /// 更新/创建汇款人KYC (POST /api/xcard/gt/kyc/upsertClientSender)
  Future<dynamic> upsertClientSender(Map<String, dynamic> data) =>
      _post('/api/xcard/gt/kyc/upsertClientSender', data);

  /// 获取汇款人KYC状态 (POST /api/xcard/gt/kyc/clientSenderStatus)
  Future<dynamic> getClientSenderStatus([Map<String, dynamic>? data]) =>
      _post('/api/xcard/gt/kyc/clientSenderStatus', data);

  /// 获取收款人列表 (POST /api/xcard/gt/kyc/clientReceivers)
  Future<dynamic> getClientReceivers([Map<String, dynamic>? data]) =>
      _post('/api/xcard/gt/kyc/clientReceivers', data);

  /// 添加收款人 (POST /api/xcard/gt/kyc/addClientReceiver)
  Future<dynamic> addClientReceiver(Map<String, dynamic> data) =>
      _post('/api/xcard/gt/kyc/addClientReceiver', data);

  /// 更新收款人KYC (POST /api/xcard/gt/kyc/upsertClientReceiver)
  Future<dynamic> upsertClientReceiver(Map<String, dynamic> data) =>
      _post('/api/xcard/gt/kyc/upsertClientReceiver', data);

  /// 发起汇款创建订单 (POST /api/xcard/gt/transaction/transfer)
  Future<dynamic> transfer(Map<String, dynamic> data) =>
      _post('/api/xcard/gt/transaction/transfer', data);

  /// 历史汇款列表 (POST /api/xcard/gt/transaction/list)
  Future<dynamic> getTransactionList(Map<String, dynamic> data) =>
      _post('/api/xcard/gt/transaction/list', data);

  /// 汇款订单详情查询 (POST /api/xcard/gt/transaction/detail)
  Future<dynamic> getTransactionDetail(Map<String, dynamic> data) =>
      _post('/api/xcard/gt/transaction/detail', data);

  /// 提交合规性检查材料 RFI (POST /api/xcard/gt/submitRfi)
  Future<dynamic> submitRfi(Map<String, dynamic> data) =>
      _post('/api/xcard/gt/submitRfi', data);

  /// 动态字段多语言翻译 (POST /api/xcard/gt/fieldsTranslation)
  Future<dynamic> getFieldsTranslation([Map<String, dynamic>? data]) =>
      _post('/api/xcard/gt/fieldsTranslation', data);

  /// 根据字节头魔数或 MIME 类型推断白名单内的安全扩展名（用于处理移动端临时文件缺少后缀或 iOS HEIC 已转码为 JPEG 的场景）
  static String? _detectWhitelistedExtension({
    String? mimeType,
    Uint8List? bytes,
  }) {
    if (bytes != null && bytes.length >= 4) {
      // PNG: 89 50 4E 47
      if (bytes[0] == 0x89 &&
          bytes[1] == 0x50 &&
          bytes[2] == 0x4E &&
          bytes[3] == 0x47) {
        return 'png';
      }
      // JPEG: FF D8 FF
      if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
        return 'jpg';
      }
      // GIF: 47 49 46 38 ("GIF8")
      if (bytes[0] == 0x47 &&
          bytes[1] == 0x49 &&
          bytes[2] == 0x46 &&
          bytes[3] == 0x38) {
        return 'gif';
      }
      // PDF: 25 50 44 46 ("%PDF")
      if (bytes[0] == 0x25 &&
          bytes[1] == 0x50 &&
          bytes[2] == 0x44 &&
          bytes[3] == 0x46) {
        return 'pdf';
      }
      // WEBP: "RIFF" .... "WEBP"
      if (bytes.length >= 12 &&
          bytes[0] == 0x52 &&
          bytes[1] == 0x49 &&
          bytes[2] == 0x46 &&
          bytes[3] == 0x46 &&
          bytes[8] == 0x57 &&
          bytes[9] == 0x45 &&
          bytes[10] == 0x42 &&
          bytes[11] == 0x50) {
        return 'webp';
      }
    }
    if (bytes != null &&
        bytes.length >= 2 &&
        bytes[0] == 0x42 &&
        bytes[1] == 0x4D) {
      return 'bmp';
    }

    final normalizedMime = (mimeType ?? '').trim().toLowerCase();
    switch (normalizedMime) {
      case 'image/png':
        return 'png';
      case 'image/jpeg':
      case 'image/jpg':
        return 'jpg';
      case 'image/webp':
        return 'webp';
      case 'image/gif':
        return 'gif';
      case 'image/bmp':
        return 'bmp';
      case 'application/pdf':
        return 'pdf';
      case 'video/mp4':
        return 'mp4';
      case 'video/ogg':
        return 'ogg';
      case 'video/webm':
        return 'webm';
      case 'video/3gpp':
        return '3gp';
      case 'video/quicktime':
        return 'mov';
      default:
        return null;
    }
  }

  /// 规范化并校验上传文件名：
  /// 1. 后端要求文件名必须携带扩展名（无后缀可能直接触发服务端空值错误）；无后缀时按魔数/MIME/默认 `.jpg` 自动补齐。
  /// 2. 严格校验后端扩展名白名单；针对 iOS 相册文件名残留 `.heic`/`.heif` 但实际字节已由 ImagePicker 转码为 JPEG/PNG 的情况自动修正后缀。
  static String normalizeUploadFileName(
    String fileName, {
    String? mimeType,
    Uint8List? bytes,
  }) {
    var base = fileName.trim();
    final slashIdx = base.lastIndexOf('/');
    if (slashIdx >= 0) {
      base = base.substring(slashIdx + 1);
    }
    final backslashIdx = base.lastIndexOf(r'\');
    if (backslashIdx >= 0) {
      base = base.substring(backslashIdx + 1);
    }
    base = base.trim();

    final detectedExt =
        _detectWhitelistedExtension(mimeType: mimeType, bytes: bytes);
    final fallbackExt = detectedExt ?? 'jpg';
    final defaultStem = 'xcard_${DateTime.now().millisecondsSinceEpoch}';

    if (base.isEmpty) {
      return '$defaultStem.$fallbackExt';
    }

    final lastDot = base.lastIndexOf('.');
    // 无扩展名或以 `.` 结尾（如 `image_123` 或 `photo.`）：自动补全安全扩展名，防止后端无后缀空值报错
    if (lastDot < 0 || lastDot == base.length - 1) {
      final rawStem =
          lastDot == base.length - 1 ? base.substring(0, lastDot).trim() : base;
      final stem = rawStem.isEmpty ? defaultStem : rawStem;
      return '$stem.$fallbackExt';
    }

    final rawStem = lastDot == 0 ? defaultStem : base.substring(0, lastDot);
    final stem = rawStem.trim().isEmpty ? defaultStem : rawStem.trim();
    final rawExt = base.substring(lastDot + 1).trim();
    final lowerExt = rawExt.toLowerCase();

    if (allowedUploadExtensions.contains(lowerExt)) {
      return '$stem.$rawExt';
    }

    // iOS 选图设置 imageQuality 后字节实际已转码为 JPEG，但部分系统版本文件名仍保留 .HEIC/.HEIF
    if ((lowerExt == 'heic' || lowerExt == 'heif') && detectedExt != null) {
      return '$stem.$detectedExt';
    }

    throw const MSXXCardFileUploadException(
      message: 'Please upload the correct file type',
      trKey: 'upload_invalid_file_type',
    );
  }

  /// 根据规范化后的文件名后缀与可选 MIME 类型推导上传 Multipart Content-Type
  static String inferUploadContentType(String fileName, {String? mimeType}) {
    final trimmedMime = mimeType?.trim() ?? '';
    final lowerMime = trimmedMime.toLowerCase();
    if (trimmedMime.isNotEmpty &&
        lowerMime != 'image/heic' &&
        lowerMime != 'image/heif' &&
        trimmedMime.contains('/')) {
      return trimmedMime;
    }
    final lower = fileName.trim().toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.gif')) return 'image/gif';
    if (lower.endsWith('.bmp')) return 'image/bmp';
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.mp4')) return 'video/mp4';
    if (lower.endsWith('.ogg')) return 'video/ogg';
    if (lower.endsWith('.webm')) return 'video/webm';
    if (lower.endsWith('.3gp')) return 'video/3gpp';
    if (lower.endsWith('.mov')) return 'video/quicktime';
    return 'image/jpeg';
  }

  /// 将后端 `FileController` 标准错误提示映射为前端多语言 key（未知文案返回 null 以保留后端原文或通用兜底）
  static String? _mapBackendUploadMessageToTrKey(String rawMsg) {
    final lower = rawMsg.trim().toLowerCase();
    if (lower.isEmpty) return null;
    if (lower.contains('please upload the correct file type')) {
      return 'upload_invalid_file_type';
    }
    if (lower.contains('the file content is empty')) {
      return 'upload_file_empty';
    }
    if (lower.contains('file size is not allowed to exceed 50m')) {
      return 'upload_file_too_large';
    }
    if (lower.contains('the operation is too frequent')) {
      return 'upload_too_frequent';
    }
    if (lower == 'system error' || lower == 'system error.') {
      return 'upload_failed_retry';
    }
    return null;
  }

  /// 从后端失败响应体（`msg` 或 `msgInfo.template`）提取可读错误文案
  static String _extractBackendUploadErrorMessage(
    dynamic body, {
    String fallback = '',
  }) {
    if (body is Map) {
      final msg = body['msg']?.toString().trim() ?? '';
      if (msg.isNotEmpty) return msg;
      final msgInfo = body['msgInfo'];
      if (msgInfo is Map) {
        final template = msgInfo['template']?.toString().trim() ?? '';
        if (template.isNotEmpty) return template;
      }
      final info = body['info']?.toString().trim() ?? '';
      if (info.isNotEmpty) return info;
    }
    return fallback.trim();
  }

  /// 通过 App 网关 `POST /ex/user/file/upload`（`multipart/form-data`，`type=XCARD`）上传文件并返回 S3 URL
  ///
  /// 对齐后端《文件上传接口文档》：
  /// - 表单字段：`file`（必传且文件名必须带白名单扩展名）、`type`（默认 `'XCARD'`）
  /// - 大小限制：非空且不超过 50MB
  /// - 响应解析：兼容 `MSXDioWrapper` 解包后的 `List`（取 `data[0]`）及未解包完整信封 `Map`
  /// - 鉴权边界：401 登录态失效交由 `MSXDioWrapper` 统一登出跳转，不吞掉鉴权错误
  Future<String> uploadXCardFile({
    required Uint8List bytes,
    required String fileName,
    String? mimeType,
    String bizType = xcardFileUploadBizType,
  }) async {
    if (bytes.isEmpty) {
      throw const MSXXCardFileUploadException(
        message: 'The file content is empty',
        trKey: 'upload_file_empty',
      );
    }
    if (bytes.length > maxUploadFileBytes) {
      throw const MSXXCardFileUploadException(
        message: 'File size is not allowed to exceed 50M',
        trKey: 'upload_file_too_large',
      );
    }

    final safeFileName = normalizeUploadFileName(
      fileName,
      mimeType: mimeType,
      bytes: bytes,
    );
    final contentType =
        inferUploadContentType(safeFileName, mimeType: mimeType);

    final formData = FormData.fromMap(<String, dynamic>{
      'type': bizType,
      'file': MultipartFile.fromBytes(
        bytes,
        filename: safeFileName,
        contentType: DioMediaType.parse(contentType),
      ),
    });

    dynamic response;
    try {
      response = await _uploadHandler(
        path: xcardFileUploadPath,
        formData: formData,
        // 401 登录失效保留给全局统一鉴权跳转，其余业务错误由页面层单次提示，避免全局与页面重复弹双 Toast
        apiErrorHandler: (MSXJCBizError e) =>
            e.type != MSXJCErrorType.unauthorized,
      );
    } on MSXJCBizError catch (e) {
      if (e.type == MSXJCErrorType.unauthorized) {
        rethrow;
      }
      final backendMsg = _extractBackendUploadErrorMessage(
        e.responseBody,
        fallback: e.message,
      );
      final trKey = _mapBackendUploadMessageToTrKey(backendMsg);
      throw MSXXCardFileUploadException(
        message: backendMsg.isNotEmpty ? backendMsg : 'Upload failed',
        trKey: trKey,
        backendMessage: backendMsg.isNotEmpty ? backendMsg : null,
        code: e.code,
      );
    }

    return _parseUploadedFileUrl(response);
  }

  /// 判断上传异常是否为 401 登录态失效（该场景已由全局鉴权拦截器统一登出并跳转登录页，页面无需重复弹业务失败 Toast）
  static bool isUnauthorizedUploadError(Object error) =>
      error is MSXJCBizError && error.type == MSXJCErrorType.unauthorized;

  /// 解析 `/ex/user/file/upload` 返回的文件 URL（兼容已解包 `List`、完整响应 `Map` 与单字符串）
  static String _parseUploadedFileUrl(dynamic response) {
    if (response is List) {
      for (final item in response) {
        final url = item?.toString().trim() ?? '';
        if (url.isNotEmpty) return url;
      }
      throw const MSXXCardFileUploadException(
        message: 'Upload response data list is empty',
        trKey: 'upload_failed_retry',
      );
    }

    if (response is String) {
      final url = response.trim();
      if (url.isNotEmpty) return url;
    }

    if (response is Map) {
      final code = response['code'];
      final isCodeFailure = code != null &&
          code != 200 &&
          code != 0 &&
          code != '200' &&
          code != '0';
      if (response['success'] == false || isCodeFailure) {
        final backendMsg = _extractBackendUploadErrorMessage(response);
        final trKey = _mapBackendUploadMessageToTrKey(backendMsg);
        throw MSXXCardFileUploadException(
          message: backendMsg.isNotEmpty ? backendMsg : 'Upload failed',
          trKey: trKey ?? (backendMsg.isEmpty ? 'upload_failed_retry' : null),
          backendMessage: backendMsg.isNotEmpty ? backendMsg : null,
          code: code?.toString(),
        );
      }

      final innerData = response['data'];
      if (innerData is List) {
        for (final item in innerData) {
          final url = item?.toString().trim() ?? '';
          if (url.isNotEmpty) return url;
        }
        final backendMsg = _extractBackendUploadErrorMessage(response);
        final trKey = _mapBackendUploadMessageToTrKey(backendMsg);
        throw MSXXCardFileUploadException(
          message: backendMsg.isNotEmpty
              ? backendMsg
              : 'Upload response data list is empty',
          trKey: trKey ?? (backendMsg.isEmpty ? 'upload_failed_retry' : null),
          backendMessage: backendMsg.isNotEmpty ? backendMsg : null,
          code: code?.toString(),
        );
      }
      if (innerData is String && innerData.trim().isNotEmpty) {
        return innerData.trim();
      }
    }

    throw const MSXXCardFileUploadException(
      message: 'Unexpected upload response format',
      trKey: 'upload_failed_retry',
    );
  }
}
