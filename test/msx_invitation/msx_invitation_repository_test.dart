import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_invitation/msx_invitation_repository.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_invitation/msx_model/msx_partner_apply_request.dart';

/// 记录一次请求的方法、路径与参数，便于断言接口契约
class _RecordedCall {
  _RecordedCall(this.method, this.path,
      {this.routeTemplate, this.data, this.queryParameters});

  final String method;
  final String path;
  final String? routeTemplate;
  final Map<String, dynamic>? data;
  final Map<String, dynamic>? queryParameters;
}

/// 隔离真实网络的 MSXRequest：记录 get/post/put 调用并返回预设结果
class _MockMSXRequest implements MSXRequest {
  final List<_RecordedCall> calls = [];
  dynamic mockResponse;
  Object? mockError;

  _RecordedCall get lastCall => calls.last;

  Future<dynamic> _respond(_RecordedCall call) async {
    calls.add(call);
    if (mockError != null) throw mockError!;
    return mockResponse;
  }

  @override
  Future get({
    required String path,
    String? routeTemplate,
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
    String? topDomain,
    ApiErrorHandler? apiErrorHandler,
    bool showNetError = false,
    bool isBehaviorTracker = false,
    dynamic Function(Response<dynamic>)? responseDecoder,
    ResponseType? responseType,
  }) =>
      _respond(_RecordedCall('GET', path,
          data: data, queryParameters: queryParameters));

  @override
  Future post({
    required String path,
    String? routeTemplate,
    Map<String, dynamic>? data,
    FormData? formData,
    CancelToken? cancelToken,
    String? topDomain,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    ApiErrorHandler? apiErrorHandler,
    bool showNetError = false,
    bool isBehaviorTracker = false,
  }) =>
      _respond(_RecordedCall('POST', path,
          data: data, queryParameters: queryParameters));

  @override
  Future put({
    required String path,
    String? routeTemplate,
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    String? topDomain,
    Map<String, dynamic>? headers,
    ApiErrorHandler? apiErrorHandler,
    bool showNetError = false,
    bool isBehaviorTracker = false,
  }) =>
      _respond(_RecordedCall('PUT', path,
          routeTemplate: routeTemplate,
          data: data,
          queryParameters: queryParameters));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _MockMSXRequest request;
  late MSXInvitationRepository repository;

  setUp(() {
    request = _MockMSXRequest();
    repository = MSXInvitationRepository(request);
  });

  group('用户返佣信息与最高返佣', () {
    test('getProfileInfo 请求 profile/info 并解析返佣基数等字段', () async {
      request.mockResponse = {
        'highCommissionRate': 0.3,
        'inviteCode': 'ABC123',
        'selfCommissionRate': 0.18,
        'inviteeCommissionRate': 0.12,
        'isPartner': true,
        'spotCommissionRate': 0.3,
        'futureCommissionRate': 0.45,
      };

      final info = await repository.getProfileInfo();

      expect(request.lastCall.method, 'GET');
      expect(request.lastCall.path, '/ex/invite/profile/info');
      expect(info?.inviteCode, 'ABC123');
      expect(info?.isPartner, isTrue);
      expect(info?.spotCommissionRate, 0.3);
      expect(info?.futureCommissionRate, 0.45);
    });

    test('getProfileInfo 接口返回 null 时返回 null', () async {
      request.mockResponse = null;

      expect(await repository.getProfileInfo(), isNull);
    });

    test('getCommissionLevelHigh 请求公开最高返佣接口', () async {
      request.mockResponse = {'highCommissionRate': 0.4};

      final result = await repository.getCommissionLevelHigh();

      expect(request.lastCall.path, '/ex/invite/public/commission-level/high');
      expect(result?.highCommissionRate, 0.4);
    });

    test('请求异常时向调用方抛出，不被静默吞掉', () async {
      request.mockError = Exception('network');

      expect(repository.getProfileInfo(), throwsException);
    });
  });

