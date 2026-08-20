import 'dart:convert';
import 'package:dartx/dartx.dart';
import 'package:flutter/cupertino.dart';
import 'package:msx/msx_common/msx_basic_data_ext.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_chain.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_dao.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_dao/msx_user_dao_extension.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_dao/msx_wallet_dao_extension.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_token/token_entity.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_token/msx_token_entity.ext.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_user/user_entity.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_wallet/wallet_entity.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_model.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_biometric.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_const.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_utils.dart';
import 'package:mmkv/mmkv.dart';
import 'package:wallet_core/plugin/wallet_core.g.dart';
import 'package:wallet_core/crypto/web3_crypto.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_tx/tx_entity.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_tx/msx_tx_entity.ext.dart';

import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_api/msx_web3_wallet_repository.dart';
import 'package:msx/msx_web3_wallet/msx_model/dapp_type_model.dart';
import 'package:msx/msx_web3_wallet/msx_models/msx_address_book_data.dart';
import 'package:msx/msx_web3_wallet/msx_models/msx_dapp_has_collect_model.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_limited_list.dart';

class MSXWeb3AccountService with MSXWeb3AccountBiometric {
  static MSXWeb3AccountService ins = MSXWeb3AccountService._();

  factory MSXWeb3AccountService() => ins;

  final _secureStorage = MMKV(mmkvMapId, cryptKey: mmkvKey);

  String? _userId;

  ///设置选中的钱包
  WalletEntity? _selectWallet;

  WalletEntity? get selectWallet {
    return _selectWallet;
  }

  void setWallet(WalletEntity? wallet) {
    _selectWallet = wallet;
  }

  int? _account;

  List<WalletEntity> _wallets = [];

  MMKV storage = MMKV.defaultMMKV();

  MSXWeb3AccountService._() {}

  //上报
  Future addressBinding() async {
    var walletList = await MSXDao.ins.wallet.getAllEntity();
    List<ChainInfo> chainList = MSXChainService.ins.allChainInfo;
    List<AddressReqModel> list = [];
    if (chainList.firstOrNullWhere((e) => e.isEvm) != null) {
      List<AddressReqModel> addressList = walletList.map((m) {
        List<ChainInfo> chainListEvm = List.from(chainList);
        chainListEvm.removeWhere((e) => e.isSol || e.isTron);
        var chainId = chainListEvm.map((c) => c.chainId).toList().join(",");
        var address = m.address.toLowerCase();
        return AddressReqModel(address: address, chainId: chainId);
      }).toList();
      list.addAll(addressList);
    }
    if (chainList.firstOrNullWhere((e) => e.isSol) != null) {
      List<AddressReqModel> addressListSol = walletList.map((m) {
        var chainId = gSolanaChainInfo.chainId;
        var address = m.solAddress;
        return AddressReqModel(address: address, chainId: chainId.toString());
      }).toList();
      list.addAll(addressListSol);
    }
    if (chainList.firstOrNullWhere((e) => e.isTron) != null) {
      List<AddressReqModel> addressListTron = walletList.map((m) {
        var chainId = gTronChainInfo.chainId;
        var address = m.tronAddress;
        return AddressReqModel(address: address, chainId: chainId.toString());
      }).toList();
      list.addAll(addressListTron);
    }

    list.removeWhere((i) => i.address.isEmpty);
    await MSXWeb3WalletRepository().addressBinding(addressList: list);
    // 启动app触发首页代币添加   不 await 后台运行 
    // MSXWeb3WalletRepository().postAssetTokenManageTrigger(addressList: list);
  }

  Future addressDelete(WalletEntity wallet) async {
    List<ChainInfo> chainList = MSXChainService.ins.allChainInfo;
    List<Future> list = [];
    if (chainList.firstOrNullWhere((e) => e.isEvm) != null) {
      List<ChainInfo> chainListEvm = List.from(chainList);
      chainListEvm.removeWhere((e) => e.isSol || e.isTron);
      var chainId = chainListEvm.map((c) => c.chainId).toList().join(",");
      var address = wallet.address.toLowerCase();
      if (address.isNotEmpty) {
        list.add(MSXWeb3WalletRepository().addressDelete(address: AddressReqModel(address: address, chainId: chainId)));
      }
    }
    if (chainList.firstOrNullWhere((e) => e.isSol) != null) {
      var chainId = gSolanaChainInfo.chainId.toString();
      var address = wallet.solAddress;
      if (address.isNotEmpty) {
        list.add(MSXWeb3WalletRepository().addressDelete(
            address: AddressReqModel(address: address, chainId: chainId)));
      }
    }
    if (chainList.firstOrNullWhere((e) => e.isTron) != null) {
      var chainId = gTronChainInfo.chainId.toString();
      var address = wallet.tronAddress;
      if (address.isNotEmpty) {
        list.add(MSXWeb3WalletRepository().addressDelete(
            address: AddressReqModel(address: address, chainId: chainId)));
      }
    }
    await Future.wait(list);
  }

