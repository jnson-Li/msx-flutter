import 'dart:math';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:wallet_core/plugin/wallet_core.g.dart';

import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_api/msx_saftey_wallet_spot_repository.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_web3_module/msx_select_create_wallet_type_dialog.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_web3_module/msx_sign_message_sheet.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_web3_module/msx_vault_account_tool.dart';

/// 钱包实体
class MSXWallet {
  final String name;
  final String address;      // 完整地址
  final String shortAddress; // 缩写地址

  MSXWallet({
    required this.name,
    required this.address,
    required this.shortAddress,
  });
}

class MSXConfirmData {
  final MSXWallet wallet;
  final String message;
  final String signature;

  MSXConfirmData(this.wallet, this.message, this.signature);
}

/// 主绑定弹窗
class MSXBindWalletStrongBoxDialog extends StatefulWidget {

  final VoidCallback onCancel;
  final ValueChanged<MSXConfirmData> onConfirm;

  const MSXBindWalletStrongBoxDialog({
    Key? key,
    required this.onCancel,
    required this.onConfirm,
  }) : super(key: key);

  @override
  State<MSXBindWalletStrongBoxDialog> createState() =>
      MSX_JuBindWalletStrongBoxDialogState();
}

class MSX_JuBindWalletStrongBoxDialogState
    extends State<MSXBindWalletStrongBoxDialog> {
  MSXWallet? _selectedWallet;
  List<MSXWallet> _wallets = [];
  String? _message; // MSXAPI 返回的待签名 message
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _getWalletList();
  }

  Future<void> _getWalletList() async {
    try {
      final wallets = await MSXVaultAccountTool.ins.getVaultAccounts(context);
      if (!mounted) return;
      setState(() {
        _wallets = wallets;
        _selectedWallet = _wallets.isNotEmpty ? _wallets.first : null;
      });
      if (_selectedWallet != null) {
        _fetchSignMessage(); // 获取签名消息
      }
    } catch (e) {
      XCMToast.error(e.toString());
    }
  }

  Future<void> _fetchSignMessage() async {
    MSXLoading.show();
    try {
      final msg = await MSXSafetyWalletSpotRepository().getSignMessage(_selectedWallet!.address);
      if (mounted) {
        setState(() {
          _message = msg;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
      }
    } finally {
      MSXLoading.dismiss();
    }
  }

  void _openSelectWallet() async {
    final MSXWallet? result = await showModalBottomSheet<MSXWallet>(
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
      ),
      builder: (context) {
        return MSX_SelectWalletSheet(
          wallets: _wallets,
          selected: _selectedWallet,
        );
      },
    );

    if (result != null) {
      setState(() {
        _selectedWallet = result;
      });
    }
    _fetchSignMessage(); // 更新签名消息
  }

  double getInitialChildSize(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    if (height < 700) { // iphoneX
      return 0.72; // 小屏
    } else if (height < 900) { // 16
      return 0.62; // 中屏
    } else if (height < 1000) { // 16PM
      return 0.55; // 大屏
    } else {
      return 0.50; // 平板
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: getInitialChildSize(context),
      minChildSize: 0.4,
      maxChildSize: 0.8,
      builder: (_, controller) {
        return Container(
          padding: const EdgeInsets.only(left: 20, right: 20, bottom: 20, top: 6),
          decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
          ),
          child: Column(
            children: [
              Container(
                width: 31,
                height: 3,
                // margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  //color: Color(0xffEAEAED),
                  color: context.cvColors().borderSubtle,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Container(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.only(top: 20),
                child: Text(
                  context.l10n().safewallet_bind_dialog_title,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: context.cvColors().textFirst),
                ),
              ),
              const SizedBox(height: 32),

              // 图标区
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // SvgPicture.asset(
                  //   context.asset(MsximageAsset.assetSvgMsxSpotJuVaultWalletIcon),
                  //   width: 130,
                  //   height: 41,
                  // ),
                ],
              ),
              const SizedBox(height: 32),

              // 钱包选择框
              InkWell(
                onTap: _openSelectWallet,
                child: Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  height: 44,
                  decoration: BoxDecoration(
                    border: Border.all(color: context.cvColors().borderSubtle,),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(context.l10n().safewallet_bind_dialog_select_title, style: context.font14().copyWith(
                        fontWeight: FontWeight.w400,
                        // color: Color(0xff8E8E92)
                        color: context.cvColors().textThird,
                      )),
                      Expanded(
                          child: Container(
                            alignment: Alignment.centerRight,
                            child: Text(
                              _selectedWallet != null
                                  ? "${_selectedWallet!.shortAddress}"
                                  : "",
                              style: context.font14().copyWith(
                                fontWeight: MSXFontWeightXT.medium,
                                color: context.cvColors().textFirst
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          )
                      ),
                      //
                      SvgPicture.asset(
                        context.assetNoDark(MsximageAsset.assetSvgMsxSpotSelectWalletArrow),
                        width: 20,
                        height: 20,
                        colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst,
                          BlendMode.srcIn,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              Text(
                context.l10n().safewallet_bind_dialog_select_content,
                style: context.font14().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: FontWeight.w400),
                textAlign: TextAlign.left,
              ),
              const SizedBox(height: 16),
              //Text('请务必确认您已备份该钱包的助记词或私钥，此备份是恢复资金的唯一途径，一旦丢失，资产将永久丢失且无法追回。点击"确认绑定"后，系统会要求您完成Web3钱包的安全验证'),
              // Text(context.l10n().safewallet_bind_sign_tips),
              Container(
                padding: const EdgeInsets.all(MSXUIConstants.px_12),
                decoration: BoxDecoration(
                  color: context.cvColors().bgOrange,
                  borderRadius: BorderRadius.circular(MSXUIConstants.px_6),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 信息图标
                    SvgPicture.asset(
                        context.assetNoDark(MsximageAsset.assetSvgMsxSpotJuWalletInfo),
                        width: 16,
                        height: 16,
                        colorFilter: ColorFilter.mode(
                          context.cvColors().main,
                          BlendMode.srcIn,
                        ),
                    ),
                    const SizedBox(width: MSXUIConstants.px_8),
                    // 提示文字
                    Expanded(
                      child: Text(
                        context.l10n().safewallet_bind_sign_tips,
                        // style: context.cvColors().colorBlack.s12W400,//#151517
                        style: context.font14().copyWith(
                            color: context.cvColors().textFirst,
                            fontWeight: FontWeight.w400),
                        textAlign: TextAlign.left,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),

              // 按钮
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: (){
                        // 先关闭当前弹窗
                        Navigator.of(context).pop();
                        widget.onCancel();
                      },
                      style: OutlinedButton.styleFrom(
                        backgroundColor: context.cvColors().bgFirst,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                        side: BorderSide(color: context.cvColors().borderStrong),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: Text(context.l10n().cancel, style: TextStyle(color: context.cvColors().blackWhite, fontSize: 16, fontWeight: FontWeight.w500),),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _selectedWallet == null
                          ? null
                          : () async{

                            try {
                              if (_message == null) {
                                XCMToast.error(context.l10n().safewallet_bind_no_signature_message);
                                return;
                              }

                              final userid = await MSXVaultAccountTool.ins.getUserIdByAddress(_selectedWallet!.address);
                              // 用户没导入该钱包
                              if (userid == null) {
                                XCMToast.error(context.l10n().safewallet_bind_import_this_wallet);//请先导入该钱包才能提现
                                Future.delayed(const Duration(milliseconds: 250), () async{
                                  final psword = await MSXWeb3AccountService.ins.getPwd(context);
                                  context.push(MSXWeb3WalletsRouters.web3WalletImport, extra: {
                                    MSXWeb3WalletsRouters.PSW_KEY: psword,
                                    MSXWeb3WalletsRouters.CREATE_OR_IMPORT: MSXWalletType.vault
                                  });
                                });
                                return;
                              }

                              final psw = await MSXWeb3AccountService.ins.getPwd(context);
                              final privateKey = await MSXWeb3AccountService.ins.getPrivateKey(pwd: psw, userId: userid);

                              final signedHexData = "0x${await WalletCoreApi().ethSignMessage(
                                privateKey: privateKey,
                                messageType: "message",
                                chainId: '21000', // juchain 21000
                                message: _message!, // api提供
                              )}";


                              if (!mounted) return; // 保证 widget 还在树上

                              // 等待当前 frame 完成再弹出 bottomSheet，避免 context 异常
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (!mounted) return;
                                showModalBottomSheet(
                                  context: context,
                                  isScrollControlled: true,
                                  barrierColor: context.cvColors().toastBackground,
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
                                  ),
                                  builder: (context) {
                                    return MSXSignMessageSheet(
                                      wallet: _selectedWallet!,
                                      message: _message!,
                                      onCancel: () {
                                        Navigator.of(context).pop();
                                        Navigator.of(context).pop();
                                        widget.onCancel();
                                      },
                                      onConfirm: () {
                                        widget.onConfirm(MSXConfirmData(_selectedWallet!, _message!, signedHexData));
                                      },
                                    );
                                  },
                                );
                              });
                            } catch (e, st) {
                              if (!mounted) return;
                            }
                      },
                      style: ElevatedButton.styleFrom(
                          elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: context.cvColors().bgInversePrimary
                      ),
                      child: Text(context.l10n().confirm,
                          style: TextStyle(color: context.cvColors().whiteBlack, fontSize: 16, fontWeight: FontWeight.w500),),
                    ),
                  ),
                ],
              ),
              SafeArea(child: const SizedBox(height: 0,),) // 20
            ],
          ),
        );
      },
    );
  }
}