  group('数据总览与交易门槛', () {
    test('getDataSummary 携带 days 参数并解析统计数据', () async {
      request.mockResponse = {
        'rebateAmount': '12.5',
        'rebateBackAmount': '3',
        'tradeUserNum': 2,
        'inviteesNum': 5,
      };

      final summary = await repository.getDataSummary(30);

      expect(request.lastCall.path, '/ex/invite/commission-data/summary');
      expect(request.lastCall.queryParameters, {'days': 30});
      expect(summary?.rebateAmount, '12.5');
      expect(summary?.inviteesNum, 5);
    });

    test('getTradeSummary 解析代理商申请门槛与被邀请人交易量', () async {
      request.mockResponse = {
        'applyChannelTradeLimit': '10000',
        'inviteesTradeAmount': '200',
      };

      final summary = await repository.getTradeSummary();

      expect(request.lastCall.path,
          '/ex/invite/commission-data/trade-day-summary');
      expect(summary?.applyChannelTradeLimit, '10000');
      expect(summary?.inviteesTradeAmount, '200');
    });
  });

  group('邀请码方案管理', () {
    test('getInviteCodeList 固定分页 20 条并解析列表', () async {
      request.mockResponse = {
        'totalCount': 1,
        'items': [
          {
            'id': 1,
            'inviteCode': 'URTLL9',
            'isDefault': true,
            'selfCommissionRate': 0.3,
            'inviteeCommissionRate': 0.0,
          }
        ],
      };

      final list = await repository.getInviteCodeList();

      expect(request.lastCall.path, '/ex/invite/invite-code/list');
      expect(request.lastCall.queryParameters, {'pageSize': 20});
      expect(list?.items?.single?.inviteCode, 'URTLL9');
      expect(list?.items?.single?.isDefault, isTrue);
    });

    test('addInviteCode 成对提交现货、合约本人份额的十进制字符串', () async {
      await repository.addInviteCode(
        spotSelfCommissionRate: Decimal.parse('0.2115'),
        futureSelfCommissionRate: Decimal.parse('0.216'),
      );

      expect(request.lastCall.method, 'POST');
      expect(request.lastCall.path, '/ex/invite/invite-code');
      expect(request.lastCall.data, {
        'spotSelfCommissionRate': '0.2115',
        'futureSelfCommissionRate': '0.216',
      });
    });

    test('addInviteCode 的 0 与 1 份额按原值提交，不回退旧字段', () async {
      await repository.addInviteCode(
        spotSelfCommissionRate: Decimal.zero,
        futureSelfCommissionRate: Decimal.one,
      );

      expect(request.lastCall.data, {
        'spotSelfCommissionRate': '0',
        'futureSelfCommissionRate': '1',
      });
      expect(request.lastCall.data!.containsKey('selfCommissionRate'), isFalse);
    });

    test('addPartnerInviteCode 按四字段提交两产品总率与本人实际返佣率', () async {
      await repository.addPartnerInviteCode(
        spotCommissionRate: Decimal.parse('0.30'),
        spotSelfCommissionRate: Decimal.zero,
        futureCommissionRate: Decimal.parse('0.40'),
        futureSelfCommissionRate: Decimal.parse('0.10'),
      );

      expect(request.lastCall.method, 'POST');
      expect(request.lastCall.path, '/ex/invite/invite-code');
      expect(request.lastCall.data, {
        'partnerSpotCommissionRate': '0.3',
        'partnerSpotSelfCommissionRate': '0',
        'partnerFutureCommissionRate': '0.4',
        'partnerFutureSelfCommissionRate': '0.1',
      });
      // 合伙人不得混入普通双份额或旧单字段
      expect(
          request.lastCall.data!.keys,
          isNot(contains(anyOf('selfCommissionRate', 'spotSelfCommissionRate',
              'futureSelfCommissionRate'))));
    });

    test('getCommissionLimit 请求可分配上限并解析现货/合约总率', () async {
      request.mockResponse = {
        'spotMaxCommissionRate': '0.3',
        'futureMaxCommissionRate': '0.45',
      };

      final limit = await repository.getCommissionLimit();

      expect(request.lastCall.method, 'GET');
      expect(
          request.lastCall.path, '/ex/invite/partner/common/commission-limit');
      expect(limit?.spotMaxRate, Decimal.parse('0.3'));
      expect(limit?.futureMaxRate, Decimal.parse('0.45'));
    });

    test('getCommissionLimit 返回非对象时为 null', () async {
      request.mockResponse = null;

      expect(await repository.getCommissionLimit(), isNull);
    });

    test('updateRemark 以 PUT 提交到对应邀请码 id', () async {
      await repository.updateRemark(7, 'TUPI');

      expect(request.lastCall.method, 'PUT');
      expect(request.lastCall.path, '/ex/invite/invite-code/remark/7');
      expect(request.lastCall.routeTemplate, '/ex/invite/invite-code/remark/:id');
      expect(request.lastCall.data, {'remark': 'TUPI'});
    });

    test('setDefault 以 PUT 设置对应邀请码为默认', () async {
      await repository.setDefault(7);

      expect(request.lastCall.method, 'PUT');
      expect(request.lastCall.path, '/ex/invite/invite-code/default/7');
      expect(request.lastCall.routeTemplate, '/ex/invite/invite-code/default/:id');
    });
  });

