import 'package:dartx/dartx.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_wallet_home_tab_wallet_controller.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

class MSXWeb3SettingPage extends StatefulWidget {
  const MSXWeb3SettingPage({
    super.key,
  });

  @override
  State<MSXWeb3SettingPage> createState() => MSX_Web3SettingPageState();
}

class MSXWeb3SettingPageController extends MSXBaseController {
  BuildContext context;
  MSXWeb3SettingPageController(this.context);

  /// 点击列表行
  void onTapListRow({
    required MSXWeb3SettingRowType type,
  }) {
    switch (type) {
      case MSXWeb3SettingRowType.account:
        var controller = Get.find<MSXWalletHomeTabWalletController>();
        context.push(MSXWeb3WalletsRouters.WEB3_ALL_ACCOUNT, extra: {
          MSXWeb3WalletsRouters.TOTAL_ASSET: controller.newTotalAsset.value,
          MSXWeb3WalletsRouters.ASSET_UNI: controller.uni.value,
          MSXWeb3WalletsRouters.EACH_WALLET_ASSET: controller.newEachWalletAssetMap
        });
        break;
      case MSXWeb3SettingRowType.security:
        context.push(MSXWeb3WalletsRouters.WEB3_SECURITY);
        break;
      case MSXWeb3SettingRowType.addressBook:
        context.push(MSXWeb3WalletsRouters.WEB3_ADDRESS_BOOK,extra: {MSXWeb3WalletsRouters.IS_FROM_SEND : false});
        break;
    }
  }
}

class MSX_Web3SettingPageState
    extends MSXWalletBaseState<MSXWeb3SettingPage, MSXWeb3SettingPageController> {
  @override
  void onInit() {}

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(title: context.l10n().web3_wallet_settings);
  }

  @override
  Widget buildBody(BuildContext context) {
    return Column(
      children: [
        _listWidget(),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _listWidget() {
    var list = MSXWeb3SettingRowType.values.toList();
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: list.length,
      itemBuilder: (context, index) {
        final type = list[index];
        final iconPath = type.getIconPath();
        final title = type.getTitle(context);
        String value = '';
        return InkWell(
          onTap: () {
            controller.onTapListRow(type: type);
          },
          child: _rowWidget(context,
              iconPath: iconPath, title: title, value: value),
        );
      },
    );
  }

  Widget _rowWidget(
    BuildContext context, {
    required String iconPath,
    required String title,
    String? value,
  }) {
    return SizedBox(
      height: 64,
      child: Row(
        children: [
          const SizedBox(width: MSXUIConstants.px_20),
          SvgPicture.asset(context.asset(iconPath),
              width: 24, height: 24),
          const SizedBox(width: 10),
          Text(
            title,
            style: context.font14().copyWith(fontWeight: FontWeight.w500),
          ),
          const Spacer(),
          if (value.isNotNullOrEmpty)
            Text(
              '$value',
              style: context
                  .font13()
                  .copyWith(color: context.cvColors().textSecond),
            ),
          const SizedBox(width: 12),
          SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxUserArrowRight, noDark: true),
              colorFilter: ColorFilter.mode(
                  context.cvColors().textThird, BlendMode.srcATop)),
          const SizedBox(width: MSXUIConstants.px_20),
        ],
      ),
    );
  }

  @override
  MSXWeb3SettingPageController createController() {
    return MSXWeb3SettingPageController(context);
  }
}

enum MSXWeb3SettingRowType {
  // 账户管理
  account,
  //安全验证
  security,
  //地址簿
  addressBook;

  String getTitle(BuildContext context) {
    switch (this) {
      case MSXWeb3SettingRowType.account:
        return context.l10n().web3_settings_account;
      case MSXWeb3SettingRowType.security:
        return context.l10n().web3_settings_security;
      case MSXWeb3SettingRowType.addressBook:
        return context.l10n().address_book;
    }
  }

  String getIconPath() {
    switch (this) {
      case MSXWeb3SettingRowType.account:
        return MsximageAsset.assetSvgMsxWeb3SettingAccount;
      case MSXWeb3SettingRowType.security:
        return MsximageAsset.assetSvgMsxWeb3SettingSecurity;
      case MSXWeb3SettingRowType.addressBook:
        return MsximageAsset.assetSvgMsxWeb3SettingAddress;
    }
  }
}
