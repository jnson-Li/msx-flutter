import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_dao/msx_user_dao_extension.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_user/user_entity.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_widget_ext.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_new_account_page.dart';
import 'package:msx/msx_common/msx_common_export.dart';

class MSXMnemonicListWidget extends StatefulWidget {
  const MSXMnemonicListWidget({super.key, required this.confirmCallback, required this.list});

  final Function(UserEntity) confirmCallback;
  final List<UserEntity> list;

  @override
  State<MSXMnemonicListWidget> createState() => MSX_MnemonicListWidgetState();
}

class MSX_MnemonicListWidgetState extends State<MSXMnemonicListWidget> {
  late String selectedUserId;
  MSXWeb3NewAccountPageController? controller = Get.find<MSXWeb3NewAccountPageController>();

  @override
  void initState() {
    selectedUserId = controller?.selectedItem.value?.userId ?? widget.list.first.userId;
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
        child: SingleChildScrollView(
            child: Container(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        children: [
          Center(
            child: SizedBox(
              height: 16.0,
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
              ),
            ),
          ),
          const SizedBox(
            height: 12,
          ),
          Text(
            context.l10n().choice_mnemonic,
            style: context.font17().medium().copyWith(color: context.cvColors().textFirst),
          ),
          const SizedBox(
            height: 12,
          ),
          buildList()
        ],
      ),
    )));
  }

  Widget buildList() {
    List<Widget> children = [];
    for (int i = 0; i < widget.list.length; i++) {
      var data = widget.list[i];
      var item = Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          mainAxisSize: MainAxisSize.max,
          children: [
            Text(data.displayName(context),
                style: context.font14().medium().copyWith(
                      color: context.cvColors().textFirst,
                    )),
            Visibility(
                visible: data.userId == selectedUserId,
                child: SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxWalletsWeb3CheckImg, noDark: true),
                    width: 20,
                    height: 20,
                    colorFilter: ColorFilter.mode(context.cvColors().iconFillColor, BlendMode.srcIn))),
          ],
        ),
      ).onTap(() {
        widget.confirmCallback.call(data);
        context.pop();
      });
      children.add(item);
    }

    return Container(
      margin: const EdgeInsets.only(top: 20),
      width: double.infinity,
      child: Column(
        mainAxisSize: MainAxisSize.max,
        children: children,
      ),
    );
  }

  @override
  void dispose() {
    super.dispose();
  }
}
