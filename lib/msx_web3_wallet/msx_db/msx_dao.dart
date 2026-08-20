import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_token/msx_token_entity.dao.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_tx/msx_tx_entity.dao.dart';

import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_user/msx_user_entity.dao.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_wallet/msx_wallet_entity.dao.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_database.dart';

class MSXDao {
  MSXDao._();

  static MSXDao ins = MSXDao._();

  factory MSXDao() => ins;

  MSXUserDao? _userDao;
  MSXWalletDao? _walletDao;
  MSXTokenDao? _tokenDao;
  MSXTxDao? _txDao;

  MSXUserDao get user => _userDao ??= MSXUserDao(MSXDateBase.jcDateBase.db);

  MSXWalletDao get wallet => _walletDao ??= MSXWalletDao(MSXDateBase.jcDateBase.db);

  MSXTokenDao get token => _tokenDao ??= MSXTokenDao(MSXDateBase.jcDateBase.db);

  MSXTxDao get tx => _txDao ??= MSXTxDao(MSXDateBase.jcDateBase.db);
}
