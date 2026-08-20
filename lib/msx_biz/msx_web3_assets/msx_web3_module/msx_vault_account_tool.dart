import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_web3_module/msx_bind_wallet_strongbox_dialog.dart';


/// Vault 账号工具类（单例）
class MSXVaultAccountTool {
  // 私有构造函数
  MSXVaultAccountTool._internal();
  // 单例实例
  static final MSXVaultAccountTool ins = MSXVaultAccountTool._internal();

  // 是否从绑定页PUSH
  bool _isBindPush = false;

  // Getter
  bool get isBindPush => _isBindPush;

  // Setter
  set isBindPush(bool value) {
    _isBindPush= value;
  }

  /// 是否存在可做为 Vault 账户
  Future<bool> hasVaultAccount() async {
    var list = await MSXWeb3AccountService.ins.getWalletList();
    return list.any((e) => e.isVault.isBool);
  }

  // 名称修改
  String displayName(BuildContext context, String name) {
    if (name.startsWith("[[account]]")) {
      return name.replaceFirst("[[account]]", context.l10n().wallet_fiat_account);
    }
    return name;
  }

  /// 获取可做为 Vault 账户列表（没有则返回空数组）
  Future<List<MSXWallet>> getVaultAccounts(BuildContext context) async {
    var list = await MSXWeb3AccountService.ins.getWalletList();
    return list
        .where((e) => (e.isVault ?? '').toLowerCase() == 'true')
        .map((e) {
      final shortAdd = e.address.length > 10
          ? '${e.address.substring(0, 6)}...${e.address.substring(e.address.length - 6)}'
          : e.address;
      return MSXWallet(
        name: displayName(context, e.name),
        address: e.address,
        shortAddress: shortAdd,
      );
    }).toList();
  }

  /// 获取输入钱包地址的userid
  Future<String?> getUserIdByAddress(String address) async {
    var list = await MSXWeb3AccountService.ins.getWalletList();
    try {
      final wallet = list.firstWhere(
            (e) => e.address.toLowerCase() == address.toLowerCase(),
      );
      return wallet.userId;
    } catch (_) {
      return null;
    }
  }

  // 判断有无Web3钱包
  Future<bool> checkWalletExists() async {
    try {
      var result = await MSXWeb3AccountService.ins.hasUser();
      return result;
    } catch (e) {
      return false;
    }
    // MSXLoading.dismiss();
  }

  /// 获取当前已设定的 Vault 账户
  Future<MSXWallet?> getCurrentVaultAccount() async {
    return null;
  }
}
