import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:url_launcher/url_launcher.dart';

const _assets = 'assets/images/xcard/application';

/// 个人中心的 X Card 产品介绍及外部申请入口。
class MSXXCardApplicationPage extends StatelessWidget {
  const MSXXCardApplicationPage({super.key, this.openLink = launchUrl});

  final Future<bool> Function(Uri uri, {required LaunchMode mode}) openLink;

  static final _application = Uri.https(
    'docs.google.com',
    '/forms/d/e/1FAIpQLSfebs3XJUZ0kspDUS3I2SKYAQp2VOVpQwCNmsxK_CK0C18Sxg/viewform',
  );
  static final _email = Uri(scheme: 'mailto', path: 'yuki@msx.com');
  static final _telegram = Uri.https('t.me', '/MSXYUKIXCARD');

  Future<void> _launch(BuildContext context, Uri uri) async {
    bool opened;
    try {
      opened = await openLink(uri, mode: LaunchMode.externalApplication);
    } on Exception {
      // 系统可能没有对应的应用，统一提示用户检查设备配置。
      opened = false;
    }
    if (opened || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text(context.l10n().xcard_application_open_failed)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final colors = context.cvColors();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final theme = isDark ? 'dark' : 'light';

    _InfoCard feature(String title, String description, String icon) {
      return _InfoCard(
        title: title,
        description: description,
        leading: SvgPicture.asset(
          '$_assets/${theme}_$icon.svg',
          excludeFromSemantics: true,
        ),
      );
    }

    _InfoCard credential(String title, String description, _Badge badge) {
      return _InfoCard(
        title: title,
        description: description,
        trailing: _BadgeArtwork(badge: badge, isDark: isDark),
      );
    }

    final metrics = [
      _MetricCard(value: '0%', label: l10n.xcard_application_top_up_fee),
      _MetricCard(value: '0%', label: l10n.xcard_application_card_fee),
      _MetricCard(value: r'$0', label: l10n.xcard_application_annual_fee),
      _MetricCard(value: r'$1M+', label: l10n.xcard_application_monthly_limit),
      _MetricCard(
          value: 'Pre-IPO', label: l10n.xcard_application_exclusive_perks),
      _MetricCard(
        value: l10n.xcard_application_channels,
        label: l10n.xcard_application_channels_desc,
      ),
    ];

    // 产品内容独立滚动，底栏占用自己的布局空间，正文末尾不会被遮盖。
    return Scaffold(
      backgroundColor: colors.bgFirst,
      appBar: MSXJCAppBar(title: l10n.xcard_application_title, isDark: isDark),
      body: SafeArea(
        top: false,
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 4),
          children: [
            _HeroSection(onApply: () => _launch(context, _application)),
            _Section(
              title: l10n.xcard_application_features,
              description: l10n.xcard_application_features_desc,
              topPadding: 32,
              children: [
                feature(l10n.xcard_application_spend,
                    l10n.xcard_application_spend_desc, 'wallet'),
                feature(l10n.xcard_application_transfer,
                    l10n.xcard_application_transfer_desc, 'transfer'),
                feature(l10n.xcard_application_withdraw,
                    l10n.xcard_application_withdraw_desc, 'bank'),
                feature(l10n.xcard_application_invest,
                    l10n.xcard_application_invest_desc, 'invest'),
              ],
            ),
            _Section(
              title: l10n.xcard_application_advantages,
              description: l10n.xcard_application_advantages_desc,
              children: [
                for (var i = 0; i < metrics.length; i += 2)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: metrics[i]),
                      const SizedBox(width: 12),
                      Expanded(child: metrics[i + 1]),
                    ],
                  ),
              ],
            ),
            _Section(
              title: l10n.xcard_application_compliance,
              description: l10n.xcard_application_compliance_desc,
              children: [
                credential(l10n.xcard_application_msb,
                    l10n.xcard_application_msb_desc, _Badge.msb),
                credential(l10n.xcard_application_mtl,
                    l10n.xcard_application_mtl_desc, _Badge.mtl),
                credential(l10n.xcard_application_mso,
                    l10n.xcard_application_mso_desc, _Badge.mso),
                credential(l10n.xcard_application_pci,
                    l10n.xcard_application_pci_desc, _Badge.pci),
                credential(
                    l10n.xcard_application_visa_provider,
                    l10n.xcard_application_visa_provider_desc,
                    _Badge.visaProvider),
                credential(
                    l10n.xcard_application_visa_payment,
                    l10n.xcard_application_visa_payment_desc,
                    _Badge.visaPayment),
              ],
            ),
            _Section(
              title: l10n.xcard_application_partners,
              description: l10n.xcard_application_partners_desc,
              children: [
                _InfoCard(
                  title: l10n.xcard_application_partner_start,
                  description: l10n.xcard_application_partner_start_desc,
                ),
                _InfoCard(
                  title: l10n.xcard_application_partner_earn,
                  description: l10n.xcard_application_partner_earn_desc,
                ),
                _InfoCard(
                  title: l10n.xcard_application_partner_growth,
                  description: l10n.xcard_application_partner_growth_desc,
                ),
                _InfoCard(
                  title: l10n.xcard_application_partner_rewards,
                  description: l10n.xcard_application_partner_rewards_desc,
                ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: ColoredBox(
        color: colors.bgFirst,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              key: const Key('xcard_application_footer'),
              children: [
                Expanded(
                  child: MSXGeneralButton(
                    label: l10n.xcard_application_email,
                    style: MSXGeneralButtonStyle.secondary,
                    size: MSXGeneralButtonSize.s40,
                    labelFontSize: 16,
                    expanded: true,
                    onTap: () => _launch(context, _email),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: MSXGeneralButton(
                    label: l10n.xcard_application_telegram,
                    size: MSXGeneralButtonSize.s40,
                    expanded: true,
                    onTap: () => _launch(context, _telegram),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroSection extends StatelessWidget {
  const _HeroSection({required this.onApply});

  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final colors = context.cvColors();
    final tags = [
      l10n.xcard_application_tag_spend,
      l10n.xcard_application_tag_transfer,
      l10n.xcard_application_tag_withdraw,
      l10n.xcard_application_tag_invest,
    ];

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final heroAsset = isDark ? 'dark_hero.webp' : 'light_hero.webp';

    // Figma 3× 首图已含裁切和渐变，按设计尺寸缩小显示以保留卡面细节。
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = constraints.maxWidth / 390;
        return Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 376 * scale,
              child: Image.asset(
                '$_assets/$heroAsset',
                fit: BoxFit.fill,
                filterQuality: FilterQuality.high,
                excludeFromSemantics: true,
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20, 288 * scale, 20, 0),
              child: Column(
                children: [
                  Text(
                    l10n.xcard_application_headline,
                    textAlign: TextAlign.center,
                    style: colors.textFirst.s40W600.copyWith(height: 1.3),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.xcard_application_subtitle,
                    textAlign: TextAlign.center,
                    style: colors.textSecond.s14W400.copyWith(height: 1.3),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      for (var index = 0; index < tags.length; index++)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (index != 0) ...[
                              Container(
                                width: 1,
                                height: 12,
                                color: colors.textSecond,
                              ),
                              const SizedBox(width: 12),
                            ],
                            Text(tags[index], style: colors.textSecond.s14W400),
                          ],
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  MSXGeneralButton(
                    label: l10n.xcard_application_apply,
                    style: MSXGeneralButtonStyle.brand,
                    size: MSXGeneralButtonSize.s56,
                    labelFontSize: 18,
                    expanded: true,
                    onTap: onApply,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.description,
    required this.children,
    this.topPadding = 20,
  });

  final String title;
  final String description;
  final List<Widget> children;
  final double topPadding;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();

    // 各业务区块共用标题、说明和卡片间距，文案可随语言和屏宽换行。
    return Padding(
      padding: EdgeInsets.fromLTRB(16, topPadding, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: colors.textFirst.s24W600.copyWith(height: 1.3),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            textAlign: TextAlign.center,
            style: colors.textSecond.s14W400.copyWith(height: 1.3),
          ),
          const SizedBox(height: 24),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: children,
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.title,
    required this.description,
    this.leading,
    this.trailing,
  });

  final String title;
  final String description;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();

    // 功能图标居左、资质图居右，文案根据剩余宽度自然换行。
    return _CardSurface(
      child: Row(
        spacing: 16,
        children: [
          if (leading != null) leading!,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Text(title,
                    style: colors.textFirst.s16W600.copyWith(height: 1.3)),
                Text(
                  description,
                  style: colors.textSecond.s14W400.copyWith(height: 1.3),
                ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();

    // 116 为设计稿的最小高度，放大字体时允许卡片随文字增高。
    return _CardSurface(
      minHeight: 116,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 8,
        children: [
          Text(
            value,
            textAlign: TextAlign.center,
            style: colors.textBrand.s28W600.copyWith(height: 1.3),
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            style: colors.textSecond.s14W400.copyWith(height: 1.3),
          ),
        ],
      ),
    );
  }
}

class _CardSurface extends StatelessWidget {
  const _CardSurface({required this.child, this.minHeight = 0});

  final Widget child;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minHeight: minHeight),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cvColors().bgCommonQuaternary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }
}

// 认证插画在 Figma 中由图片、底部阴影以及少量独立细节图层构成。
enum _Badge {
  msb(
    'msb',
    'msb',
    6.52,
    9.06,
    -0.66,
    1,
    Rect.fromLTWH(8.66, 72.1, 93.8, 49.18),
    lightShadow: Rect.fromLTWH(8.66, 71.67, 93.36, 49.16),
  ),
  mtl(
    'mtl',
    'mtl',
    11.96,
    12.32,
    1.09,
    332 / 288,
    Rect.fromLTWH(4.72, 70.79, 102.12, 49.18),
    darkCrop: Rect.fromLTWH(-0.1355, -0.2778, 1.247, 1.4375),
  ),
  mso(
    'mso',
    'mso',
    2.9,
    10.87,
    1.97,
    1045 / 1144,
    Rect.fromLTWH(5.16, 70.79, 100.81, 49.18),
    lightShadow: Rect.fromLTWH(5.16, 75.16, 100.81, 49.18),
  ),
  pci(
    'pci',
    'pci',
    18.84,
    13.41,
    0.22,
    1004 / 852,
    Rect.fromLTWH(0.79, 71.67, 108.23, 49.16),
    lightShadow: Rect.fromLTWH(4.72, 70.79, 102.12, 49.18),
    darkCrop: Rect.fromLTWH(-0.1763, -0.2946, 1.249, 1.4718),
  ),
  visaProvider(
    'visa_provider',
    'mso',
    7.61,
    11.59,
    0.22,
    937 / 895,
    Rect.fromLTWH(5.16, 70.79, 100.81, 49.18),
    darkCrop: Rect.fromLTWH(-2.1096, -2.438, 4.1688, 3.4918),
  ),
  visaPayment(
    'visa_payment',
    'mso',
    19.57,
    10.87,
    -0.22,
    1218 / 1104,
    Rect.fromLTWH(5.16, 70.35, 100.81, 49.18),
    darkCrop: Rect.fromLTWH(-0.0123, -0.0553, 1.0296, 1.1359),
  );

  const _Badge(
    this.asset,
    this.shadow,
    this.top,
    this.bottom,
    this.offset,
    this.aspect,
    this.shadowRect, {
    this.lightShadow,
    this.darkCrop,
  });

  final String asset;
  final String shadow;
  final double top;
  final double bottom;
  final double offset;
  final double aspect;
  final Rect shadowRect;
  final Rect? lightShadow;
  final Rect? darkCrop;
}

class _BadgeArtwork extends StatelessWidget {
  const _BadgeArtwork({required this.badge, required this.isDark});

  final _Badge badge;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    const width = 112.0;
    const height = 120.75;
    final theme = isDark ? 'dark' : 'light';
    final top = height * badge.top / 100;
    final artworkHeight = height - top - height * badge.bottom / 100;
    final artworkWidth = artworkHeight * badge.aspect;
    final shadow =
        isDark ? badge.shadowRect : badge.lightShadow ?? badge.shadowRect;
    final shadowAsset = !isDark && badge == _Badge.pci ? 'mtl' : badge.shadow;
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);

    // 阴影和插画按设计稿相对位置叠放，局部裁切仅应用在有独立裁切框的图层。
    return ExcludeSemantics(
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          children: [
            Positioned.fromRect(
              rect: shadow,
              child: Image.asset(
                '$_assets/${theme}_${shadowAsset}_shadow.png',
                fit: BoxFit.fill,
              ),
            ),
            Positioned(
              left: (width - artworkWidth) / 2 + badge.offset,
              top: top,
              width: artworkWidth,
              height: artworkHeight,
              child: _image(artworkWidth, artworkHeight, pixelRatio),
            ),
            if (badge == _Badge.msb) ...[
              Positioned(
                left: 67.4,
                top: 68.25,
                child: SvgPicture.asset('$_assets/${theme}_msb_detail.svg'),
              ),
              Positioned(
                left: 67.5,
                top: 68.8,
                width: 3,
                height: 3,
                child: Transform.rotate(
                  angle: 0.224,
                  child: Image.asset('$_assets/${theme}_msb_logo.png',
                      cacheWidth: 12),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _image(double width, double height, double pixelRatio) {
    final asset = '$_assets/${isDark ? 'dark' : 'light'}_${badge.asset}.png';
    final crop = isDark ? badge.darkCrop : null;
    final decodeWidth = (width * (crop?.width ?? 1) * pixelRatio).ceil();
    if (crop == null) {
      return Image.asset(asset, fit: BoxFit.fill, cacheWidth: decodeWidth);
    }
    return ClipRect(
      child: Stack(
        children: [
          Positioned(
            left: crop.left * width,
            top: crop.top * height,
            width: crop.width * width,
            height: crop.height * height,
            child:
                Image.asset(asset, fit: BoxFit.fill, cacheWidth: decodeWidth),
          ),
        ],
      ),
    );
  }
}
