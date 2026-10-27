import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/generated/jc_assets.dart';

typedef RechargeAccountChangeCallBack = Function(String account);

Future showAccountChange(BuildContext context, String currentAccount,
    RechargeAccountChangeCallBack callBack) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
      builder: (context) {
        return MSXShowAccountChangeDialog(
          currentAccount: currentAccount,
          callBack: callBack,
        );
      });
}

// ignore: must_be_immutable
class MSXShowAccountChangeDialog extends StatefulWidget {
  MSXShowAccountChangeDialog(
      {super.key, required this.currentAccount, this.callBack});
  RechargeAccountChangeCallBack? callBack;
  String currentAccount;
  @override
  State<StatefulWidget> createState() {
    return MSX_ShowAccountChangeDialog();
  }
}

class MSX_ShowAccountChangeDialog extends State<MSXShowAccountChangeDialog> {
  @override
  Widget build(BuildContext context) {
    var screenHight = MediaQuery.of(context).size.height;

    return Container(
      height: screenHight * 0.3,
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: context.cvColors().bgFirst),
      child: Column(
        children: [
          Padding(
            padding:
                const EdgeInsets.only(left: 16, top: 20, right: 16, bottom: 20),
            child: Row(
              children: [
                Expanded(
                    child: Text(
                  context.l10n().recharge_change_account,
                  style: context.h2(),
                )),
                InkWell(
                  onTap: () {
                    Navigator.of(context).pop();
                  },
                  child: Image.asset(
                      width: 20,
                      height: 20,
                      context.asset(MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
                )
              ],
            ),
          ),
          Expanded(
              child: ListView(
            children: getApplyList(),
          )),
        ],
      ),
    );
  }

  List<Widget> getApplyList() {
    List<Widget> list = []; 
    List<String> titles = [context.l10n().wallet_crypto_spot_account, context.l10n().wallet_crypto_contract_account];
    List<String> types = ['SPOT', 'FUTURES'];
    // list = titles.map((e) => _bulidItemList(e)).toList();
    for (int i = 0; i < titles.length; i++) {
      String item = titles[i];
      list.add(_bulidItemList(item, i, types[i]));
    }

    return list;
  }

  Widget _bulidItemList(String item, int index, String account) {
    return InkWell(
      onTap: () {
        if (widget.callBack != null) {
          widget.callBack!(account);
          Navigator.of(context).pop();
        }
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 5, 16, 5),
        child: Container(
          padding: const EdgeInsets.only(left: 16),
          height: 69,
          decoration: BoxDecoration(
              border: account == widget.currentAccount
                  ? Border.all(width: 1, color: context.cvColors().mainA40)
                  : null,
              borderRadius: BorderRadius.circular(4),
              color: context.cvColors().inputBackground),
          child: Row(
            children: [
              Text(
                item,
                style: context.h2(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
