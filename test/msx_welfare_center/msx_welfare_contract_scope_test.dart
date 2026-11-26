import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_coupon_center/msx_coupon_center_repository.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_coupon_center/msx_enum/msx_coupon_center_enum.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_coupon_center_coupon_model.dart';

void main() {
  test('列表与数量只发送适用合约筛选，全部请求省略该参数', () async {
    final repository = MSXCouponCenterRepository();
    final request = MSXRequest();
    final previousHost = request.host;
    request.host = 'coupon.test';
    final queries = <RequestOptions>[];
    final interceptor = InterceptorsWrapper(onRequest: (options, handler) {
      queries.add(options);
      handler.resolve(Response(
        requestOptions: options,
        statusCode: 200,
        data: options.uri.path.endsWith('/count')
            ? {'code': 200, 'data': <Object>[]}
            : '{"code":200,"data":{"items":[{'
                '"couponDistributeRecordId":"1234567890123456789",'
                '"contractScope":"RWA"}]}}',
      ));
    });
    request.dioForTesting.interceptors.insert(0, interceptor);
    addTearDown(() {
      request.dioForTesting.interceptors.remove(interceptor);
      request.host = previousHost;
    });

    const id = '1234567890123456789';
    final page = await repository.welfareUserCoupon(
      status: MSXCouponCenterCouponStatus.active,
      contractScope: MSXCouponContractScope.rwa,
      id: id,
    );
    await repository.welfareUserCoupon(
      contractScope: MSXCouponContractScope.crypto,
    );
    await repository.welfareUserCoupon();
    await repository.welfareUserCouponCount(
      contractScope: MSXCouponContractScope.crypto,
    );
    await repository.welfareUserCouponCount(
      contractScope: MSXCouponContractScope.rwa,
    );
    await repository.welfareUserCouponCount();

    expect(page?.items?.single?.contractScope, MSXCouponContractScope.rwa);
    expect(page?.items?.single?.couponDistributeRecordId, id);
    expect(queries.map((query) => query.uri.path), [
      '/ex/act/welfare/user-coupon',
      '/ex/act/welfare/user-coupon',
      '/ex/act/welfare/user-coupon',
      '/ex/act/welfare/user-coupon/count',
      '/ex/act/welfare/user-coupon/count',
      '/ex/act/welfare/user-coupon/count',
    ]);
    expect(queries.map((query) => query.method), everyElement('GET'));
    expect(queries[0].uri.queryParameters, {
      'contractScope': 'RWA',
      'userCouponStatus': 'ACTIVE',
      'fromId': id,
      'direction': 'NEXT',
      'limit': '10',
    });
    expect(queries[1].uri.queryParameters,
        containsPair('contractScope', 'CRYPTO'));
    expect(queries[2].uri.queryParameters, isNot(contains('contractScope')));
    expect(queries[3].uri.queryParameters, {'contractScope': 'CRYPTO'});
    expect(queries[4].uri.queryParameters, {'contractScope': 'RWA'});
    expect(queries[5].uri.queryParameters, isEmpty);
    expect(
      queries.map((query) => query.uri.queryParameters),
      everyElement(isNot(contains('couponType'))),
    );
  });

  test('统一券种按响应范围区分，缺失范围兼容旧券，未知范围不当作币币券', () {
    MSXCouponCenterCouponModel parse(Object? scope) =>
        MSXCouponCenterCouponModel.fromJson({
          'couponType': 'FUTURE_BONUS',
          'contractScope': scope,
        });

    expect(parse('RWA').contractScope, MSXCouponContractScope.rwa);
    expect(parse('CRYPTO').contractScope, MSXCouponContractScope.crypto);
    expect(parse(null).contractScope, MSXCouponContractScope.crypto);
    expect(parse('OTHER').contractScope, isNull);
    expect(parse('RWA').toJson()['contractScope'], 'RWA');
  });
}
