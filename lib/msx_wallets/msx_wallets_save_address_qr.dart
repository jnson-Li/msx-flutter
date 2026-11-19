import 'package:msx/msx_untils/msx_share_util.dart';
import 'dart:typed_data';

import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_untils/msx_social_image_share.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:widgets_to_image/widgets_to_image.dart';
import 'package:msx/msx_widgets/msx_share_bottom_action_widget.dart';

/// 充值页保存地址图片：保留充值页面，在底部弹窗内预览和分享海报。
Future<void> showMSXWalletsSaveAddressQr(
  BuildContext context, {
  required String coin,
  required String name,
  required String chain,
  required String memo,
  required String address,
  required String coinUrl,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: context.cvColors().bgMask,
    builder: (_) => MSXWalletsSaveAddressQr(
      coin: coin,
      name: name,
      chain: chain,
      memo: memo,
      address: address,
      coinUrl: coinUrl,
    ),
  );
}

/// 充值地址分享弹窗内容：标题、可滚动海报及固定底部分享栏。
/// 仅通过 [showMSXWalletsSaveAddressQr] 展示，由底部弹窗提供 Material 环境。
class MSXWalletsSaveAddressQr extends StatefulWidget {
  const MSXWalletsSaveAddressQr({
    super.key,
    required this.coin,
    required this.name,
    required this.chain,
    required this.memo,
    required this.address,
    required this.coinUrl,
    this.moreImageCapture,
    this.moreImageShare,
  });

  /// 当前页面的币种展示名，保留 AAPL.M 等名称及其大小写。
  final String coin;
  final String name;
  final String chain;
  final String memo;
  final String address;
  final String coinUrl;

  static const posterKey = Key('recharge_share_poster');
  static const copyKey = Key('recharge_share_copy');
  static const saveKey = Key('recharge_share_save');
  static const xKey = Key('recharge_share_x');
  static const telegramKey = Key('recharge_share_telegram');
  static const moreKey = Key('recharge_share_more');

  /// 系统分享截图依赖；默认截取当前海报，测试可隔离渲染引擎。
  final Future<Uint8List?> Function()? moreImageCapture;

  /// 系统分享依赖；默认使用原生分享面板，测试可校验提交参数。
  final MSXSystemImageShare? moreImageShare;

  @override
  State<StatefulWidget> createState() {
    return _MSXWalletsSaveAddressQrState();
  }
}

class _MSXWalletsSaveAddressQrState extends State<MSXWalletsSaveAddressQr> {
  final WidgetsToImageController _controller = WidgetsToImageController();
  bool _busy = false;

