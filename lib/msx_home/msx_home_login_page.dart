import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXHomeLoginPage extends StatelessWidget {
  const MSXHomeLoginPage({
    super.key,
    required this.isSuccress,
    this.qrKey,
    this.privateKey,
    this.clientDeviceName,
    this.clientIp,
    this.clientIpAddr,
  });

  final bool isSuccress;

  final String? qrKey;
  final String? privateKey;

  final String? clientDeviceName;
  final String? clientIp;
  final String? clientIpAddr;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().tfa_qr_login_tip),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: isSuccress
              ? Stack(
                  children: [
                    Column(
                      children: [
                        _mainTipColumn(context),
                        const SizedBox(height: 50),
                        _clientColumn(context),
                      ],
                    ),
                    Positioned(
                        bottom: MediaQuery.of(context).padding.bottom + 50,
                        left: 0,
                        right: 0,
                        child: Column(
                          children: [
                            InkWell(
                              onTap: () {
                                _qrLogin(context, scanStatus: '3');
                              },
                              child: Container(
                                height: 44,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: context.cvColors().main,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  context.l10n().tfa_qr_gologin,
                                  style: context.h2().copyWith(
                                      color: context.cvColors().textBlack),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            InkWell(
                              onTap: () {
                                _qrLogin(context, scanStatus: '2');
                                context.popHybrid();
                              },
                              child: Container(
                                height: 44,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(5),
                                  border: Border.all(
                                    color: context.cvColors().buttonBorder,
                                  ),
                                ),
                                child: Text(
                                  context.l10n().cancel,
                                  style: context.h2(),
                                ),
                              ),
                            )
                          ],
                        ))
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SvgPicture.asset(
                      width: 48,
                      height: 48,
                      context.assetNoDark(MsximageAsset.assetSvgMsxSecurityResetpwdTip),
                      // colorFilter: ColorFilter.mode(
                      //     context.cvColors().main, BlendMode.srcATop),
                    ),
                    const SizedBox(height: 30),
                    Text(
                      context.l10n().tfa_qr_loginfail,
                      textAlign: TextAlign.center,
                      style: context.display3(),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      context.l10n().tfa_qr_login_err,
                      textAlign: TextAlign.center,
                      style: context.h2().copyWith(
                            color: context.cvColors().textDisable,
                            fontWeight: MSXFontWeightXT.regular,
                          ),
                    ),
                    const SizedBox(height: 160),
                  ],
                ),
        ),
      ),
    );
  }

  void _qrLogin(BuildContext context, {required String scanStatus}) {
    final privKey = privateKey;
    if (qrKey != null && privKey != null) {
      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      sha1Encrypt(text: 'timestamp=$timestamp&qrKey=$qrKey', key: privKey)
          .then((sign) {
        MSXHomeRepository()
            .qrLogin(
            qrKey: qrKey,
            sign: sign,
            scanStatus: scanStatus,
            timestamp: timestamp)
            .then((value) {
          if (scanStatus == '3') {
            XCMToast.success(context.l10n().tfa_qr_login_success);
            context.popHybrid();
          }
        }).onError((error, stackTrace) {
          context.popHybrid();
        });
      }).onError((error, stackTrace) {
        // do somthing
      });
    }
  }

  Widget _mainTipColumn(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 50),
        Image(
          width: 130,
          image: AssetImage(context.asset(MsximageAsset.assetPngMsxHomeScaningLogin,noDark: true)),
          color:context.cvColors().textFirst,
        ),
        const SizedBox(height: 30),
        Text(
          context.l10n().tfa_qr_login,
          textAlign: TextAlign.center,
          style: context.display3(),
        )
      ],
    );
  }

  Widget _clientColumn(BuildContext context) {
    final titles = [
      context.l10n().tfa_qr_ip,
      context.l10n().tfa_qr_addres,
      context.l10n().tfa_qr_device
    ];
    final clientMessage = [clientIp, clientIpAddr, clientDeviceName];

    return Column(
      children: titles.mapIndexed((index, p1) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${p1.toString()}',
                style: context.h3(),
              ),
              Text(
                clientMessage[index] ?? '-',
                style: context.h3(),
              )
            ],
          ),
        );
      }).toList(),
    );
  }


}
