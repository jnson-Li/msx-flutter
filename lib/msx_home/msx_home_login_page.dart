import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_widgets/msx_loading.dart';

/// 扫码登录签名函数，默认使用 [sha1Encrypt]，测试中可替换
typedef MSXQrLoginSigner = Future<String> Function({
  required String text,
  required String key,
});

/// 扫码登录状态上报请求，默认调用 [MSXHomeRequest.qrLogin]，测试中可替换
typedef MSXQrLoginRequest = Future<MSXQrLoginClient?> Function({
  required String qrKey,
  required String sign,
  required String scanStatus,
  required String timestamp,
});

/// 扫码登录接口：确认登录
const String _scanStatusConfirm = '3';

/// 扫码登录接口：取消登录
const String _scanStatusCancel = '2';

class MSXHomeLoginPage extends StatefulWidget {
  const MSXHomeLoginPage({
    super.key,
    required this.isSuccress,
    this.qrKey,
    this.privateKey,
    this.clientDeviceName,
    this.clientIp,
    this.clientIpAddr,
    this.qrLoginRequest,
    this.signer,
  });

  final bool isSuccress;

  final String? qrKey;
  final String? privateKey;

  final String? clientDeviceName;
  final String? clientIp;
  final String? clientIpAddr;

  /// 扫码登录状态上报请求，未传入时使用 [MSXHomeRepository] 的默认实现
  final MSXQrLoginRequest? qrLoginRequest;

  /// 签名函数，未传入时使用默认 [sha1Encrypt]
  final MSXQrLoginSigner? signer;

  @override
  State<MSXHomeLoginPage> createState() => _MSXHomeLoginPageState();
}

class _MSXHomeLoginPageState extends State<MSXHomeLoginPage> {
  late final MSXQrLoginRequest _qrLoginRequest;

  late final MSXQrLoginSigner _signer;

  @override
  void initState() {
    super.initState();
    // 在挂载时确定依赖，避免页面关闭后异步回调再访问 widget
    _qrLoginRequest = widget.qrLoginRequest ?? _defaultQrLoginRequest;
    _signer = widget.signer ?? sha1Encrypt;
  }

  static Future<MSXQrLoginClient?> _defaultQrLoginRequest({
    required String qrKey,
    required String sign,
    required String scanStatus,
    required String timestamp,
  }) {
    return MSXHomeRepository().qrLogin(
      qrKey: qrKey,
      sign: sign,
      scanStatus: scanStatus,
      timestamp: timestamp,
    );
  }

  /// 确认登录请求进行中标记。
  /// 全局 Loading 允许点击穿透，必须靠该标记拦截重复确认和请求中的取消操作。
  bool _confirming = false;

  String? get qrKey => widget.qrKey;
  String? get privateKey => widget.privateKey;
  String? get clientDeviceName => widget.clientDeviceName;
  String? get clientIp => widget.clientIp;
  String? get clientIpAddr => widget.clientIpAddr;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().tfa_qr_login_tip),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: widget.isSuccress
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
                              onTap: _confirmLogin,
                              child: Container(
                                height: 40,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: context.cvColors().bgInversePrimary,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  context.l10n().tfa_qr_gologin,
                                  style: context.cvColors().textInverseMain.s15W500,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            InkWell(
                              onTap: _cancelLogin,
                              child: Container(
                                height: 40,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  color: context.cvColors().btnSoft,
                                ),
                                child: Text(
                                  context.l10n().cancel,
                                  style: context.cvColors().textFirst.s15W500,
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
                      style: context.cvColors().textFirst.s24W700,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      context.l10n().tfa_qr_login_err,
                      textAlign: TextAlign.center,
                      style: context.cvColors().textDisable.s14W400,
                    ),
                    const SizedBox(height: 160),
                  ],
                ),
        ),
      ),
    );
  }

  /// 确认登录：签名后以确认状态调用扫码登录接口。
  /// 请求期间展示 Loading 并通过 [_confirming] 防止重复提交；
  /// 签名或接口失败都提示错误并关闭页面，避免用户停留在无反馈的状态。
  Future<void> _confirmLogin() async {
    final key = qrKey;
    final privKey = privateKey;
    if (_confirming || key == null || privKey == null) return;
    _confirming = true;
    MSXLoading.show(dismissOnTap: false);
    var success = false;
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final sign =
          await _signer(text: 'timestamp=$timestamp&qrKey=$key', key: privKey);
      await _qrLoginRequest(
        qrKey: key,
        sign: sign,
        scanStatus: _scanStatusConfirm,
        timestamp: timestamp,
      );
      success = true;
    } catch (error) {
      // 仅记录异常类型，不输出签名、私钥等敏感信息
      logger.w('扫码登录确认失败: ${error.runtimeType}');
    } finally {
      MSXLoading.dismiss();
      _confirming = false;
    }
    // 请求返回时页面可能已被用户关闭，先校验挂载状态再使用 context
    if (!mounted) return;
    if (success) {
      XCMToast.success(context.l10n().tfa_qr_login_success);
    } else {
      XCMToast.error(context.l10n().tfa_qr_login_err);
    }
    context.popHybrid();
  }

  /// 取消登录：通知服务端取消本次扫码后立即关闭页面，接口结果不影响页面关闭。
  /// 确认登录进行中时忽略取消，避免请求结果与页面状态不一致。
  void _cancelLogin() {
    if (_confirming) return;
    final key = qrKey;
    final privKey = privateKey;
    if (key != null && privKey != null) {
      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      _signer(text: 'timestamp=$timestamp&qrKey=$key', key: privKey)
          .then((sign) => _qrLoginRequest(
                qrKey: key,
                sign: sign,
                scanStatus: _scanStatusCancel,
                timestamp: timestamp,
              ))
          .catchError((Object error) {
        logger.w('扫码登录取消通知失败: ${error.runtimeType}');
        return null;
      });
    }
    context.popHybrid();
  }


  Widget _mainTipColumn(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 50),
        SvgPicture.asset(
          context.asset(MsximageAsset.assetSvgMsxHomeScaningLogin),
          width: 80,
          height: 80,
          colorFilter: ColorFilter.mode(
              context.cvColors().textFirst, BlendMode.srcIn),
        ),
        const SizedBox(height: 30),
        Text(
          context.l10n().tfa_qr_login,
          textAlign: TextAlign.center,
          style: context.cvColors().textFirst.s24W700,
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
        return SizedBox(
          height: 40,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                p1.toString(),
                style: context.cvColors().textSecond.s14W400,
              ),
              Text(
                clientMessage[index] ?? '-',
                style: context.cvColors().textFirst.s14W500,
              )
            ],
          ),
        );
      }).toList(),
    );
  }


}
