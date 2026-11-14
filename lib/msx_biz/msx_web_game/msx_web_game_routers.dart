import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'msx_web_game_config.dart';

/// WebGame 容器页的路由路径与跳转入口。
class MSXWebGameRouters {
  const MSXWebGameRouters._();

  /// 路由路径；参数 appId、uri、title、theme 通过 query 传递。
  static const String path = '/web-game';

  /// 组装路由地址，空参数不拼接。
  static String buildLocation({
    required String appId,
    String? uri,
    String? title,
    String? theme,
  }) {
    return Uri(
      path: path,
      queryParameters: {
        'appId': appId,
        if (uri != null && uri.isNotEmpty) 'uri': uri,
        if (title != null && title.isNotEmpty) 'title': title,
        if (theme != null && theme.isNotEmpty) 'theme': theme,
      },
    ).toString();
  }

  /// 打开 AI 量化：按当前环境取对应的应用 ID 与 H5 地址。
  static void openAiQuant(BuildContext context) {
    final entry = resolveAiQuantEntry();
    context.push(buildLocation(
      appId: entry.appId,
      uri: entry.uri,
      theme: entry.theme,
    ));
  }
}
