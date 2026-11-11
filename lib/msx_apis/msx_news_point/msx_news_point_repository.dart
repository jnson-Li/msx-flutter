import 'package:msx/msx_apis/msx_news_point/msx_news_point_detail_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_model.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

/// 麦点网络数据仓库
/// 统一管理麦点资讯列表与详情的接口请求
class MSXNewsPointRepository {
  /// 分类置顶文章列表接口
  static const String classifyPositionPath =
      '/api/v1/m_point/classify/classify-position';

  /// 文章详情接口
  static const String articleDetailPath = '/api/v1/m_point/article/detail';

  /// 可选的底层请求执行器（便于单元测试 Mock 注入，默认使用 [MSXRequest().post]）
  final Future<dynamic> Function({
    required String path,
    dynamic data,
    bool Function(dynamic error)? apiErrorHandler,
  })? _requestExecutor;

  MSXNewsPointRepository({
    Future<dynamic> Function({
      required String path,
      dynamic data,
      bool Function(dynamic error)? apiErrorHandler,
    })? requestExecutor,
  }) : _requestExecutor = requestExecutor;

  Future<dynamic> _post({
    required String path,
    dynamic data,
    bool Function(dynamic error)? apiErrorHandler,
  }) async {
    if (_requestExecutor != null) {
      return _requestExecutor!(
        path: path,
        data: data,
        apiErrorHandler: apiErrorHandler,
      );
    }
    return MSXRequest().post(
      path: path,
      data: data,
      apiErrorHandler: apiErrorHandler,
    );
  }

  /// 获取麦点分类置顶文章列表
  ///
  /// [placeType] 位置类型，固定 1
  /// [articleSize] 每个分类下最大文章数量，固定 3
  Future<List<MSXNewsPointSection>> getClassifyPosition({
    int placeType = 1,
    int articleSize = 3,
  }) async {
    final result = await _post(
      path: classifyPositionPath,
      data: {
        'place_type': placeType,
        'article_size': articleSize,
      },
    );

    if (result == null) return [];

    final List<MSXNewsPointSection> sections = [];
    List? rawList;

    if (result is Map) {
      rawList = result['list'];
    } else if (result is List) {
      rawList = result;
    }

    if (rawList != null) {
      for (final item in rawList) {
        if (item is Map<String, dynamic>) {
          final section = MSXNewsPointSection.fromJson(item);
          if (section != null) {
            sections.add(section);
          }
        }
      }
    }

    return sections;
  }

  /// 获取文章详情
  ///
  /// [id] 文章 ID
  /// [channelType] 渠道来源标识，默认 10001 (其他)
  Future<MSXNewsPointDetailModel?> getArticleDetail({
    required int id,
    int channelType = 10001,
  }) async {
    if (id <= 0) return null;

    final result = await _post(
      path: articleDetailPath,
      data: {
        'id': id,
        'link_type': channelType,
      },
      apiErrorHandler: (error) => true, // 详情加载失败由业务页面控制展示重试态
    );

    if (result == null || result is! Map<String, dynamic>) {
      return null;
    }

    return MSXNewsPointDetailModel.fromJson(result);
  }
}
