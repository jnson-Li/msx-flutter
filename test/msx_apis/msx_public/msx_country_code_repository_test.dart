import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_public/msx_country_code_repository.dart';
import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

void main() {
  late Dio dio;
  late MSXCountryCodeRepository repository;
  late List<RequestOptions> requests;
  late Object? result;

  setUp(() {
    requests = [];
    result = {
      'defaultCountryId': 1,
      'countryList': [
        {
          'id': 1,
          'name': 'Singapore',
          'nameEn': 'Singapore',
          'shortNameAlph3': 'SGP'
        },
        {'id': 2, 'name': 'Japan', 'nameEn': 'Japan', 'shortNameAlph3': 'JPN'},
      ],
    };
    dio = Dio()
      ..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        requests.add(options);
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: {'rc': 0, 'result': result},
        ));
      }));
    repository = MSXCountryCodeRepository(
      request: MSXRequest.forTesting(dio, host: 'fixture.invalid'),
    );
  });

  tearDown(() => dio.close());

  for (final entry in {
    MSXUserBehavior.all: 'All',
    MSXUserBehavior.mobile: 'MOBILE',
    MSXUserBehavior.reg: 'REG',
    MSXUserBehavior.jcKyc: 'JC_KYC',
    MSXUserBehavior.kycAuth: 'KYC_AUTH',
    MSXUserBehavior.juCard: 'All',
  }.entries) {
    final behavior = entry.key;
    test('${behavior.name} 只请求公共国家码接口并返回完整列表', () async {
      final info = await repository.getCountryInfos(userBehaviorEnum: behavior);

      final request = requests.single;
      expect(request.method, 'GET');
      expect(request.uri.path, '/ex/user/user/country/countryInfos');
      expect(request.queryParameters, {'userBehaviorEnum': entry.value});
      expect(info?.defaultCountry?.name, 'Singapore');
      expect(
        info?.countryList?.map((country) => country.shortNameAlph3),
        ['SGP', 'JPN'],
      );
    });
  }

  test('公共接口没有结果时返回 null', () async {
    result = null;

    expect(
      await repository.getCountryInfos(userBehaviorEnum: MSXUserBehavior.all),
      isNull,
    );
    expect(requests, hasLength(1));
  });
}
