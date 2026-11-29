import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';

void main() {
  group('MSXHomeRepository.currenciesQuery', () {
    test('币币配置带 includeHidden 时保留 version', () {
      expect(
        MSXHomeRepository.currenciesQuery(version: 'v1', includeHidden: true),
        {'version': 'v1', 'assetType': 0, 'includeHidden': true},
      );
    });

    test('首次请求 version 为空也会携带 includeHidden', () {
      expect(
        MSXHomeRepository.currenciesQuery(includeHidden: true),
        {'version': null, 'assetType': 0, 'includeHidden': true},
      );
    });

    test('默认不携带 includeHidden，币币查询补 assetType=0', () {
      expect(
          MSXHomeRepository.currenciesQuery(), {'version': null, 'assetType': 0});
      expect(
        MSXHomeRepository.currenciesQuery(version: 'v1'),
        {'version': 'v1', 'assetType': 0},
      );
    });

    test('RWA 查询默认不携带 includeHidden，也不混入 version', () {
      expect(
        MSXHomeRepository.currenciesQuery(assetType: 1),
        {'assetType': 1},
      );
      expect(
        MSXHomeRepository.currenciesQuery(assetType: 1, version: 'v3'),
        {'version': 'v3', 'assetType': 1},
      );
    });

    test('includeHidden 可与 assetType 同时传入', () {
      expect(
        MSXHomeRepository.currenciesQuery(assetType: 1, includeHidden: true),
        {'assetType': 1, 'includeHidden': true},
      );
    });

    test('全部币种显式传 3，不被替换为默认 0', () {
      expect(
        MSXHomeRepository.currenciesQuery(assetType: 3, includeHidden: true),
        {'assetType': 3, 'includeHidden': true},
      );
    });
  });
}