  /*获取钱包用户ID*/
  Future<String> getUserId() async {
    if (_userId?.isNotEmpty == true) {
      return _userId!;
    }
    WalletEntity wallet = await getWallet();
    _userId = wallet.userId;
    return _userId!;
  }

  Future<int> getAccount() async {
    if (_account != null) {
      return _account!;
    }
    WalletEntity wallet = await getWallet();
    _account = wallet.account;
    return _account!;
  }

  /*获取钱包用户地址*/
  Future<String> getAddress() async {
    var chainInfo = MSXWeb3AccountService().getCurrentChain();
    WalletEntity wallet = await getWallet();
    switch (chainInfo.chainType) {
      case MSXChainType.evm:
        return wallet.address;
      case   MSXChainType.sol:
        return wallet.solAddress;
      case MSXChainType.tron:
        return wallet.tronAddress;
    }
  }

  Future<List<WalletEntity>> getWalletList({String type = "all"}) async {
    if (_wallets.isNotEmpty == true) {
      return _wallets;
    }

    _wallets = await MSXDao.ins.wallet.getAllEntity();
    return _wallets;
  }

  /*是否创建钱包*/
  Future<bool> hasUser() async {
    List<UserEntity> userList = await MSXDao.ins.user.getAllEntity();
    return userList.isNotEmpty;
  }

  //有助记词的用户（不包含保险库的）
  Future<List<UserEntity>> getUserList() async {
    List<UserEntity> userList = await MSXDao.ins.user.getAllEntity();
    userList.removeWhere((e) => e.mnemonic.isEmpty);
    //过滤掉保险库的助记词
    List<UserEntity> tmpList = List.from(userList);
    await Future.forEach<UserEntity>(userList, (user) async {
      var wallet =  await MSXDao.ins.wallet.getLastMainWallet(user.userId);
      if (wallet?.isVault.toBool() == true) {
        tmpList.removeWhere((u) => u.userId == user.userId);
      }
    });
    return tmpList;
  }

  /* 添加新账户 用于老用户升级*/
  Future<bool> addSolTronAccount(
      {required String pwd, required String userId, required int account}) async {
    //1.获取当前助记词
    List<WalletEntity> dataList = await MSXDao.ins.wallet.getWalletsByUserIdAccount(userId ,"evm", account);
    if (dataList.isNotEmpty) {
      var walletData = dataList.first;
      var mnemonic = await getMnemonic(pwd: pwd, userId: userId);
      var curAccount = account;
      Wallet? solWallet = await WalletCoreApi().createWalletByAccount("solana", mnemonic, curAccount);
      Wallet? tronWallet = await WalletCoreApi().createWalletByAccount("tron", mnemonic, curAccount);

      var solAddress = solWallet.address;
      var tronAddress = tronWallet.address;

      var solPubKey = solWallet.publicKey;
      var tronPubKey = tronWallet.publicKey;

      String solPriKeyOrigin = solWallet.privateKey;
      String tronPriKeyOrigin = tronWallet.privateKey;

      String? aesKey;
      String? key = _getAesKey();
      if (key == null) {
        return false;
      } else {
        aesKey = Web3Crypto.decrypt(key, pwd, pwd, keyEncryptSalt);
      }
      if (aesKey != null) {
        String? solEncryptPriKey = "";
        if (solPriKeyOrigin.isNotEmpty) {
          solEncryptPriKey = Web3Crypto.encryptWithKey(solPriKeyOrigin, aesKey, pwd);
        }
        String? tronEncryptPriKey = "";
        if (tronPriKeyOrigin.isNotEmpty) {
          tronEncryptPriKey = Web3Crypto.encryptWithKey(tronPriKeyOrigin, aesKey, pwd);
        }
        walletData.solAddress = solAddress;
        walletData.solPubKey = solPubKey;
        walletData.solPriKey = solEncryptPriKey!;
        walletData.tronAddress = tronAddress;
        walletData.tronPubKey = tronPubKey;
        walletData.tronPriKey = tronEncryptPriKey!;
        await MSXDao.ins.wallet.update(walletData);
        _wallets = await MSXDao.ins.wallet.getAllEntity();
        return true;
      }
    }
    return false;
  }

