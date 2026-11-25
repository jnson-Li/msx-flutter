import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_home/msx_deposit/msx_model/msx_deposit_model.dart';

class MSXDepositGuideRepository {
  ///基础base
  final String baseDepositGuideUrl = 'ex/act/home/activity';

  ///首页活动流程
  String get _activityFlow => '/$baseDepositGuideUrl/flow';


  ///参与活动
  String get homeActIssue => '/ex/act/welfare/activity/home-act/issue';

  ///获取首页活动流程
  Future<MSXDepositActiveFlow?> getDeposityGuideActiveFlow() async {
    final resultJson = await MSXRequest().get(
      path: _activityFlow,
    );
    return resultJson != null ? MSXDepositActiveFlow.fromJson(resultJson) : null;
  }

}