/// 钱包选择弹窗
class MSX_SelectWalletSheet extends StatefulWidget {
  final List<MSXWallet> wallets;
  final MSXWallet? selected;

  const MSX_SelectWalletSheet({
    Key? key,
    required this.wallets,
    this.selected,
  }) : super(key: key);

  @override
  State<MSX_SelectWalletSheet> createState() => MSX_SelectWalletSheetState();
}

class MSX_SelectWalletSheetState extends State<MSX_SelectWalletSheet> {
  MSXWallet? _currentSelected;

  @override
  void initState() {
    super.initState();
    _currentSelected = widget.selected; // 初始默认选中
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 10, right: 10, bottom: 10, top: 6),
      color: context.cvColors().bgFirst,
      height: MediaQuery.of(context).size.height * 0.39,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 小横条
          Container(
            width: 31,
            height: 3,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              //color: Color(0xffEAEAED),
              color: context.cvColors().borderSubtle,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // 标题
          Container(
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.only(left: 15),
            child: Text(
              context.l10n().safewallet_bind_dialog_select_title,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: context.cvColors().textFirst),
            ),
          ),
          const SizedBox(height: 10),

          // 钱包列表
          Expanded(
            child: widget.wallets.length == 0 ? Container(
              alignment: Alignment.center,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SvgPicture.asset(
                    context.assetNoDark(MsximageAsset.assetSvgMsxSpotJuVaultAccountEmpty),
                    width: 56,
                    height: 56,
                  ),
                  Text(context.l10n().market_search_no_results, style: TextStyle(color: context.cvColors().textFirst),)
                ],
              ),
            ) : ListView.builder(
              itemCount: widget.wallets.length,
              itemBuilder: (context, index) {
                final wallet = widget.wallets[index];
                final isSelected = wallet == _currentSelected;

                return ListTile(
                  title: Text(wallet.name),
                  subtitle: Text(wallet.shortAddress),
                  trailing: isSelected
                      ? SvgPicture.asset(
                    context.assetNoDark(MsximageAsset.assetSvgMsxSpotJuWalletSelect),
                    width: 20,
                    height: 20,
                    colorFilter: ColorFilter.mode(
                      context.cvColors().textFirst,
                      BlendMode.srcIn,
                    ),
                  )
                      : null,
                  onTap: () {
                    setState(() {
                      _currentSelected = wallet;
                    });
                  },
                );
              },
            ),
          ),

          // 底部按钮
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 15),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    style: OutlinedButton.styleFrom(
                      backgroundColor: context.cvColors().bgFirst,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      side: BorderSide(color: Color(0xffDEDFE0)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text(
                      context.l10n().cancel,
                      style: TextStyle(
                        color: context.cvColors().textFirst,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop(_currentSelected); // 返回选中的钱包
                    },
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      backgroundColor: context.cvColors().bgInversePrimary,
                    ),
                    child: Text(
                      context.l10n().confirm,
                      style: TextStyle(
                        color: context.cvColors().textInverseMain,
                      ),
                    ),
                  ),
                ),
                SafeArea(child: Container(height: 60,))
              ],
            ),
          ),
        ],
      ),
    );
  }
}