  /* 添加新账户 采用主私钥派生子私钥方式*/
  Future<bool> addAccount(
      {required String pwd, required UserEntity user, String? walletName, int? account}) async {
    //1.获取当前助记词
    WalletEntity? data = await MSXDao.ins.wallet.getLastMainWallet(user.userId);
    if (data != null) {
      var mnemonic = await getMnemonic(pwd: pwd, userId: data.userId);
      var curAccount = account ?? data.account + 1;
      Wallet? wallet = await WalletCoreApi().createWalletByAccount("evm", mnemonic, curAccount);
      Wallet? solWallet = await WalletCoreApi().createWalletByAccount("solana", mnemonic, curAccount);
      Wallet? tronWallet = await WalletCoreApi().createWalletByAccount("tron", mnemonic, curAccount);

      var address = wallet.address.toLowerCase();
      var solAddress = solWallet.address;
      var tronAddress = tronWallet.address;

      var pubKey = wallet.publicKey;
      var solPubKey = solWallet.publicKey;
      var tronPubKey = tronWallet.publicKey;

      String priKeyOrigin = wallet.privateKey;
      String solPriKeyOrigin = solWallet.privateKey;
      String tronPriKeyOrigin = tronWallet.privateKey;

      //如果数据库里面有这个钱包就 account+1 重新创建
      WalletEntity? tmpData = await MSXDao.ins.wallet.getWalletsByAddress(address);
      if (tmpData != null) {
        return addAccount(pwd: pwd, user: user, walletName: walletName, account: curAccount + 1);
      }

      String? aesKey;
      String? key = _getAesKey();
      if (key == null) {
        return false;
      } else {
        aesKey = Web3Crypto.decrypt(key, pwd, pwd, keyEncryptSalt);
      }
      if (aesKey != null) {
        String? encryptPriKey = "";
        if (priKeyOrigin.isNotEmpty) {
          encryptPriKey = Web3Crypto.encryptWithKey(priKeyOrigin, aesKey, pwd);
        }
        String? solEncryptPriKey = "";
        if (solPriKeyOrigin.isNotEmpty) {
          solEncryptPriKey = Web3Crypto.encryptWithKey(solPriKeyOrigin, aesKey, pwd);
        }
        String? tronEncryptPriKey = "";
        if (tronPriKeyOrigin.isNotEmpty) {
          tronEncryptPriKey = Web3Crypto.encryptWithKey(tronPriKeyOrigin, aesKey, pwd);
        }


        int index = getWalletNameIndex();
        index += 1;
        String name = "[[account]]$index";
        if (walletName?.isNotEmpty == true) {
          name = walletName!;
        }

        await MSXDao.ins.wallet.insertOrUpdate(WalletEntity(
            chainType: 'all',
            source: wallet.walletType,
            address: address,
            pubKey: pubKey,
            priKey: encryptPriKey!,
            solAddress: solAddress,
            solPubKey: solPubKey,
            solPriKey: solEncryptPriKey!,
            tronAddress: tronAddress,
            tronPubKey: tronPubKey,
            tronPriKey: tronEncryptPriKey!,
            isBackUp: data.isBackUp,
            userId: data.userId,
            account: wallet.account,
            name: name));

        setWalletNameIndex(index);
        setSelectWalletInfo(account: wallet.account, userId: data.userId);
        _wallets = await MSXDao.ins.wallet.getAllEntity();
        _userId = data.userId;
        return true;
      }
    }
    return await addUser(true, pwd);
  }