  static const _qrQuietZone = Color(0xFFFFFFFF);

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 顶部指示条与分享标题固定；小屏或带 Memo 时仅滚动海报，底部动作始终可见。
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height -
            MediaQuery.of(context).padding.top - 24,
      ),
      decoration: BoxDecoration(
        color: colors.layerModel,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 8, bottom: 20),
                width: 33,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.borderDefault,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              child: Text(
                context.l10n().share,
                style: colors.textFirst.s18W500,
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: WidgetsToImage(
                  controller: _controller,
                  child: _buildPoster(context, colors),
                ),
              ),
            ),
            const SizedBox(height: 32),
            _buildShareBar(context),
          ],
        ),
      ),
    );
  }

  /// 保存到相册的海报：wordmark + 标题 + 二维码 + 网络/地址 + 充值提示。
  Widget _buildPoster(BuildContext context, MSXColors colors) {
    return Container(
      key: MSXWalletsSaveAddressQr.posterKey,
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
      decoration: BoxDecoration(
        // 海报与弹层共用主题色，并用细边框区分保存区域。
        color: colors.layerModel,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.borderDefault),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: SvgPicture.asset(
              ImagesLogoAsset.assetSvgMsxUserAppLogoName,
              width: 66,
              height: 24,
              fit: BoxFit.contain,
              colorFilter: ColorFilter.mode(colors.textFirst, BlendMode.srcIn),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 44,
            child: Center(
              child: Text(
                '${context.l10n().wallet_recharge} ${widget.coin}',
                textAlign: TextAlign.center,
                style: colors.textFirst.s18W500.copyWith(height: 1.3),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(child: _buildQrPlate()),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
            child: Column(
              children: [
                _infoRow(
                  colors,
                  context.l10n().network,
                  widget.chain,
                ),
                if (widget.memo.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _infoRow(
                    colors,
                    context.l10n().wallet_upload_memo,
                    widget.memo,
                  ),
                ],
                const SizedBox(height: 12),
                _infoRow(
                  colors,
                  context.l10n().address,
                  widget.address,
                  valueMaxLines: 2,
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    // 设计稿 bg/card：light #F7F8FA、dark #2B2E33
                    color: colors.layerCard,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: SvgPicture.asset(
                          ImagesIconAsset.assetSvgCircleFilledInfo,
                          width: 16,
                          height: 16,
                          colorFilter: ColorFilter.mode(
                            colors.textFirst,
                            BlendMode.srcIn,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Text(
                            context.l10n().recharge_tips,
                            style:
                                colors.textFirst.s12W400.copyWith(height: 1.3),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 白底静区 + 黑码，避免 dark 下黑模块和深色背景糊在一起。
  Widget _buildQrPlate() {
    return Container(
      padding: const EdgeInsets.all(8),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: _qrQuietZone,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEBEDF1), width: 1),
      ),
      child: QrImageView(
        data: widget.address,
        size: 160,
        padding: EdgeInsets.zero,
        backgroundColor: _qrQuietZone,
        eyeStyle: const QrEyeStyle(
          color: Colors.black,
          eyeShape: QrEyeShape.square,
        ),
        dataModuleStyle: const QrDataModuleStyle(
          color: Colors.black,
          dataModuleShape: QrDataModuleShape.square,
        ),
      ),
    );
  }

  Widget _infoRow(
    MSXColors colors,
    String label,
    String value, {
    int valueMaxLines = 1,
  }) {
    return Row(
      crossAxisAlignment: valueMaxLines > 1
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        Text(
          label,
          style: colors.textSecond.s14W400.copyWith(height: 1.3),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: valueMaxLines,
            overflow: TextOverflow.ellipsis,
            style: colors.textFirst.s14W400.copyWith(height: 1.3),
          ),
        ),
      ],
    );
  }

  /// 与其他分享弹窗共用五个浅灰圆形动作，复制仅写入当前充值地址。
  Widget _buildShareBar(BuildContext context) {
    return MSXShareBottomActionWidget(
      padding: const EdgeInsets.only(top: 8, bottom: 24),
      actions: [
        MSXShareActionItem.telegram(
          key: MSXWalletsSaveAddressQr.telegramKey,
          enabled: !_busy,
          onTap: () => _onShare(MSXSocialShareApp.telegram),
        ),
        MSXShareActionItem.x(
          key: MSXWalletsSaveAddressQr.xKey,
          enabled: !_busy,
          onTap: () => _onShare(MSXSocialShareApp.x),
        ),
        MSXShareActionItem.copy(
          key: MSXWalletsSaveAddressQr.copyKey,
          enabled: !_busy,
          onTap: () => MSXHostAppRepository()
              .copyShareText(context, widget.address),
        ),
        MSXShareActionItem.save(
          key: MSXWalletsSaveAddressQr.saveKey,
          enabled: !_busy,
          onTap: _onSave,
        ),
        MSXShareActionItem.more(
          key: MSXWalletsSaveAddressQr.moreKey,
          enabled: !_busy,
          onTap: () => _onShare(null),
        ),
      ],
    );
  }

  Future<void> _onSave() async {
    final bytes = await _capturePoster();
    if (bytes == null || !mounted) {
      return;
    }
    MSXLoading.show();
    try {
      final ok = await MSXHostAppRepository()
          .hostAppInfoApi
          .downloadImg(uint8ListTob64(bytes));
      if (!mounted) {
        return;
      }
      XCMToast.success(
        ok == true
            ? context.l10n().share_save_success
            : context.l10n().share_save_fail,
      );
      if (ok == true) {
        Navigator.of(context).maybePop();
      }
    } finally {
      MSXLoading.dismiss();
    }
  }

  Future<void> _onShare(MSXSocialShareApp? app) async {
    final bytes = await (app == null && widget.moreImageCapture != null
        ? widget.moreImageCapture!()
        : _capturePoster());
    if (bytes == null || !mounted) {
      return;
    }
    final shareContext = context;
    if (!shareContext.mounted) return;
    // 地址海报的“更多”附带当前充值地址；直达社交 App 的动作保持原样。
    final shareFuture = app == null
        ? (widget.moreImageShare ?? MSXShareHelper.shareImageBytes)(
            context: shareContext, bytes: bytes, text: widget.address)
        : MSXSocialImageShare.shareImageBytes(
            context: shareContext, bytes: bytes, app: app);
    final ok = await shareFuture;
    if (ok && mounted) {
      Navigator.of(context).maybePop();
    }
  }

  Future<Uint8List?> _capturePoster() async {
    if (_busy) {
      return null;
    }
    setState(() => _busy = true);
    try {
      return await _controller.capture();
    } catch (e) {
      logger.e(e.toString());
      if (mounted) {
        XCMToast.error(context.l10n().share_save_fail);
      }
      return null;
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }
}
