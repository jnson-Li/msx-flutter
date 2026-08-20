import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_token/msx_token_entity.dao.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_token/token_entity.dart' as token;

extension MSXTokenDaoExtension on MSXTokenDao {
  Future<List<token.TokenEntity>> getTokenListByUserId(String userId, String chain, {int account = 0}) async {
    var list =
        await queryEntities({token.columnUserId: userId, token.columnChain: chain, token.columnAccount: account});
    if (list.isEmpty) {
      return [];
    }
    return list;
  }

  Future<token.TokenEntity?> getTokenByUserIdAddress(String userId, String address, String chain,
      {int account = 0}) async {
    var list = await queryEntities({
      token.columnUserId: userId,
      token.columnAddress: address,
      token.columnChain: chain,
      token.columnAccount: account
    });
    if (list.isEmpty) {
      return null;
    }
    return list.first;
  }

  Future<int> removeByByUserId({required String userId, int account = 0}) async {
    return db.delete(getSafeTableName,
        where: '"${token.columnUserId}" = ? AND "${token.columnAccount}" = ?', whereArgs: [userId, account]);
  }
}