  /*添加新用户*/
  Future<bool> addUser(bool isCreate, String pwd,
      {String? mnemonic, String? privateKey, String? walletName, MSXChainType importType = MSXChainType.evm, bool? isVault = false}) async {
    Wallet? wallet;
    Wallet? solWallet;
    Wallet? tronWallet;
    bool needUpdateMnemonicIndex = true;
    bool isImportWalletByPrivateKey = false;
    if (isCreate) {
      wallet = await WalletCoreApi().createWallet("evm");
      solWallet = await WalletCoreApi().importWalletByMnemonic("solana", wallet.mnemonic!);
      tronWallet = await WalletCoreApi().importWalletByMnemonic("tron", wallet.mnemonic!);
    } else if (mnemonic?.isNotEmpty == true) {
      wallet = await WalletCoreApi().importWalletByMnemonic("evm", mnemonic!);
      solWallet = await WalletCoreApi().importWalletByMnemonic("solana", mnemonic);
      tronWallet = await WalletCoreApi().importWalletByMnemonic("tron", mnemonic);
    } else if (privateKey?.isNotEmpty == true) {
      needUpdateMnemonicIndex = false;
      isImportWalletByPrivateKey = true;
      //这里需要判断私钥格式
      switch (importType) {
        case MSXChainType.evm:
          if (isValidateEvmPrivateKey(privateKey!)) {
            wallet = await WalletCoreApi().importWalletByPrivateKey("evm", privateKey);
          }
          break;
        case MSXChainType.sol:
          if (isValidateSolPrivateKey(privateKey!)) {
            solWallet = await WalletCoreApi().importWalletByPrivateKey("solana", privateKey);
          }
          break;
        case MSXChainType.tron:
          if (isValidateTronPrivateKey(privateKey!)) {
            tronWallet = await WalletCoreApi().importWalletByPrivateKey("tron", privateKey);
          }
          break;
      }
    }
    var address = "";
    var solAddress = "";
    var tronAddress = "";
    var pubKey = "";
    var solPubKey = "";
    var tronPubKey = "";
    String priKeyOrigin = "";
    String solPriKeyOrigin = "";
    String tronPriKeyOrigin = "";
    int account = 0;
    String chainType = "";
    String source = "";
    if (wallet != null) {
      address = wallet.address.toLowerCase();
      WalletEntity? data = await MSXDao.ins.wallet.getWalletsByAddress(address);
      if (data != null) {
        return false;
      }
      pubKey = wallet.publicKey;
      priKeyOrigin = wallet.privateKey;
      account = wallet.account;
      chainType = wallet.chainType;
      source = wallet.walletType;
    }
    if (solWallet != null) {
      solAddress = solWallet.address;
      WalletEntity? data = await MSXDao.ins.wallet.getSolWalletsByAddress(solAddress);
      if (data != null) {
        return false;
      }
      solPubKey = solWallet.publicKey;
      solPriKeyOrigin = solWallet.privateKey;
      account = solWallet.account;
      chainType = solWallet.chainType;
      source = solWallet.walletType;
    }
    if (tronWallet != null) {
     tronAddress = tronWallet.address;
     WalletEntity? data = await MSXDao.ins.wallet.getTronWalletsByAddress(tronAddress);
     if (data != null) {
       return false;
     }
     tronPubKey = tronWallet.publicKey;
     tronPriKeyOrigin = tronWallet.privateKey;
     account = tronWallet.account;
     chainType = tronWallet.chainType;
     source = tronWallet.walletType;
    }
    if (wallet != null || solWallet != null || tronWallet != null) {
      var userId = Web3Crypto.getRandomString;
      String? mnemonicOrigin = wallet?.mnemonic;
      String? aesKey;
      String? key = _getAesKey();
      if (key == null) {
        aesKey = Web3Crypto.createAESKey();
      } else {
        aesKey = Web3Crypto.decrypt(key, pwd, pwd, keyEncryptSalt);
      }
      if (aesKey != null) {
        String? encryptMnemonic = "";
        if (mnemonicOrigin != null && mnemonicOrigin.isNotEmpty) {
          encryptMnemonic = Web3Crypto.encryptWithKey(mnemonicOrigin, aesKey, pwd);
        }
        String? encryptPriKey = "";
        if (priKeyOrigin.isNotEmpty) {
          encryptPriKey = Web3Crypto.encryptWithKey(priKeyOrigin, aesKey, pwd);
        }
        String? solEncryptPriKey = "";
        if (solPriKeyOrigin.isNotEmpty) {
          solEncryptPriKey = Web3Crypto.encryptWithKey(solPriKeyOrigin, aesKey, pwd);
        }
        String? tronEncryptPriKey = "";
        if (tronPriKeyOrigin.isNotEmpty) {
          tronEncryptPriKey = Web3Crypto.encryptWithKey(tronPriKeyOrigin, aesKey, pwd);
        }

        int index = getWalletNameIndex();
        index += 1;
        String name = "[[account]]$index";
        if (walletName?.isNotEmpty == true) {
          name = walletName!;
        }

        String userName = "";
        int indexMn = getMnemonicNameIndex();
        if (needUpdateMnemonicIndex) {
          indexMn += 1;
          userName = "[[mnemonic]]$indexMn";
        }

        UserEntity? data;
        if (encryptMnemonic?.isNotEmpty == true) {
          data = await MSXDao.ins.user.getUserByMn(encryptMnemonic!);
        }
        if (data != null) {
          userId = data.userId;
        } else {
          await MSXDao.ins.user.insertOrUpdate(UserEntity(userId: userId, mnemonic: encryptMnemonic!, name: userName));
        }

        await MSXDao.ins.wallet.insertOrUpdate(WalletEntity(
            chainType: isImportWalletByPrivateKey ? chainType : 'all',
            source: source,
            address: address,
            pubKey: pubKey,
            priKey: encryptPriKey!,
            solAddress: solAddress,
            solPriKey: solEncryptPriKey!,
            solPubKey: solPubKey,
            tronAddress: tronAddress,
            tronPriKey: tronEncryptPriKey!,
            tronPubKey: tronPubKey,
            isVault: isVault.toString(),
            isBackUp: (!isCreate).toString(),
            userId: userId,
            account: account,
            name: name));

        //将wallet存入DB
        var encryptedKey = Web3Crypto.encrypt(aesKey, pwd, pwd, keyEncryptSalt);
        _insertAESKey(encryptedKey!);
        setWalletNameIndex(index);
        if (needUpdateMnemonicIndex) {
          setMnemonicNameIndex(indexMn);
        }
        setSelectWalletInfo(account: account, userId: userId);
        _wallets = await MSXDao.ins.wallet.getAllEntity();
        _userId = userId;
        return true;
      }
    }
    return false;
  }

  /*获取私钥*/
  Future<String> getPrivateKey({required String pwd, String? userId, MSXChainType type = MSXChainType.evm, int account = 0}) async {
    WalletEntity data = await getWallet(userId: userId, account: account);
    var encryptPriKey = data.priKey;
    switch (type) {
      case MSXChainType.evm:
        encryptPriKey = data.priKey;
        break;
      case MSXChainType.sol:
        encryptPriKey = data.solPriKey;
        break;
      case MSXChainType.tron:
        encryptPriKey = data.tronPriKey;
        break;
    }
    var priKey = await _decrypt(encryptPriKey, pwd);
    if (priKey?.isNotEmpty == true) {
      return priKey!;
    } else {
      throw FlutterError("empty priKey");
    }
  }