  group('好友列表', () {
    test('friendList 按邀请码向后翻页，每页 20 条', () async {
      request.mockResponse = {
        'hasNext': true,
        'items': [
          {'id': 11, 'userId': 1001, 'regTime': 1700000000000}
        ],
      };

      final result = await repository.friendList('URTLL9', 10);

      expect(request.lastCall.path, '/ex/invite/profile/invitees');
      expect(request.lastCall.queryParameters, {
        'inviteCode': 'URTLL9',
        'fromId': 10,
        'direction': 'NEXT',
        'limit': 20,
      });
      expect(result?.hasNext, isTrue);
      expect(result?.items?.single?.userId, 1001);
    });

    test('getInvitationFriends 透传分页条数和游标并解析好友返佣比例', () async {
      request.mockResponse = {
        'hasNext': false,
        'items': [
          {'userId': 1001, 'selfCommissionRate': 0.42}
        ],
      };

      final result = await repository.getInvitationFriends(15, null);

      expect(request.lastCall.path, '/ex/invite/commission-data/invitees');
      expect(request.lastCall.queryParameters, {
        'fromId': null,
        'direction': 'NEXT',
        'limit': 15,
      });
      expect(result?.items?.single?.selfCommissionRate, 0.42);
    });
  });

  group('合伙人', () {
    test('getPartnerLevel 返回列表时解析等级', () async {
      request.mockResponse = [
        {'level': 'LV1', 'spotCommissionRate': 0.3, 'monthTradeLimit': 1000}
      ];

      final levels = await repository.getPartnerLevel();

      expect(request.lastCall.path,
          '/ex/invite/public/commission-level/partner-level');
      expect(levels?.single.level, 'LV1');
      expect(levels?.single.monthTradeLimit, 1000);
    });

    test('getPartnerLevel 返回非列表时返回 null', () async {
      request.mockResponse = {'level': 'LV1'};

      expect(await repository.getPartnerLevel(), isNull);
    });

    test('getChannelApply 解析申请记录，非列表时返回 null', () async {
      request.mockResponse = [
        {'auditStatus': 2, 'id': 3, 'rejectionReason': 'reason'}
      ];

      final records = await repository.getChannelApply();

      expect(request.lastCall.method, 'GET');
      expect(request.lastCall.path, '/ex/invite/partner/channel/apply');
      expect(records?.single.auditStatus, 2);
      expect(records?.single.rejectionReason, 'reason');

      request.mockResponse = null;
      expect(await repository.getChannelApply(), isNull);
    });

    test('submitPartnerApply 以 POST 提交与查询同路径的申请请求体', () async {
      const applyRequest = MSXPartnerApplyRequest(
        userId: '9527',
        email: 'a@b.com',
        name: 'Tester',
        partnerApplyType: '2',
      );

      await repository.submitPartnerApply(applyRequest);

      expect(request.lastCall.method, 'POST');
      expect(request.lastCall.path, '/ex/invite/partner/channel/apply');
      expect(request.lastCall.data, applyRequest.toMap());
    });
  });
}
