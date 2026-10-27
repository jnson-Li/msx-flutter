import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:reown_walletkit/reown_walletkit.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_connected_dapp_controller.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_wallet_connect_service.dart';

import 'package:msx/msx_web3_wallet/msx_util/msx_round_img_utils.dart';

import 'package:msx/msx_web3_wallet/msx_widget/msx_edit_one_button_widget.dart';

class MSXWeb3ConnectedDappPage extends StatefulWidget {
  const MSXWeb3ConnectedDappPage();

  @override
  State<MSXWeb3ConnectedDappPage> createState() => MSX_Web3ConnectedDappPageState();
}

class MSX_Web3ConnectedDappPageState extends MSXWalletBaseState<MSXWeb3ConnectedDappPage,
    MSXWeb3ConnectedDappController> {

  bool _isLoading = true;

  Future<void> _ensureWalletKitReady() async {
    try {
      // Show loading while checking
      setState(() => _isLoading = true);
      if (MSXWalletConnectService.ins.reownWalletKit == null ||
          MSXWalletConnectService.ins.isWalletConnectInitialized == false) {
        await MSXWalletConnectService.ins.initializeWalletConnectService();
      }

      await controller.getAllSessions();
    } catch (e, s) {
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(
      onWillPop: (){
        context.popUntil(MSXWeb3WalletsRouters.web3WalletHome);
        return false;
      },
      title: context.l10n().connected_dapp,
      actions: [
        InkWell(
          onTap: () {
            context.push(MSXWeb3WalletsRouters.WEB3_QR_PAGE);
          },
          child: SvgPicture.asset(
            context.asset(MsximageAsset.assetSvgMsxWeb3ScanQrImg, noDark: true),
            colorFilter: ColorFilter.mode(
              context.cvColors().textFirst,
              BlendMode.srcIn,
            ),
            height: 20,
            width: 20,
          ),
        )
      ],
    );
  }

  @override
  void initState() {
    super.initState();
    _ensureWalletKitReady();
    MSXWalletConnectService.ins.reownWalletKit?.onSessionDelete.subscribe(_onSessionDelete);
    MSXWalletConnectService.ins.reownWalletKit?.onSessionExpire.subscribe(_onSessionDelete);
  }


  @override
  void onReady() {
    super.onReady();
  }

  @override
  void dispose() {
    super.dispose();
  }

  void _onSessionDelete(dynamic args) {
    String? deletedTopic;

    if (args is SessionDelete) {
      deletedTopic = args.topic;
    } else if (args is Map) {
      deletedTopic = args['topic'] as String?;
    }

    if (deletedTopic != null) {
      controller.sessions.removeWhere((s) => s.topic == deletedTopic);
      controller.sessionWalletNames.remove(deletedTopic);
    }
  }

  Widget? buildBottomNavigationBar(BuildContext context) {
    return MSXEditOneButtonWidget(
      btnTxt: context.l10n().disconnect_all_connection,
      onClickCallback: () async {
        controller.disconnectAllPairingsAndSessions();
      },
      isEnable: true,
      btnBgColor: const Color(0xffEF4444),
      additionalSpace: 30,
    );
  }

  @override
  Widget buildBody(BuildContext context) {
    controller.getAllSessions();
    if (_isLoading) {
      MSXLoading.show();
      return const SizedBox.shrink();
    } else {
      MSXLoading.dismiss();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Obx(() {
        // Reactive access to sessions list
        final sessions = controller.sessions;

        if (sessions.isEmpty) {
          return Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.only(top: 120),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SvgPicture.asset(
                    width: 100,
                    height: 100,
                    context.asset(MsximageAsset.assetSvgMsxWalletsWeb3EmptyList,
                        noDark: true),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    context.l10n().empty_dapp_connection_list,
                    style: context
                        .font17()
                        .copyWith(fontWeight: MSXUIConstants.fontWeight500),
                  ),
                  const SizedBox(height: 20),
                  GestureDetector(
                    onTap: () {
                      context.push(MSXWeb3WalletsRouters.WEB3_QR_PAGE);
                    },
                    child: Container(
                      height: 45,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: context.cvColors().bgInversePrimary,
                        borderRadius: BorderRadius.circular(60),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SvgPicture.asset(
                            context.asset(MsximageAsset.assetSvgMsxWeb3ScanQrImg,
                                noDark: true),
                            colorFilter: ColorFilter.mode(
                              context.cvColors().textInverseMain,
                              BlendMode.srcIn,
                            ),
                            height: 18,
                            width: 18,
                          ),
                          const SizedBox(width: 10),
                          AutoSizeText(
                            context.l10n().scan_code_to_connect,
                            minFontSize: 15,
                            style: context.font17().copyWith(
                                color: context.cvColors().textInverseMain,
                                fontWeight: MSXUIConstants.fontWeight500),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        // List of connected sessions
        return ListView.builder(
          itemCount: sessions.length,
          shrinkWrap: true,
          itemBuilder: (context, index) {
            final sessionData = sessions[index];
            final iconUrl = (sessionData.peer.metadata.icons.isNotEmpty &&
                    isValidUrl(sessionData.peer.metadata.icons.first))
                ? sessionData.peer.metadata.icons.first
                : null;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Container(
                height: 100,
                width: double.infinity,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xffEAEAED))),
                child: ListTile(
                  leading: iconUrl != null
                      ? MSXRoundedNetworkImage(
                          context: context,
                          imageUrl: iconUrl,
                          width: 50,
                          height: 50,
                          placeholder: SvgPicture.asset(
                            width: 50,
                            height: 50,
                            context.asset(MsximageAsset.assetSvgMsxWeb3IcWalletConnect,
                                noDark: true),
                          ),
                        )
                      : SvgPicture.asset(
                          width: 50,
                          height: 50,
                          context.asset(MsximageAsset.assetSvgMsxWeb3IcWalletConnect,
                              noDark: true),
                        ),
                  trailing: InkWell(
                    onTap: () async {
                      await controller
                          .disconnectPairingAndSessions(sessionData.topic);
                    },
                    child: Container(
                      height: 35,
                      width: 68,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          color: const Color(0xffEF4444).withOpacity(0.12),
                          borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: AutoSizeText(
                          context.l10n().disconnect_dapp,
                          maxLines: 1,
                          minFontSize: 12,
                          style: context.font14().copyWith(
                              fontWeight: MSXUIConstants.fontWeight500,
                              color: const Color(0xffEF4444)),
                        ),
                      ),
                    ),
                  ),
                  title: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        fit: FlexFit.loose,
                        child: Text(
                          sessionData.peer.metadata.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.font17().copyWith(
                                fontWeight: MSXUIConstants.fontWeight500,
                              ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Obx(() {
                        final walletName =
                            controller.sessionWalletNames[sessionData.topic] ??
                                "--";
                        return Container(
                          width: MediaQuery.of(context).size.width*0.16,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                              color: const Color(0xffF7F7FA),
                              borderRadius: BorderRadius.circular(4)),
                          child: Text(
                            walletName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.font13().copyWith(
                                fontWeight: MSXUIConstants.fontWeight500,
                                color: const Color(0xff8E8E92)),
                          ),
                        );
                      }),
                    ],
                  ),
                  subtitle: Text(
                    sessionData.peer.metadata.url,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.font13().copyWith(
                        fontWeight: FontWeight.w500, color: const Color(0xff8E8E92)),
                  ),
                ),
              ),
            );
          },
        );
      }),
    );
  }

  bool isValidUrl(String url) {
    try {
      final uri = Uri.parse(url);
      return uri.hasScheme && (uri.isAbsolute);
    } catch (_) {
      return false;
    }
  }

  @override
  MSXWeb3ConnectedDappController createController() {
    return MSXWeb3ConnectedDappController();
  }
}
