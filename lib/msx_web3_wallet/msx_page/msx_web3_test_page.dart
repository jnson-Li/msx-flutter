import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_dapp_page.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/webview/dapp_webview_page.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:get/get.dart';

class MSXWeb3TestPage extends StatefulWidget {
  const MSXWeb3TestPage({super.key});

  @override
  State<MSXWeb3TestPage> createState() => MSX_Web3TestPageState();
}

class MSXWeb3TestController extends MSXBaseController {
  final RxString console = "".obs;

  @override
  void init() {}
}

class MSX_Web3TestPageState extends MSXBaseState<MSXWeb3TestPage, MSXWeb3TestController> {
  onInit() async {}

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(
      title: "web3Test",
      titleWidget: null,
      actions: [InkWell(onTap: _toDAppPage, child: Text("add wallet"))],
    );
  }

  MSXWeb3TestController? createController() => MSXWeb3TestController();

  _toDAppPage() async {
    await _addWallet();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const MSXWeb3DappPage()),
    );
  }

  _addWallet() async {
    await MSXWeb3AccountService.ins.addUser(true, "123456");

    var user = await MSXWeb3AccountService.ins.getUserId();

    try {
      var mnemonic = await MSXWeb3AccountService.ins.getMnemonic(pwd: "123456", userId: user);
      controller.console.value += "\n\n${mnemonic.toString()}";
    } catch (err) {}

    var priKey = await MSXWeb3AccountService.ins.getPrivateKey(pwd: "123456", userId: user);

    // controller.console.value += "\n\n${success.toString()}";
    controller.console.value += "\n\n${user.toString()}";

    controller.console.value += "\n\n${priKey.toString()}";

    await MSXWeb3AccountService.ins.changePassword(oldPwd: "123456", newPwd: "654321");

    try {
      var mnemonic1 = await MSXWeb3AccountService.ins.getMnemonic(pwd: "654321", userId: user);
      controller.console.value += "\n\n${mnemonic1.toString()}";
    } catch (err) {}

    var priKey1 = await MSXWeb3AccountService.ins.getPrivateKey(pwd: "654321", userId: user);

    controller.console.value += "\n\n${priKey1.toString()}";

    // var tx = await WalletCoreApi().ethSignTransaction(
    //     privateKey: wallet.privateKey,
    //     chainId: "210000",
    //     toAddress: "0xD7a153e4276669D18E988B86F999bC6878aEe244",
    //     gasLimit: "100000000",
    //     nonce: "0",
    //     gasPrice: "1200000000");
    // tx = "0x$tx";

    // web3Evm.getGasPrice("JU").then((res) {
    //   controller.console.value += "\n\n${res.toString()}";
    // });
    //
    // web3Evm.estimateGas("JU", {
    //   "from": "0xD7a153e4276669D18E988B86F999bC6878aEe244",
    //   "to": "0xD7a153e4276669D18E988B86F999bC6878aEe244"
    // }).then((res) {
    //   controller.console.value += "\n\n${res.toString()}";
    // });
    //
    // web3Evm.getNonce("JU", "0xD7a153e4276669D18E988B86F999bC6878aEe244").then((res) {
    //   controller.console.value += "\n\n${res.toString()}";
    // });
    // web3Evm.getBalance("JU", "0xD7a153e4276669D18E988B86F999bC6878aEe244").then((res) {
    //   controller.console.value += "\n\n${res.toString()}";
    // });
    // web3Evm
    //     .getTokenBalance(
    //         "JU", "0x1519D0A96b1bba55817debc5E676e590177b0C9b", "0x2c67A8Ee92C5dD55b1D133631a32451e123Be1d3")
    //     .then((res) {
    //   controller.console.value += "\n\n${res.toString()}";
    // });
    // web3Evm.getERC20Info("JU", "0x80077F108Dd73B709C43A1a13F0EEF25e48f7D0e").then((res) {
    //   controller.console.value += "\n\n${res.toString()}";
    // }).catchError((err) {
    //   controller.console.value += "\n\n${err.toString()}";
    // });

    // web3Evm.sendSignedTransaction("JU", tx).then((res) {
    //   controller.console.value += "\n\n${res.toString()}";
    // });
  }

  @override
  Widget buildBody(BuildContext context) {
    return Obx(
      () => Column(
        children: [
          Text(
            "${controller.console.value}",
            style: TextStyle(
              fontSize: 16,
              color: context.cvColors().textFirst,
              fontFamily: "Switzer",
              fontWeight: MSXFontWeightXT.w700,
            ),
          )
        ],
      ),
    );
  }
}
