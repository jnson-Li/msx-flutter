import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_market_ranking_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_market_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';

void main() {
  test('同一对象再点会取消，地址相同的另一个对象删不掉', () {
    final first = _token('0xabc');
    final sameAddress = _token('0xabc');
    final other = _token('0xdef');
    final selected = <MSXOnChainMarketModel>[first];

    expect(msxOnChainOptionalSelected(selected, sameAddress), isTrue);
    msxToggleOnChainOptional(selected, sameAddress);
    expect(selected, [first]);

    msxToggleOnChainOptional(selected, first);
    expect(selected, isEmpty);
    msxToggleOnChainOptional(selected, other);
    msxToggleOnChainOptional(selected, other);
    expect(selected, isEmpty);
  });

  test('合约地址都为空时视为已选，但删不掉另一个对象', () {
    final first = _token(null);
    final another = _token(null);
    final selected = <MSXOnChainMarketModel>[first];
    expect(msxOnChainOptionalSelected(selected, another), isTrue);
    msxToggleOnChainOptional(selected, another);
    expect(identical(selected.single, first), isTrue);
  });
}

MSXOnChainMarketModel _token(String? address) {
  return MSXOnChainMarketModel(
    MSXOnChainQuotaModel(contractAddress: address),
  );
}
