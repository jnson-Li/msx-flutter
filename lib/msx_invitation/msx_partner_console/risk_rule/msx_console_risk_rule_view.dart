import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_refresh.dart';
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:get/get.dart';
import 'package:msx/msx_apis/msx_invitation/msx_partner_console_repository.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_cards.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_controller_scope.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_json.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_mock.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_state_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/msx_console_data_sources.dart';
import 'package:msx/msx_apis/msx_starter/msx_starter_repository.dart';

/// 风控规则数据源：返回服务端按语言下发的规则 HTML。
abstract class MSXConsoleRiskRuleDataSource {
  Future<String> fetchRules();
}

/// 风控规则接口实现，与 Web 端一样直接使用接口返回的 HTML 正文。
class MSXConsoleRiskRuleRemoteDataSource
    implements MSXConsoleRiskRuleDataSource {
  MSXConsoleRiskRuleRemoteDataSource({MSXPartnerConsoleRepository? repository})
      : _repository = repository ?? MSXPartnerConsoleRepository();

  final MSXPartnerConsoleRepository _repository;

  @override
  Future<String> fetchRules() async =>
      MSXConsoleJson.string(await _repository.riskRule());
}

/// 示例数据：设计稿未提供规则正文，这里只放明确标注为示例的占位内容。
class MSXConsoleRiskRuleMockDataSource implements MSXConsoleRiskRuleDataSource {
  MSXConsoleRiskRuleMockDataSource({
    this.scenario = MSXConsoleMockScenario.normal,
  });

  final MSXConsoleMockScenario scenario;

  static const sampleHtml = '<h3>Sample rule 1</h3>'
      '<p>Rule content is provided by the server. This is sample text.</p>'
      '<h3>Sample rule 2</h3>'
      '<p>Multiple paragraphs are displayed in order.</p>';

  @override
  Future<String> fetchRules() {
    return MSXConsoleMock.respond(
      () => scenario == MSXConsoleMockScenario.empty ? '' : sampleHtml,
      scenario: scenario,
    );
  }
}

/// 风控规则页 Controller：进入时加载一次，失败可重试。
class MSXConsoleRiskRuleController extends GetxController {
  MSXConsoleRiskRuleController({MSXConsoleRiskRuleDataSource? dataSource})
      : _dataSource = dataSource ?? MSXConsoleDataSources.riskRule();

  final MSXConsoleRiskRuleDataSource _dataSource;
  final Rx<MSXConsoleLoadStatus> status = MSXConsoleLoadStatus.loading.obs;

  /// 规则正文 HTML；为空时展示空状态
  final RxString html = ''.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    status.value = MSXConsoleLoadStatus.loading;
    try {
      final result = (await _dataSource.fetchRules()).trim();
      if (isClosed) {
        return;
      }
      html.value = result;
      status.value = MSXConsoleLoadStatus.fromCount(result.isEmpty ? 0 : 1);
    } catch (error) {
      logger.e(
          'partner console risk rules failed: errorType=${error.runtimeType}');
      if (!isClosed) {
        status.value = MSXConsoleLoadStatus.error;
      }
    }
  }
}

/// 风控规则：一张卡片内渲染服务端下发的规则 HTML，正文 14 号二级色。
class MSXConsoleRiskRuleView extends StatelessWidget {
  const MSXConsoleRiskRuleView({super.key, this.create});

  final MSXConsoleRiskRuleController Function()? create;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return MSXConsoleControllerScope<MSXConsoleRiskRuleController>(
      create: create ?? MSXConsoleRiskRuleController.new,
      builder: (context, controller) => Obx(() {
          final status = controller.status.value;
          if (status != MSXConsoleLoadStatus.content) {
            return MSXConsoleRefresh(
              onRefresh: controller.load,
              child: ListView(
              children: [
                MSXConsoleStateView(status: status, onRetry: controller.load),
              ],
            ));
          }
          return MSXConsoleRefresh(
            onRefresh: controller.load,
            child: ListView(
            padding: const EdgeInsets.symmetric(
              vertical: MSXUIConstants.spacing16,
            ),
            children: [
              MSXConsoleSectionCard(
                child: Html(
                  data: controller.html.value,
                  style: {
                    'body': Style(
                      color: colors.textSecond,
                      fontSize: FontSize(14),
                      lineHeight: const LineHeight(1.5),
                      margin: Margins.zero,
                      padding: HtmlPaddings.zero,
                    ),
                    'a': Style(
                      color: colors.main,
                      textDecoration: TextDecoration.none,
                    ),
                  },
                  onLinkTap: (url, attributes, element) {
                    if (url != null) {
                      MSXStarterRepository().launchURL(url);
                    }
                  },
                ),
              ),
            ],
          ));
        }),
    );
  }
}
