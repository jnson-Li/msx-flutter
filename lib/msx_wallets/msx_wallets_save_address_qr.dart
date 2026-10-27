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

/// 充值「保存图片」独立页：海报 + 底部分享栏，对齐 Figma `MSX · 保存地址图片`。
class MSXWalletsSaveAddressQr extends StatefulWidget {
  const MSXWalletsSaveAddressQr({
    super.key,
    required this.coin,
    required this.name,
    required this.chain,
    required this.memo,
    required this.address,
    required this.coinUrl,
  });

  final String coin;
  final String name;
  final String chain;
  final String memo;
  final String address;
  final String coinUrl;

  static const posterKey = Key('recharge_share_poster');
  static const saveKey = Key('recharge_share_save');
  static const xKey = Key('recharge_share_x');
  static const telegramKey = Key('recharge_share_telegram');
  static const moreKey = Key('recharge_share_more');

  @override
  State<StatefulWidget> createState() {
    return _MSXWalletsSaveAddressQrState();
  }
}

class _MSXWalletsSaveAddressQrState extends State<MSXWalletsSaveAddressQr> {
  final WidgetsToImageController _controller = WidgetsToImageController();
  bool _busy = false;

  static const _telegramBlue = Color(0xFF2AABEE);
  static const _brandBlack = Color(0xFF0D0E0F);
  static const _qrQuietZone = Color(0xFFFFFFFF);

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 独立全屏页：蒙层底上居中海报，底部固定分享栏。
    // 海报区吃顶部安全区；底栏背景铺到屏幕底部，避免 Home Indicator 露出蒙层。
    return Scaffold(
      backgroundColor: colors.bgMask,
      body: Column(
        children: [
          Expanded(
            child: SafeArea(
              bottom: false,
              child: Align(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: WidgetsToImage(
                    controller: _controller,
                    child: _buildPoster(context, colors),
                  ),
                ),
              ),
            ),
          ),
          _buildShareBar(context, colors),
        ],
      ),
    );
  }

  /// 保存到相册的海报：wordmark + 标题 + 二维码 + 网络/地址 + 充值提示。
  Widget _buildPoster(BuildContext context, MSXColors colors) {
    final coin = widget.coin.toUpperCase();
    return Container(
      key: MSXWalletsSaveAddressQr.posterKey,
      width: 358,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
      decoration: BoxDecoration(
        // 与底栏共用弹层色：dark 为 gray14/#222429，light 为白。
        color: colors.layerModel,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: SvgPicture.asset(
              ImagesLogoAsset.assetSvgBlackWordmark,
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
                '${context.l10n().wallet_recharge} $coin',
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

  /// 底部分享栏：对齐 ActionSheet，面板色铺满底部，SafeArea 只垫内容。
  Widget _buildShareBar(BuildContext context, MSXColors colors) {
    return SizedBox(
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.layerModel,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 6),
              Container(
                width: 31,
                height: 3,
                decoration: BoxDecoration(
                  color: colors.bgInput,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 20),
                child: Row(
                  children: [
                    _shareAction(
                      key: MSXWalletsSaveAddressQr.saveKey,
                      background: colors.main,
                      icon: ImagesIconAsset.assetSvgArrowLineDown,
                      iconColor: _brandBlack,
                      label: context.l10n().poster_save_image,
                      onTap: _onSave,
                    ),
                    _shareAction(
                      key: MSXWalletsSaveAddressQr.xKey,
                      background: _brandBlack,
                      icon: ImagesMediaAsset.assetSvgX,
                      iconColor: Colors.white,
                      label: 'X',
                      onTap: () => _onShare(MSXSocialShareApp.x),
                    ),
                    _shareAction(
                      key: MSXWalletsSaveAddressQr.telegramKey,
                      background: _telegramBlue,
                      icon: ImagesMediaAsset.assetSvgTelegram,
                      iconColor: Colors.white,
                      label: context.l10n().c2c_telegram,
                      onTap: () => _onShare(MSXSocialShareApp.telegram),
                    ),
                    _shareAction(
                      key: MSXWalletsSaveAddressQr.moreKey,
                      background: _brandBlack,
                      icon: ImagesIconAsset.assetSvgEllipsis,
                      iconColor: Colors.white,
                      label: context.l10n().more,
                      onTap: () => _onShare(null),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _shareAction({
    Key? key,
    required Color background,
    required String icon,
    required Color iconColor,
    required String label,
    required VoidCallback onTap,
  }) {
    final colors = context.cvColors();
    return Expanded(
      child: InkWell(
        key: key,
        onTap: _busy ? null : onTap,
        child: Column(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: background,
                shape: BoxShape.circle,
              ),
              child: SvgPicture.asset(
                icon,
                width: 24,
                height: 24,
                colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              textAlign: TextAlign.center,
              style: colors.textFirst.s12W400.copyWith(height: 1.3),
            ),
          ],
        ),
      ),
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
    final bytes = await _capturePoster();
    if (bytes == null || !mounted) {
      return;
    }
    final ok = await MSXSocialImageShare.shareImageBytes(
      context: context,
      bytes: bytes,
      app: app,
    );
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