  /*获取助记词*/
  Future<String> getMnemonic({required String pwd, String? userId}) async {
    var tmpUserId = userId ?? await getUserId();
    UserEntity? data = await MSXDao.ins.user.getUserByUserId(tmpUserId);
    if (data != null) {
      var encryptMnemonic = data.mnemonic;
      var mnemonic = await _decrypt(encryptMnemonic, pwd);
      if (mnemonic?.isNotEmpty == true) {
        return mnemonic!;
      } else {
        throw FlutterError("empty mnemonic");
      }
    } else {
      throw FlutterError("empty user data");
    }
  }

  /*获取钱包*/
  Future<WalletEntity> getWallet({String? userId, String type = "all", int account = 0}) async {
    var currentEntry = await getSelectWalletInfo();
    //如果userId就是当前选中的userId
    WalletEntity? entry;
    if (userId == null || currentEntry?.userId == userId) {
      entry = currentEntry;
    } else {
      List<WalletEntity> walletList = await MSXDao.ins.wallet.getAllWalletsByUserId(userId);
      entry = walletList.firstOrNull;
    }
    if (entry != null) {
      return entry;
    } else {
      throw FlutterError("empty wallet data");
    }
  }

  /// 是否备份了
  Future<bool> isBackUp({String? userId}) async {
    WalletEntity data = await getWallet(userId: userId);
    bool isBackup = data.isBackUp.toBool();
    return isBackup;
  }

  /// 是否备份了
  Future<bool> setIsBackUp({required bool isBackup, String? userId, bool? isVault}) async {
    var tmpUserId = userId ?? await getUserId();
    var tmpWallet = await getWallet();
    List<WalletEntity> walletList = await MSXDao.ins.wallet.getAllWalletsByUserId(tmpUserId);
    List<WalletEntity> newList = walletList.map((e) {
      e.isBackUp = isBackup.toString();
      e.isVault = isVault.toString();
      return e;
    }).toList();
    bool newData = await MSXDao.ins.wallet.updateList(newList);
    _wallets = await MSXDao.ins.wallet.getAllEntity();
    return newData;
  }

  /*修改密码*/
  Future changePassword({required String oldPwd, required String newPwd}) async {
    String? aesKey;
    String? key = _getAesKey();
    if (key != null) {
      aesKey = Web3Crypto.decrypt(key, oldPwd, oldPwd, keyEncryptSalt);
      if (aesKey != null) {
        List<UserEntity> users = await MSXDao.ins.user.getAllEntity();
        for (UserEntity u in users) {
          String mn = u.mnemonic;
          String userId = u.userId;
          if (mn.isNotEmpty) {}
          String? originMn = _decryptWithKey(mn, aesKey, oldPwd);
          if (originMn != null) {
            List<WalletEntity> wallets = await MSXDao.ins.wallet.getAllWalletsByUserId(userId);
            for (WalletEntity w in wallets) {
              String? originPrivateKey = _decryptWithKey(w.priKey, aesKey, oldPwd);
              if (originPrivateKey != null) {
                String? newPrivateKey = _encryptWithKey(originPrivateKey, aesKey, newPwd);
                if (newPrivateKey != null) {
                  w.priKey = newPrivateKey;
                  await MSXDao.ins.wallet.update(w);
                }
              }
            }
            String? newMn = _encryptWithKey(originMn, aesKey, newPwd);
            if (newMn != null) {
              u.mnemonic = newMn;
              await MSXDao.ins.user.update(u);
            }
          }
        }
        String? newKey = Web3Crypto.encrypt(aesKey, newPwd, newPwd, keyEncryptSalt);
        if (newKey != null) {
          _insertAESKey(newKey);
        }
        _wallets = await MSXDao.ins.wallet.getAllEntity();
      }
    }
  }

  _insertAESKey(String key) {
    _secureStorage.encodeString(keyAES, key);
  }

  String? _getAesKey() {
    return _secureStorage.decodeString(keyAES);
  }

  Future<String?> decrypt(String msg, String pwd) async {
    return _decrypt(msg, pwd);
  }

  ///验证密码
  bool checkPsw(String psw) {
    try {
      if (_getAesKey() == null) {
        return false;
      }
      Web3Crypto.decrypt(_getAesKey()!, psw, psw, keyEncryptSalt);
      return true;
    } catch (e) {}
    return false;
  }

  Future<String?> _decrypt(String msg, String pwd) async {
    if (msg.isEmpty) return msg;
    var key = _getAesKey();
    String? result;
    if (key != null) {
      var aesKey = Web3Crypto.decrypt(key, pwd, pwd, keyEncryptSalt);
      result = Web3Crypto.decryptWithKey(msg, aesKey!, pwd);
      return result;
    } else {
      throw FlutterError("empty AesKey");
    }
  }

  String? _decryptWithKey(String msg, String key, String iv) {
    if (msg.isEmpty) return msg;
    return Web3Crypto.decryptWithKey(msg, key, iv);
  }

