import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_wallet/msx_wallet_entity.dao.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_wallet/wallet_entity.dart' as wallet;

extension MSXWalletEntityExtension on wallet.WalletEntity {
  String displayName(BuildContext context) {
    if (name.startsWith("[[account]]")) {
      return name.replaceFirst("[[account]]", context.l10n().wallet_fiat_account);
    }
    return name;
  }
}

extension MSXWalletDaoExtension on MSXWalletDao {
  Future<wallet.WalletEntity?> getWalletsByAddress(String address) async {
    List<Map<String, Object?>> queryData =
        await db.query(getTableName(), where: '"${wallet.columnAddress}" = ?', whereArgs: [address]);
    if (queryData.isEmpty) {
      return null;
    }
    return createEntry(queryData.first);
  }

  Future<wallet.WalletEntity?> getSolWalletsByAddress(String address) async {
    List<Map<String, Object?>> queryData =
    await db.query(getTableName(), where: '"${wallet.columnSolAddress}" = ?', whereArgs: [address]);
    if (queryData.isEmpty) {
      return null;
    }
    return createEntry(queryData.first);
  }

  Future<wallet.WalletEntity?> getTronWalletsByAddress(String address) async {
    List<Map<String, Object?>> queryData =
    await db.query(getTableName(), where: '"${wallet.columnTronAddress}" = ?', whereArgs: [address]);
    if (queryData.isEmpty) {
      return null;
    }
    return createEntry(queryData.first);
  }

  Future<List<wallet.WalletEntity>> getWalletsByUserId(String userId, String type) async {
    return queryEntities({wallet.columnUserId: userId, wallet.columnChainType: type});
  }

  Future<List<wallet.WalletEntity>> getWalletsByUserIdAccount(String userId, String type, int account) async {
    return queryEntities({wallet.columnUserId: userId, wallet.columnChainType: type, wallet.columnAccount: account});
  }

  Future<List<wallet.WalletEntity>> getAllWalletsByUserId(String userId) async {
    return queryEntities({wallet.columnUserId: userId});
  }

  Future<wallet.WalletEntity?> getLastMainWallet(String userId) async {
    List<wallet.WalletEntity> queryData = await queryEntities(
        {wallet.columnUserId: userId},
        limit: 1, orderBy: '"${wallet.columnAccount}" DESC');
    if (queryData.isEmpty) {
      return null;
    }
    return queryData.first;
  }

  Future<void> insertWallets(List<wallet.WalletEntity> wallets) async {
    await db.transaction((txn) async {
      for (int i = 0; i < wallets.length; i++) {
        wallet.WalletEntity item = wallets[i];
        await txn.insert(getTableName(), item.toMap());
      }
    });
  }

  Future<void> removeWalletDataByUserId(String userId, int account) async {
    await db.delete(getTableName(),
        where: '"${wallet.columnUserId}" = ? AND "${wallet.columnAccount}" = ?', whereArgs: [userId, account]);
  }
}
