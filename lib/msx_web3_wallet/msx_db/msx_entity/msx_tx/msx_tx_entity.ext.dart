import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_tx/tx_entity.dart' as tx;
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_tx/msx_tx_entity.dao.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_iterable_ext.dart';

extension MSXTxDaoExtension on MSXTxDao {
  Future<List<tx.TxEntity>> query({
    String? id,
    String? chain,
    String? tokenAddress,
    tx.TxState? txState,
    String? userId,
    int? account = 0,
  }) async {
    Map<String, Object> queryP = {};
    id?.let((it) => queryP[tx.columnId] = it);
    chain?.let((it) => queryP[tx.columnChain] = it);
    tokenAddress?.let((it) => queryP[tx.columnTokenAddress] = it);
    userId?.let((it) => queryP[tx.columnUserId] = it);
    account?.let((it) => queryP[tx.columnAccount] = it);
    txState?.let((it) => queryP[tx.columnTxState] = it.name);
    return queryEntities(queryP, orderBy: '"${tx.columnId}" DESC');
  }

  Future<int> removeByNonce(
      {required String userId, required String chain, required int nonce, int account = 0}) async {
    return db.delete(getSafeTableName,
        where:
            '"${tx.columnUserId}" = ? AND "${tx.columnChain}" = ? AND "${tx.columnNonce}" = ? AND "${tx.columnAccount}" = ?',
        whereArgs: [userId, chain, nonce, account]);
  }

  Future<int> removeByByUserId({required String userId, int account = 0}) async {
    return db.delete(getSafeTableName,
        where: '"${tx.columnUserId}" = ? AND "${tx.columnAccount}" = ?', whereArgs: [userId, account]);
  }
}
