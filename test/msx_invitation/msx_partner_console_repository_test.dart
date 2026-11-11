import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_invitation/msx_partner_console_repository.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';

import 'msx_partner_console/remote/msx_console_fake_request.dart';

/// 构造指定类型的业务错误，用于验证 apiErrorHandler 的取舍。
MSXJCBizError _bizError(MSXJCErrorType type) => MSXJCBizError(
      requestOptions: RequestOptions(path: '/ex/invite/x'),
      mc: '',
      code: '1',
      type: type,
      message: 'error',
      ma: const [],
    );

void main() {
  late FakeConsoleRequest request;
  late MSXPartnerConsoleRepository repository;

  setUp(() {
    request = FakeConsoleRequest();
    repository = MSXPartnerConsoleRepository(request);
  });

  group('查询参数 _compact', () {
    test('null 和空字符串不发送，0 与 false 原样保留', () async {
      await repository.commissionDetail({
        'a': null,
        'b': '',
        'c': 0,
        'd': false,
        'e': 'x',
      });

      final call = request.lastCall('/ex/invite/partner/commission');
      expect(call.method, 'GET');
      expect(call.query, {'c': 0, 'd': false, 'e': 'x'});
    });

    test('dataBoardOverview 未传时间时不带 startTime / endTime', () async {
      await repository.dataBoardOverview();
      await repository.dataBoardOverview(startTime: 1, endTime: 2);

      final calls = request.callsTo('/ex/invite/partner/data-board/overview');
      expect(calls[0].query, isEmpty);
      expect(calls[1].query, {'startTime': 1, 'endTime': 2});
    });

    test('shortLinks 首页不带 fromId，翻页带 fromId 并固定 NEXT 方向', () async {
      await repository.shortLinks(limit: 20);
      await repository.shortLinks(limit: 20, fromId: '99');

      final calls = request.callsTo('/ex/invite/short/website');
      expect(calls[0].query, {'limit': 20, 'direction': 'NEXT'});
      expect(
        calls[1].query,
        {'limit': 20, 'direction': 'NEXT', 'fromId': '99'},
      );
    });

    test('userTree 未指定业务类型时不带 bizType', () async {
      await repository.userTree();
      await repository.userTree(bizType: 'FUTURES');

      final calls = request.callsTo('/ex/invite/partner/user/trade/user-tree');
      expect(calls[0].query, isEmpty);
      expect(calls[1].query, {'bizType': 'FUTURES'});
    });
  });

  group('写接口', () {
    test('updateUserRemark 通过查询参数提交，清空备注时空字符串也要发送', () async {
      await repository.updateUserRemark('7', '');

      final call = request.lastCall('/ex/invite/partner/user/remark');
      expect(call.method, 'PUT');
      expect(call.query, {'uid': '7', 'remark': ''});
      expect(call.data, isNull);
    });

    test('upgradeToPartner 使用 Web 端约定的返佣字段名', () async {
      await repository.upgradeToPartner(
        uid: '7',
        name: 'n',
        futureRate: 0.5,
        spotRate: 0.4,
        remark: 'r',
      );

      final call = request.lastCall('/ex/invite/partner/user/upgrade');
      expect(call.method, 'PUT');
      expect(call.data, {
        'uid': '7',
        'name': 'n',
        'futureComissionRate': 0.5,
        'spotCommisionRate': 0.4,
        'remark': 'r',
      });
    });

    test('updateDownPartner 使用修改下级合伙人的字段名', () async {
      await repository.updateDownPartner(
        uid: '7',
        name: 'n',
        futureRate: 0.5,
        spotRate: 0.4,
      );

      final call = request.lastCall('/ex/invite/partner/partner/down-partner');
      expect(call.method, 'PUT');
      expect(call.data, {
        'uid': '7',
        'partnerName': 'n',
        'futureCommissionRate': 0.5,
        'spotCommissionRate': 0.4,
      });
    });

    test('updateShortLink 回传全部字段并带上 id', () async {
      await repository.updateShortLink(
        '5',
        inviteCode: 'c',
        shortUrlName: 'name',
        shortUrl: 'u',
        targetUrl: 't',
        remark: '',
      );

      final call = request.lastCall('/ex/invite/short/website/5');
      expect(call.method, 'PUT');
      expect(call.data, {
        'id': '5',
        'inviteCode': 'c',
        'shortUrlName': 'name',
        'shortUrl': 'u',
        'targetUrl': 't',
        'remark': '',
      });
    });

    test('邀请码备注、默认邀请码和删除使用各自的方法与路径', () async {
      await repository.updateInviteCodeRemark('3', 'r');
      await repository.setDefaultInviteCode('3');
      await repository.deleteInviteCode('3');
      await repository.deleteShortLink('4');

      final remark = request.lastCall('/ex/invite/invite-code/remark/3');
      expect(remark.method, 'PUT');
      expect(remark.data, {'remark': 'r'});
      expect(
          request.lastCall('/ex/invite/invite-code/default/3').method, 'PUT');
      expect(request.lastCall('/ex/invite/invite-code/3').method, 'DELETE');
      expect(request.lastCall('/ex/invite/short/website/4').method, 'DELETE');
    });

    test('createCustomInviteCode 和 createShortLink 以 POST 请求体提交', () async {
      await repository.createCustomInviteCode(
        inviteCode: 'ABC',
        remark: 'r',
        futureCommissionRate: '0.45',
        futureSelfCommissionRate: '0.18',
        spotCommissionRate: '0.3',
        spotSelfCommissionRate: '0',
      );
      await repository.createShortLink(
        inviteCode: 'ABC',
        shortUrlName: 'name',
        shortUrl: 'u',
        targetUrl: 't',
        remark: 'r',
      );

      final custom = request.lastCall('/ex/invite/invite-code/custom');
      expect(custom.method, 'POST');
      expect(custom.data, {
        'inviteCode': 'ABC',
        'remark': 'r',
        'partnerFutureCommissionRate': '0.45',
        'partnerFutureSelfCommissionRate': '0.18',
        'partnerSpotCommissionRate': '0.3',
        'partnerSpotSelfCommissionRate': '0',
      });
      final link = request.lastCall('/ex/invite/short/website');
      expect(link.method, 'POST');
      expect(link.data, {
        'inviteCode': 'ABC',
        'shortUrlName': 'name',
        'shortUrl': 'u',
        'targetUrl': 't',
        'remark': 'r',
      });
    });
  });

  group('createExportTask 三类导出路径', () {
    test('DIRECTOR 走直客路径，并在查询参数带 bizType', () async {
      await repository.createExportTask(
          bizType: 'DIRECTOR', startTime: 1, endTime: 2);

      final call = request
          .lastCall('/ex/invite/partner/performance/director/excel/export');
      expect(call.method, 'POST');
      expect(call.query, {'bizType': 'DIRECTOR'});
      expect(call.data, {'bizType': 'DIRECTOR', 'startTime': 1, 'endTime': 2});
    });

    test('PARTNER 走合伙人路径，不带查询参数', () async {
      await repository.createExportTask(
          bizType: 'PARTNER', startTime: 1, endTime: 2);

      final call = request
          .lastCall('/ex/invite/partner/performance/partner/excel/export');
      expect(call.method, 'POST');
      expect(call.query, isNull);
      expect(call.data, {'bizType': 'PARTNER', 'startTime': 1, 'endTime': 2});
    });

    test('DPARTNER 走合伙人直客路径，不带查询参数', () async {
      await repository.createExportTask(
          bizType: 'DPARTNER', startTime: 1, endTime: 2);

      final call = request.lastCall(
          '/ex/invite/partner/performance/directorofpartner/excel/export');
      expect(call.method, 'POST');
      expect(call.query, isNull);
      expect(call.data, {'bizType': 'DPARTNER', 'startTime': 1, 'endTime': 2});
    });
  });

  group('文件导出', () {
    test('合约与现货成交导出使用各自路径，参数按 _compact 处理并返回字节', () async {
      request.responses['/ex/invite/partner/user/trade/future-export'] = [1, 2];
      request.responses['/ex/invite/partner/user/trade/spot-export'] = [3];

      final futures = await repository
          .exportTrades({'uid': '9', 'symbol': ''}, futures: true);
      final spot = await repository
          .exportTrades({'uid': '9', 'symbol': ''}, futures: false);

      expect(futures, [1, 2]);
      expect(spot, [3]);
      final futuresCall =
          request.lastCall('/ex/invite/partner/user/trade/future-export');
      expect(futuresCall.method, 'GET_BYTES');
      expect(futuresCall.query, {'uid': '9'});
      expect(
        request.lastCall('/ex/invite/partner/user/trade/spot-export').query,
        {'uid': '9'},
      );
    });

    test('资产与佣金明细导出通过 getBytes 下载', () async {
      request.responses['/ex/invite/partner/asset/export'] = [1];
      request.responses['/ex/invite/partner/commission/export'] = [2];

      await repository.exportAssets({'page': 1, 'uid': null});
      await repository.exportCommissionDetail({'bizType': 2, 'uid': ''});

      final asset = request.lastCall('/ex/invite/partner/asset/export');
      expect(asset.method, 'GET_BYTES');
      expect(asset.query, {'page': 1});
      final commission =
          request.lastCall('/ex/invite/partner/commission/export');
      expect(commission.method, 'GET_BYTES');
      expect(commission.query, {'bizType': 2});
    });
  });

  group('错误处理 _handleError', () {
    test('GET、POST、PUT、DELETE 和文件下载都使用同一个错误处理函数', () async {
      request.responses['/ex/invite/partner/asset/export'] = [1];

      await repository.riskRule();
      await repository.createShortLink(
        inviteCode: 'c',
        shortUrlName: 'n',
        shortUrl: 'u',
        targetUrl: 't',
        remark: '',
      );
      await repository.setDefaultInviteCode('1');
      await repository.deleteInviteCode('1');
      await repository.exportAssets({});

      expect(request.calls.map((call) => call.method),
          ['GET', 'POST', 'PUT', 'DELETE', 'GET_BYTES']);
      for (final call in request.calls) {
        expect(call.errorHandler, isNotNull, reason: call.path);
      }
    });

    test('登录失效返回 false 交给全局处理，其他业务错误返回 true 由页面展示', () async {
      await repository.riskRule();
      final handler =
          request.lastCall('/ex/invite/partner/user/risk-rule').errorHandler!;

      expect(handler(_bizError(MSXJCErrorType.unauthorized)), isFalse);
      expect(handler(_bizError(MSXJCErrorType.other)), isTrue);
      expect(handler(_bizError(MSXJCErrorType.jc3)), isTrue);
    });
  });
}
