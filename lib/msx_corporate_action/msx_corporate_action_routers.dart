import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_corporate_action/msx_corporate_action_detail_page.dart';
import 'package:msx/msx_corporate_action/msx_corporate_action_page.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_item.dart';
import 'package:msx/msx_corporate_action/msx_corporate_action_rules_page.dart';
import 'package:msx/msx_corporate_action/msx_repository/msx_corporate_action_repository.dart';

/// 公司行动路由。页面需要登录，登录拦截由入口（个人中心）统一处理。
class MSXCorporateActionRouters {
  MSXCorporateActionRouters._();

  /// 公司行动页面路径
  static const corporateActionPath = '/corporate-action';

  /// 公司行动规则说明页路径。规则是静态说明，不依赖登录态。
  static const rulesPath = '/corporate-action/rules';

  /// 公司行动详情页路径；记录通过 `extra` 传入。
  static const detailPath = '/corporate-action/detail';

  /// 测试替换点：路由构造公司行动页时使用的仓库，生产环境保持 null 走真实接口。
  @visibleForTesting
  static MSXCorporateActionRepository? repositoryOverride;

  static final routersList = [
    GoRoute(
      path: corporateActionPath,
      builder: (context, state) =>
          MSXCorporateActionPage(repository: repositoryOverride),
    ),
    GoRoute(
      path: rulesPath,
      builder: (context, state) => const MSXCorporateActionRulesPage(),
    ),
    GoRoute(
      path: detailPath,
      builder: (context, state) {
        final item = state.extra;
        // 外部链接或异常跳转没带记录时，回到公司行动主页而不是崩溃
        if (item is! MSXCorporateActionItem) {
          return MSXCorporateActionPage(repository: repositoryOverride);
        }
        // 列表点击进入：携带记录，先展示再请求详情刷新
        return MSXCorporateActionDetailPage(
            item: item, repository: repositoryOverride);
      },
    ),
  ];

  static void open(BuildContext context) {
    context.push(corporateActionPath);
  }

  /// 打开规则说明页
  static void openRules(BuildContext context) {
    context.push(rulesPath);
  }

  /// 打开某条公司行动的详情页
  static void openDetail(BuildContext context, MSXCorporateActionItem item) {
    context.push(detailPath, extra: item);
  }
}
