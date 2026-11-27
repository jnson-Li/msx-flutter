import 'package:dio/dio.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_lang_utils.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

class MSXHomeAnnouncementCategory {
  const MSXHomeAnnouncementCategory(
      {required this.id, required this.name, required this.slug});
  final int id;
  final String name;
  final String slug;
}

class MSXHomeAnnouncement {
  const MSXHomeAnnouncement(
      {required this.id,
      required this.title,
      required this.slug,
      this.publishTime});
  final String id;
  final String title;
  final String slug;
  final dynamic publishTime;
}

class MSXHomeAnnouncementDetail {
  const MSXHomeAnnouncementDetail({
    required this.id,
    required this.title,
    required this.content,
    this.publishTime,
  });
  final String id;
  final String title;
  final String content;
  final int? publishTime;
}

/// Web 帮助中心的公开分类及文章接口；语言与帮助中心路由使用同一口径。
class MSXHomeAnnouncementRepository {
  MSXHomeAnnouncementRepository(
      {Future<dynamic> Function(String, Map<String, dynamic>)? post,
      Dio? detailDio})
      : _post = post,
        _detailDio = detailDio;
  final Future<dynamic> Function(String, Map<String, dynamic>)? _post;
  Dio? _detailDio;
  static final Dio _sharedDetailDio = _configureDetailDio(
      MSXRequest().createStandaloneDio(enableDebugTools: false));

  Dio get _publicDetailDio {
    if (_detailDio == null) return _sharedDetailDio;
    final existing = _detailDio;
    if (existing != null && _detailDioConfigured) return existing;
    final dio = _configureDetailDio(existing!);
    _detailDio = dio;
    _detailDioConfigured = true;
    return dio;
  }

  static Dio _configureDetailDio(Dio dio) {
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      options.headers['Authorization'] = '';
      options.headers['userId'] = '';
      options.headers['token'] = '';
      handler.next(options);
    }));
    return dio;
  }

  bool _detailDioConfigured = false;

  Future<dynamic> _requestDetail(String path, Map<String, dynamic> data) async {
    final app = MSXAppInfoManager();
    final lang =
        MSXLanguageUtils.getHttpApiLanguageCode(app.appInfo?.lang ?? 'en');
    final response = await _publicDetailDio.post(
      '${app.getScheme()}://${app.h5Host}$path',
      data: {...data, 'lang': lang},
      options: Options(
          headers: {'lang': lang, 'my-stonks-lang': lang, 'source': 'web'}),
    );
    return MSXDioWrapper.responseWrapper(response);
  }

  static Future<dynamic> _request(String path, Map<String, dynamic> data) {
    final lang = MSXLanguageUtils.getHttpApiLanguageCode(
        MSXAppInfoManager().appInfo?.lang ?? 'en');
    return MSXRequest().post(
        path: path,
        data: {...data, 'lang': lang},
        headers: {'my-stonks-lang': lang, 'source': 'web'});
  }

  Future<List<MSXHomeAnnouncementCategory>> categories() async {
    final data = await (_post ?? _requestDetail)(
        '/api/v1/help-center/announce-category/list',
        {'pageIndex': 1, 'pageSize': 50});
    if (data is! Map || data['list'] is! List) {
      throw const FormatException('Invalid announcement categories');
    }
    return [
      for (final row in data['list'])
        if (row is Map &&
            int.tryParse('${row['id']}') != null &&
            (row['name']?.toString().trim().isNotEmpty ?? false))
          MSXHomeAnnouncementCategory(
              id: int.parse('${row['id']}'),
              name: row['name'].toString(),
              slug: (row['urlSlug'] ?? row['id']).toString())
    ];
  }

  Future<List<MSXHomeAnnouncement>> articles(int categoryId,
      {int page = 1}) async {
    final data = await (_post ?? _requestDetail)(
        '/api/v1/help-center/article/list', {
      'contentType': 2,
      'categoryId': categoryId,
      'pageIndex': page,
      'pageSize': 10
    });
    if (data is! Map || data['list'] is! List) {
      throw const FormatException('Invalid announcement articles');
    }
    return [
      for (final row in data['list'])
        if (row is Map && (row['title']?.toString().trim().isNotEmpty ?? false))
          MSXHomeAnnouncement(
              id: (row['uniqueId'] ?? row['id'] ?? '').toString(),
              title: row['title'].toString(),
              slug: (row['urlSlug'] ?? row['uniqueId'] ?? row['id'] ?? '')
                  .toString(),
              publishTime: row['publishTime'])
    ];
  }

  /// 公开详情使用 Web 帮助中心相同的 uniqueId 和当前语言。
  Future<MSXHomeAnnouncementDetail> detail(String id) async {
    final key = id.trim();
    if (key.isEmpty) throw ArgumentError.value(id, 'id');
    final data = await (_post ?? _requestDetail)(
        '/api/v1/help-center/article/detail', {'uniqueId': key});
    if (data is! Map ||
        data['content'] is! String ||
        (data['title']?.toString().trim().isNotEmpty != true)) {
      throw const FormatException('Invalid announcement detail');
    }
    final rawTime = data['publishTime'];
    final timestamp = rawTime is int ? rawTime : int.tryParse('$rawTime');
    final millis = timestamp != null && timestamp > 0
        ? (timestamp < 10000000000 ? timestamp * 1000 : timestamp)
        : null;
    return MSXHomeAnnouncementDetail(
      id: (data['uniqueId'] ?? key).toString(),
      title: data['title'].toString(),
      content: data['content'] as String,
      publishTime: millis,
    );
  }

  /// 报名需要登录态，由服务端判断活动状态及是否已报名。
  Future<Map> signup(String id) async {
    final key = id.trim();
    if (key.isEmpty) throw ArgumentError.value(id, 'id');
    final data = await (_post ?? _request)(
        '/api/v1/help-center/article/activity-signup', {'uniqueId': key});
    if (data is! Map) throw const FormatException('Invalid signup response');
    return data;
  }
}