  String? _encryptWithKey(String msg, String key, String iv) {
    if (msg.isEmpty) return msg;
    return Web3Crypto.encryptWithKey(msg, key, iv);
  }

  ChainInfo getCurrentChain() {
    //默认gJuChainInfo
    var chainId = _secureStorage.decodeString(keySelectedChain) ?? "-1";
    //-1是自己存入的一个假链
    if (chainId == "-1") {
      // return myAllChainList.isNotEmpty ? myAllChainList[0] : gJuChainInfo;
      return MSXChainService.ins.allChainInfo.isNotEmpty ? MSXChainService.ins.allChainInfo[0] : gJuChainInfo;
    } else {
      return MSXChainService.ins.findChainInfoById(chainId: chainId.toInt()) ?? gJuChainInfo;
    }
  }

  Future<TokenEntity> addAndUpdateToken(TokenEntity token) async {
    var tmpToken = TokenEntity.fromJson(token.toJson());
    var tokenData = await MSXDao.ins.token.getTokenByUserIdAddress(token.userId, token.address, token.chain);
    if (tokenData != null) {
      tmpToken.id = tokenData.id;
    }
    var result = await MSXDao.ins.token.insertOrUpdate(tmpToken);
    return result;
  }

  Future<List<TokenEntity>> getCustomTokenList(String chain, {String? userId}) async {
    var tmpUserId = userId ?? await getUserId();
    var tokenList = await MSXDao.ins.token.getTokenListByUserId(tmpUserId, chain);
    return tokenList;
  }

  //存储选中的链的key
  Future setSelectChainId(String chainId) async {
    _secureStorage.encodeString(keySelectedChain, chainId);
  }

  ///存储选中的钱包
  Future setSelectWalletInfo({required num account, required String userId}) async {
    var map = {};
    map["userId"] = userId;
    map["account"] = account;
    _secureStorage.encodeString(keySelectWallet, jsonEncode(map));
    _userId = null;
    _account = null;
  }

  ///获取选中的钱包
  Future<WalletEntity?> getSelectWalletInfo({String type = "all"}) async {
    var mapStr = _secureStorage.decodeString(keySelectWallet);
    var userId = "";
    var account = -1;
    if (mapStr != null && mapStr.isNotEmpty) {
      var map = jsonDecode(mapStr);
      if (map is Map) {
        userId = map["userId"] ?? "";
        account = map["account"] ?? -1;
      }
    }

    var walletList = await getWalletList(type: type);
    if (userId.isEmpty || account < 0) {
      setWallet(walletList.isNotEmpty ? walletList[0] : null);
      return walletList.isNotEmpty ? walletList[0] : null;
    }

    for (int i = 0; i < walletList.length; i++) {
      if (walletList[i].userId == userId && walletList[i].account == account) {
        setWallet(walletList[i]);
        return walletList[i];
      }
    }

    setWallet(walletList.isNotEmpty ? walletList[0] : null);
    return walletList.isNotEmpty ? walletList[0] : null;
  }

  int getWalletNameIndex() {
    int index = _secureStorage.decodeInt(keyWalletIndex, defaultValue: 0);
    return index;
  }

  void setWalletNameIndex(int index) {
    _secureStorage.encodeInt(keyWalletIndex, index);
  }

  ///更新钱包
  Future<bool> updateWallet(WalletEntity walletInfo) async {
    try {
      await MSXDao.ins.wallet.update(walletInfo);
      return true;
    } catch (e) {
      return false;
    }
  }

  int getMnemonicNameIndex() {
    int index = _secureStorage.decodeInt(keyMnemonicIndex, defaultValue: 0);
    return index;
  }

  void setMnemonicNameIndex(int index) {
    _secureStorage.encodeInt(keyMnemonicIndex, index);
  }

  void setBiometricIndex(int index) async {
    _secureStorage.encodeInt(keyBiometricIndex, index);
  }

  int getBiometricIndex() {
    var result = _secureStorage.decodeInt(keyBiometricIndex) ?? 0;
    return result;
  }

  ///删除钱包
  Future<bool> deleteWallet(int account, String userId) async {
    try {
      await MSXDao.ins.wallet.removeWalletDataByUserId(userId, account);
      var list = await MSXDao.ins.wallet.getAllWalletsByUserId(userId);
      if (list.isEmpty) {
        await MSXDao.ins.user.removeUserDataByUserId(userId);
      }
      await MSXDao.ins.tx.removeByByUserId(userId: userId, account: account);
      await MSXDao.ins.token.removeByByUserId(userId: userId, account: account);
      _wallets = await MSXDao.ins.wallet.getAllEntity();
      //如果 一个钱包都没有 清空所有数据
      if (_wallets.isEmpty) {
        await cleanData();
        MSXChainService.ins.chainInfoList.clear();
        MSXChainService.ins.unAddChainInfoList.clear();
      }
      return true;
    } catch (e) {
      return false;
    }
  }

  /**
   * TxRecord pending状态交易记录查询
   */
  Future saveTransferRecord(TxEntity data) async {
    await MSXDao.ins.tx.insertOrUpdate(data);
  }

