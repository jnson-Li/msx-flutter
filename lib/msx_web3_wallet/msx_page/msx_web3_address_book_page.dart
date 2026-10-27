import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_address_book_controller.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_list_empty_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_edit_one_button_widget.dart';

class MSXWeb3AddressBookPage extends StatefulWidget {
  final bool isFromSend;

  const MSXWeb3AddressBookPage({super.key, required this.isFromSend});

  @override
  State<MSXWeb3AddressBookPage> createState() => MSX_Web3AddressBookPageState();
}

class MSX_Web3AddressBookPageState
    extends MSXWalletBaseState<MSXWeb3AddressBookPage, MSXWeb3AddressBookController> {

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(
      title: context.l10n().address_book,
      actions: [
        InkWell(
          onTap: () {
            context.push(MSXWeb3WalletsRouters.WEB3_ADD_OR_EDIT_ADDRESS,
                extra: {MSXWeb3WalletsRouters.EDIT_ADDRESS_BOOK_KEY : null});
          },
          child: SvgPicture.asset(
            width: 24,
            height: 24,
            context.asset(MsximageAsset.assetSvgMsxWeb3AddAddressBookImg, noDark: true),
            colorFilter: ColorFilter.mode(
              context.cvColors().textFirst,
              BlendMode.srcIn,
            ),
          ),
        ),
      ],
    );
  }

  Widget? buildBottomNavigationBar(BuildContext context) {
    return MSXEditOneButtonWidget(
      btnTxt: context.l10n().add_now,
      onClickCallback: () {
        context.push(MSXWeb3WalletsRouters.WEB3_ADD_OR_EDIT_ADDRESS,
            extra: {MSXWeb3WalletsRouters.EDIT_ADDRESS_BOOK_KEY : null});
      },
    );

  }


  @override
  void onReady(){
    super.onReady();
    controller.getAddressBookList();
  }

  @override
  Widget buildBody(BuildContext context) {
    return Obx((){
      return controller.listItem.isNotEmpty
          ? ListView.builder(
          itemCount: controller.listItem.length,
          itemBuilder: (context, index) {
            return item(context, index);
          })
          : Center(
        child: MSXCommonListEmptyWidget(
          emptyTitle: context.l10n().no_address_available,
          emptyContent: context.l10n().add_address_tips,
        ),
      );
    }) ;
  }

  Widget item(BuildContext context, int index) {
    return InkWell(
      onTap: () {
        if (widget.isFromSend) {
          context.popHybrid(controller.listItem[index]);
          return;
        }
        context.push(MSXWeb3WalletsRouters.WEB3_ADD_OR_EDIT_ADDRESS,
            extra: {MSXWeb3WalletsRouters.EDIT_ADDRESS_BOOK_KEY : controller.listItem[index]});
      },
      child: Column(
        children: [
          Container(
              padding: const EdgeInsets.only(left: 20, right: 20, top: 12, bottom: 12),
              child: Row(
                children: [
                  Image.asset(
                    controller.listItem[index].chainInfo.icon,
                    width: 32,
                    height: 32,
                  ),
                  const SizedBox(
                    width: 12,
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        controller.listItem[index].name,
                        style: context.font16().copyWith(
                          fontWeight: MSXFontWeightXT.medium,
                        ),
                      ),
                      Text(
                        "${MSXCommonUtils.formatLongString(controller.listItem[index].address)}",
                        style: context.font12().copyWith(
                          color: context.cvColors().textThird,
                          fontWeight: MSXFontWeightXT.regular,
                        ),
                      )
                    ],
                  ),
                ],
              ),
          ),
          Container(
            height: 0.5,
            color: context.cvColors().divideSecondLine,
          )
        ],
      )


    );
  }

  @override
  MSXWeb3AddressBookController createController() {
    return MSXWeb3AddressBookController();
  }
}
