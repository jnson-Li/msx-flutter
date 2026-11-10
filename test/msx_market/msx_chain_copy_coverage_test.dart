import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_chain_list_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_plate_model.dart';

void main() {
  test('链和榜单协议字段分别解析，根榜单只由 parentId 判断', () {
    final chain = MSXChainListModel.fromJson({
      'chain_id': '7',
      'chain_name': 'juchain',
      'disp_chain_name': 'JuChain',
      'short_name': 'JU',
      'image_url': 'chain.png',
      'min_order_amount': '0.000000000000000001',
    });
    expect([
      chain.chainId,
      chain.chainName,
      chain.dispChainName,
      chain.dispShortName,
      chain.imageUrl,
      chain.minOrderAmount
    ], [
      7,
      'juchain',
      'JuChain',
      'JU',
      'chain.png',
      '0.000000000000000001'
    ]);
    expect(chain.isJuChain, isTrue);
    expect(chain.isAll, isFalse);
    expect(chain.isOptional, isFalse);
    final plate = MSXChainPlateModel.fromJson({
      'id': '8',
      'symbol': 'hot',
      'china_name': '热门',
      'english_name': 'Hot',
      'icon': 'hot.png',
      'icon_position': 'left',
      'root_name': 'OnChain',
      'all_select_times': '5m,1h',
      'allow_chains': '7,9',
      'parent_id': 0,
      'level': 1,
      'sort': 2,
    });
    expect([
      plate.plateId,
      plate.symbol,
      plate.cName,
      plate.eName,
      plate.icon,
      plate.iconPosition,
      plate.rootName,
      plate.allSelectTimes,
      plate.allowChains,
      plate.parentId,
      plate.level,
      plate.sort
    ], [
      8,
      'hot',
      '热门',
      'Hot',
      'hot.png',
      'left',
      'OnChain',
      '5m,1h',
      '7,9',
      0,
      1,
      2
    ]);
    expect(plate.isTopLevel, isTrue);
    expect(MSXChainPlateModel(parentId: 8).isTopLevel, isFalse);
    expect(MSXChainPlateModel().isTopLevel, isFalse);
  });
  test('切换链和榜单时深拷贝隔离所有层级的列表与选择状态', () {
    final child = MSXChainPlateModel(plateId: 9, cName: '子榜单');
    final plate = MSXChainPlateModel(
        plateId: 8,
        symbol: 'hot',
        cName: '热门',
        eName: 'Hot',
        icon: 'hot.png',
        iconPosition: 'left',
        rootName: 'OnChain',
        allSelectTimes: '5m,1h',
        allowChains: '7',
        parentId: 0,
        level: 1,
        sort: 2,
        subPlateList: [child])
      ..selectedSubPlateId = 9;
    final source = MSXChainListModel(
        chainId: 7,
        chainName: 'juchain',
        dispChainName: 'JuChain',
        dispShortName: 'JU',
        imageUrl: 'chain.png',
        minOrderAmount: '0.001')
      ..selectedPlateId = 8
      ..plateList = [plate];
    final copy = source.deepCopy();
    expect(copy, isNot(same(source)));
    expect([
      copy.chainId,
      copy.chainName,
      copy.dispChainName,
      copy.dispShortName,
      copy.imageUrl,
      copy.minOrderAmount,
      copy.selectedPlateId
    ], [
      7,
      'juchain',
      'JuChain',
      'JU',
      'chain.png',
      '0.001',
      8
    ]);
    final copiedPlate = copy.plateList!.single;
    expect(copiedPlate, isNot(same(plate)));
    expect([
      copiedPlate.plateId,
      copiedPlate.symbol,
      copiedPlate.cName,
      copiedPlate.eName,
      copiedPlate.icon,
      copiedPlate.iconPosition,
      copiedPlate.rootName,
      copiedPlate.allSelectTimes,
      copiedPlate.allowChains,
      copiedPlate.parentId,
      copiedPlate.level,
      copiedPlate.sort,
      copiedPlate.selectedSubPlateId
    ], [
      8,
      'hot',
      '热门',
      'Hot',
      'hot.png',
      'left',
      'OnChain',
      '5m,1h',
      '7',
      0,
      1,
      2,
      9
    ]);
    copiedPlate.subPlateList!.single.cName = 'Changed';
    copiedPlate.selectedSubPlateId = 10;
    copy.plateList!.clear();
    expect(source.plateList, hasLength(1));
    expect(child.cName, '子榜单');
    expect(plate.selectedSubPlateId, 9);
  });
  test('无榜单的链和叶子榜单可复制，特殊链标签互斥', () {
    expect(MSXChainListModel.fromJson({}).deepCopy().plateList, isNull);
    expect(MSXChainPlateModel.fromJson({}).deepCopy().subPlateList, isNull);
    expect(MSXChainListModel(chainName: 'all').isAll, isTrue);
    expect(MSXChainListModel(chainName: 'optional').isOptional, isTrue);
    expect(MSXChainListModel(chainName: 'solana').isJuChain, isFalse);
  });
}