  Future<List<TxEntity>> getTransferRecord(String chain,
      {int account = 0, String? userId, TxState state = TxState.pending}) async {
    var tmpUserId = userId ?? await getUserId();
    var list = await MSXDao.ins.tx.query(chain: chain, txState: state, userId: tmpUserId, account: account);
    return list;
  }

  Future<TxEntity> delTx(TxEntity t) {
    return MSXDao.ins.tx.remove(t);
  }

  Future<int> delTxByNonce(String chain, int nonce, {String? userId}) async {
    var tmpUserId = userId ?? await getUserId();
    return await MSXDao.ins.tx.removeByNonce(userId: tmpUserId, chain: chain, nonce: nonce);
  }

  Future<void> changeTransferRecordState(TxEntity txR) async {
    await MSXDao.ins.tx.update(txR);
  }

  //保存点过的dapp数据
  Future saveLast60DayInventDappModel(String list) async {
    _secureStorage.encodeString(keyInventDappModel, jsonEncode(list));
  }

  //保存收藏的
  Future<bool> saveConnectDappModel(MSXDappHasCollectModel data) async {

    try {
      final existingList = await getConnectDappModel();
      final newList = existingList.where((item) => item.id != data.id).toList();
      newList.insert(0, data);
      await _secureStorage.encodeString(keyCollectDappModel, jsonEncode(newList));
      return true;
    } catch (e) {
      return false;

    }
  }

  //获取收藏过的
  Future<List<MSXDappHasCollectModel>> getConnectDappModel() async {
    try {
      final result = await _secureStorage.decodeString(keyCollectDappModel);
      if (result == null || result.isEmpty) return [];

      try {
        final decoded = jsonDecode(result);
        if (decoded is! List) return [];

        final List<MSXDappHasCollectModel> collections = [];

        for (final item in decoded) {
          try {
            if (item is Map<String, dynamic>) {
              final model = MSXDappHasCollectModel.fromJson(item);
              if (model.id != null) {
                collections.add(model);
              }
            }
          } catch (e) {
          }
        }
        return collections;
      } catch (e) {
        return [];
      }
    } catch (e) {
      return [];
    }
  }

  //取消收藏
  Future<bool> deleteCollectData(MSXDappHasCollectModel data) async {
    try {
      final existingList = await getConnectDappModel();

      // 查找要删除的项
      final indexToDelete = existingList.indexWhere((item) => item.id == data.id);

      if (indexToDelete == -1) {
        return false;
      }

      final newList = List<MSXDappHasCollectModel>.from(existingList);
      newList.removeAt(indexToDelete);

      await _secureStorage.encodeString(keyCollectDappModel, jsonEncode(newList));
      return true;

    } catch (e) {
      return false;
    }
  }

  //存储搜索过的dappLink
  Future saveSearchDAppLink(String list) async {
    _secureStorage.encodeString(keySearchHistoryMode, jsonEncode(list));
  }

  //获取存储过的dappLink
  Future<MSXLimitedList<DappTypleListModel>?> getSearchDAppLink() async {
    try {
      //这是村字符串的link，感觉不太行，打开dapp 少参数
      // final result = await _secureStorage.decodeString(keySearchHistoryMode) ?? "";
      // if(result!=null && result.isNotEmpty){
      //   final decoded = jsonDecode(result);
      //   final storedList = MSXLimitedList.fromJsonString<String>(
      //       decoded,
      //           (json) => json
      //   );
      //
      //   return storedList;
      // }
      var result = await _secureStorage.decodeString(keySearchHistoryMode) ?? "";
      if (result != null && result.isNotEmpty) {
        final decoded = jsonDecode(result);
        final storedList = MSXLimitedList.fromJsonString(
          decoded,
          (json) => DappTypleListModel.fromJson(json),
          maxLength: 10,
        );

        return storedList;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  //获取点过的app
  Future<MSXLimitedList<DappTypleListModel>?> getLast60DayInventDappModel() async {
    try {
      var result = await _secureStorage.decodeString(keyInventDappModel) ?? "";
      if (result != null && result.isNotEmpty) {
        final decoded = jsonDecode(result);
        final storedList = MSXLimitedList.fromJsonString(decoded, (json) => DappTypleListModel.fromJson(json));
        return storedList;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future set60Time(int time) async {
    _secureStorage.encodeInt(key60DayDate, time);
  }

  Future<int> get60Time() async {
    var result = _secureStorage.decodeInt(key60DayDate) ?? 0;
    return result;
  }

  Future remove60DaySelectDappModel() async {
    _secureStorage.removeValue(keyInventDappModel);
  }


  ///获取地址薄
  Future<List<MSXAddressBook>> getAddressBookListData() async {
    try {
      var result = await _secureStorage.decodeString(keyAddressBook) ?? "";
      if (result.isNotEmpty) {
        final decoded = jsonDecode(result) as List<dynamic>;

        return decoded.map((item) {
          if (item is Map<String, dynamic>) {
            return MSXAddressBook.fromJson(item);
          }
          return MSXAddressBook.fromJson(item as Map<String, dynamic>);
        }).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  //添加地址薄
  Future<bool> setAddressBookData(MSXAddressBook data) async {
    try {
      var result = await _secureStorage.decodeString(keyAddressBook) ?? "";
      List<dynamic> addressBookList = [];

      if (result.isNotEmpty) {
        final existingList = jsonDecode(result) as List<dynamic>;
        addressBookList = existingList.toList();

        // 检查是否已存在相同地址和相同chainId
        final existingIndex = addressBookList.indexWhere((item) {
          if (item is Map<String, dynamic>) {
            return item['address'] == data.address &&
                item['chainInfo'] != null &&
                item['chainInfo']['chainId'] == data.chainInfo.chainId;
          }
          return false;
        });

        if (existingIndex != -1) {
          // 如果已存在则先删除旧数据
          addressBookList.removeAt(existingIndex);
        }
        addressBookList.insert(0, data.toJson());
      } else {
        addressBookList.add(data.toJson());
      }

      await _secureStorage.encodeString(keyAddressBook, jsonEncode(addressBookList));
      return true;
    } catch (e) {
      XCMToast.error("save error: $e");
      return false;
    }
  }

  //删除地址
  Future<bool> deleteAddressBookData(MSXAddressBook data) async {
    try {
      var result = await _secureStorage.decodeString(keyAddressBook) ?? "";
      if (result.isEmpty) {
        return false;
      }

      final existingList = jsonDecode(result) as List<dynamic>;
      final List<dynamic> addressBookList = existingList.toList();

      final indexToDelete = addressBookList.indexWhere((item) {
        if (item is Map<String, dynamic>) {
          return item['address'] == data.address &&
              item['chainInfo'] != null &&
              item['chainInfo']['chainId'] == data.chainInfo.chainId;
        }
        return false;
      });

      if (indexToDelete == -1) {
        return false;
      }

      addressBookList.removeAt(indexToDelete);
      await _secureStorage.encodeString(keyAddressBook, jsonEncode(addressBookList));
      return true;

    } catch (e) {
      return false;
    }
  }

  //改地址
  Future<bool> updateAddressBookData(MSXAddressBook oldData, MSXAddressBook newData) async {
    try {
      var result = await _secureStorage.decodeString(keyAddressBook) ?? "";
      if (result.isEmpty) {
        return false;
      }

      final existingList = jsonDecode(result) as List<dynamic>;
      final List<dynamic> addressBookList = existingList.toList();


      final indexToUpdate = addressBookList.indexWhere((item) {
        if (item is Map<String, dynamic>) {
          try {
            // 获取地址和chainId
            String itemAddress = item['address']?.toString() ?? '';
            String itemChainId = '';
            // 处理chainInfo可能为null或格式不正确的情况
            if (item['chainInfo'] is Map<String, dynamic>) {
              itemChainId = item['chainInfo']['chainId']?.toString() ?? '';
            }
            return itemAddress == oldData.address &&
                itemChainId == oldData.chainInfo.chainId.toString();
          } catch (e) {
            return false;
          }
        }
        return false;
      });

      if (indexToUpdate == -1) {
        return false;
      }

      // 检查新地址是否与其他条目冲突（排除当前修改的条目）
      final conflictIndex = addressBookList.indexWhere((item) {
        if (item is Map<String, dynamic>) {
          try {
            String itemAddress = item['address']?.toString() ?? '';
            String itemChainId = '';

            if (item['chainInfo'] is Map<String, dynamic>) {
              itemChainId = item['chainInfo']['chainId']?.toString() ?? '';
            }

            // 检查是否与其他条目冲突（排除当前修改的条目）
            return itemAddress== newData.address &&
                itemChainId == newData.chainInfo.chainId &&
                // 排除当前正在修改的条目
                !(itemAddress == oldData.address &&
                    itemChainId == oldData.chainInfo.chainId);
          } catch (e) {
            return false;
          }
        }
        return false;
      });

      if (conflictIndex != -1) {
        return false;
      }

      // 先删除旧数据
      addressBookList.removeAt(indexToUpdate);
      // 更新
      addressBookList.insert(0, newData.toJson());

      await _secureStorage.encodeString(keyAddressBook, jsonEncode(addressBookList));
      return true;

    } catch (e) {

      return false;
    }
  }


  ///全链
  final List<ChainInfo> myAllChainList = [];

  String getAddressByType(MSXChainType type, WalletEntity data) {
    switch (type) {
      case MSXChainType.evm:
        return data.address;
      case MSXChainType.sol:
        return data.solAddress;
      case MSXChainType.tron:
        return data.tronAddress;
    }
  }

  cleanData() async {
    await MSXDao.ins.wallet.removeAll();
    await MSXDao.ins.user.removeAll();
    await MSXDao.ins.token.removeAll();
    await MSXDao.ins.tx.removeAll();
    _userId = null;
    _secureStorage.clearAll();
    _wallets = [];
    _selectWallet = null;
  }
}
