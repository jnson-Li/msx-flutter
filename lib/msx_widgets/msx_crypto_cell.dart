import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

/// 对应设计稿 Status，只决定涨跌胶囊颜色
enum MSXCryptoCellStatus {
  /// -
  down,

  /// +
  up,

  /// Disable
  disabled,
}

/// 间距与图标资源，供渲染与单测共用；业务文案不放在这里
class MSXCryptoCellVisual {
  const MSXCryptoCellVisual();

  static const height = MSXUIConstants.px_60;
  static const horizontalPadding = MSXUIConstants.spacing16;
  static const sectionGap = MSXUIConstants.spacing16;
  static const coinGap = MSXUIConstants.spacing8;
  static const titleGap = MSXUIConstants.spacing4;
  static const pairGap = MSXUIConstants.spacing2;
  static const priceGap = MSXUIConstants.spacing4;
  static const coinSize = MSXUIConstants.px_24;
  static const starSize = MSXUIConstants.px_24;
  static const hotSize = MSXUIConstants.px_16;
  static const tagHeight = MSXUIConstants.px_16;
  static const tagRadius = MSXUIConstants.radius4;
  static const changeWidth = MSXUIConstants.px_76;
  static const changeHeight = MSXUIConstants.px_28;
  static const changeRadius = MSXUIConstants.radius6;
  static const lineHeight = 1.3;

  static const starAsset = 'assets/images/icon/favorite_star.svg';
  static const hotAsset = 'assets/images/icon/hot.svg';
}

/// 币种标题，对应 CryptoCell/Title：整段或 base / quote，可带 Tag / Hot
class MSXCryptoCellTitle extends StatelessWidget {
  const MSXCryptoCellTitle({
    super.key,
    required this.title,
    this.quote,
    this.tag,
    this.hot = false,
    this.textSpanBuilder,
  });

  final String title;
  final String? quote;
  final String? tag;
  final bool hot;

  /// 搜索等场景可定制命中文字，主币和报价币仍保留各自的字号、颜色和布局。
  final InlineSpan Function(String text, TextStyle style)? textSpanBuilder;

  static const rootKey = Key('msx_crypto_cell_title');
  static const pairKey = Key('msx_crypto_cell_title_pair');
  static const quoteKey = Key('msx_crypto_cell_title_quote');
  static const tagKey = Key('msx_crypto_cell_title_tag');
  static const hotKey = Key('msx_crypto_cell_title_hot');

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final hasQuote = quote != null && quote!.isNotEmpty;
    final hasTag = tag != null && tag!.isNotEmpty;

    // 标题区：交易对 + 可选 16 Tag / 16 Hot；父级拉满时仍靠左收缩
    return Align(
      alignment: Alignment.centerLeft,
      child: Row(
        key: MSXCryptoCellTitle.rootKey,
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Flexible(
                  child: Text.rich(
                    textSpanBuilder?.call(title, colors.textFirst.s15W500
                        .copyWith(height: MSXCryptoCellVisual.lineHeight)) ??
                        TextSpan(text: title),
                    key: MSXCryptoCellTitle.pairKey,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: colors.textFirst.s15W500
                        .copyWith(height: MSXCryptoCellVisual.lineHeight),
                  ),
                ),
                if (hasQuote) ...[
                  const SizedBox(width: MSXCryptoCellVisual.pairGap),
                  Text.rich(
                    textSpanBuilder?.call(quote!, colors.textSecond.s13W400
                        .copyWith(height: MSXCryptoCellVisual.lineHeight)) ??
                        TextSpan(text: quote!),
                    key: MSXCryptoCellTitle.quoteKey,
                    style: colors.textSecond.s13W400
                        .copyWith(height: MSXCryptoCellVisual.lineHeight),
                  ),
                ],
              ],
            ),
          ),
          if (hasTag) ...[
            const SizedBox(width: MSXCryptoCellVisual.titleGap),
            Container(
              key: MSXCryptoCellTitle.tagKey,
              height: MSXCryptoCellVisual.tagHeight,
              padding: const EdgeInsets.symmetric(
                horizontal: MSXUIConstants.px_4,
              ),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.bgGray,
                borderRadius:
                    BorderRadius.circular(MSXCryptoCellVisual.tagRadius),
              ),
              child: Text(
                tag!,
                style: colors.textFirst.s10W400
                    .copyWith(height: MSXCryptoCellVisual.lineHeight),
              ),
            ),
          ],
          if (hot) ...[
            const SizedBox(width: MSXCryptoCellVisual.titleGap),
            SvgPicture.asset(
              MSXCryptoCellVisual.hotAsset,
              key: MSXCryptoCellTitle.hotKey,
              width: MSXCryptoCellVisual.hotSize,
              height: MSXCryptoCellVisual.hotSize,
              fit: BoxFit.contain,
            ),
          ],
        ],
      ),
    );
  }
}

/// 右侧价格，对应 CryptoCell/Price；传入 [subPrice] 时多一行计价
class MSXCryptoCellPrice extends StatelessWidget {
  const MSXCryptoCellPrice({
    super.key,
    required this.price,
    this.subPrice,
  });

  final String price;
  final String? subPrice;

  static const rootKey = Key('msx_crypto_cell_price');
  static const valueKey = Key('msx_crypto_cell_price_value');
  static const subKey = Key('msx_crypto_cell_price_sub');

  bool get _showSubPrice => subPrice != null && subPrice!.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Align(
      alignment: Alignment.centerRight,
      child: SizedBox(
        key: MSXCryptoCellPrice.rootKey,
        height: MSXCryptoCellVisual.height,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              price,
              key: MSXCryptoCellPrice.valueKey,
              textAlign: TextAlign.right,
              style: colors.textFirst.s15W500
                  .copyWith(height: MSXCryptoCellVisual.lineHeight),
            ),
            if (_showSubPrice) ...[
              const SizedBox(height: MSXCryptoCellVisual.priceGap),
              Text(
                subPrice!,
                key: MSXCryptoCellPrice.subKey,
                textAlign: TextAlign.right,
                style: colors.textSecond.s12W400
                    .copyWith(height: MSXCryptoCellVisual.lineHeight),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 设计系统 CryptoCell，还原 Figma 币种单元格
///
/// 标题、名称、价格、涨跌和币种图均由调用方传入，组件不提供占位数据。
/// 热区为整行；Star 为独立 24 图标，点击必须传入 [onStarTap]。
class MSXCryptoCell extends StatefulWidget {
  const MSXCryptoCell({
    super.key,
    required this.title,
    required this.name,
    required this.price,
    required this.change,
    required this.coinAsset,
    this.quote,
    this.subPrice,
    this.tag,
    this.status = MSXCryptoCellStatus.down,
    this.star = false,
    this.click = false,
    this.hot = false,
    this.onTap,
    this.onStarTap,
  }) : assert(!star || onStarTap != null, 'star 为 true 时必须传入 onStarTap');

  /// 交易对主文案，如 BTCUSDT 或 BTC
  final String title;

  /// 交易对报价币，如 /USDT；空则不展示
  final String? quote;

  /// 币种名称，如 Bitcoin
  final String name;

  /// 最新价格
  final String price;

  /// 计价货币价格；空则不展示副行
  final String? subPrice;

  /// 涨跌幅文案
  final String change;

  /// 标题旁 Tag，如 10X
  final String? tag;

  /// 24 币种图资源路径
  final String coinAsset;

  final MSXCryptoCellStatus status;
  final bool star;
  final bool click;
  final bool hot;
  final VoidCallback? onTap;

  /// 收藏星标点击，由调用方传入；[star] 为 true 时必传
  final VoidCallback? onStarTap;

  static const rootKey = Key('msx_crypto_cell');
  static const coinKey = Key('msx_crypto_cell_coin');
  static const nameKey = Key('msx_crypto_cell_name');
  static const changeKey = Key('msx_crypto_cell_change');
  static const starKey = Key('msx_crypto_cell_star');

  @override
  State<MSXCryptoCell> createState() => _MSXCryptoCellState();
}

class _MSXCryptoCellState extends State<MSXCryptoCell> {
  bool _pressed = false;

  bool get _highlighted => widget.click || _pressed;

  void _setPressed(bool value) {
    if (!mounted || _pressed == value) {
      return;
    }
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();

    // 整行 60：左币种+价格，右涨跌，可选收藏星；Click / 按压缩 cellClick。
    // heightFactor 让行高跟随 60，避免被 Scaffold 等父级纵向拉满。
    return Align(
      alignment: Alignment.centerLeft,
      heightFactor: 1,
      child: Container(
        key: MSXCryptoCell.rootKey,
        width: double.infinity,
        height: MSXCryptoCellVisual.height,
        color: _highlighted ? colors.cellClick : Colors.transparent,
        padding: const EdgeInsets.symmetric(
          horizontal: MSXCryptoCellVisual.horizontalPadding,
        ),
        child: Row(
          children: [
            Expanded(child: _mainTapArea(colors)),
            if (widget.star) ...[
              const SizedBox(width: MSXCryptoCellVisual.sectionGap),
              _star(colors),
            ],
          ],
        ),
      ),
    );
  }

  /// 整行热区不含星标，避免收藏点击被行点击吞掉
  Widget _mainTapArea(MSXColors colors) {
    Widget content = Row(
      children: [
        Expanded(child: _left(colors)),
        const SizedBox(width: MSXCryptoCellVisual.sectionGap),
        _changeBadge(colors),
      ],
    );
    if (widget.onTap == null) {
      return content;
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: widget.onTap,
      child: content,
    );
  }

  /// 左侧：24 币种 + 标题/名称，右侧价格；中间间距 8
  Widget _left(MSXColors colors) {
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              _coinImage(),
              const SizedBox(width: MSXCryptoCellVisual.coinGap),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MSXCryptoCellTitle(
                      title: widget.title,
                      quote: widget.quote,
                      tag: widget.tag,
                      hot: widget.hot,
                    ),
                    Text(
                      widget.name,
                      key: MSXCryptoCell.nameKey,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: colors.textSecond.s12W400
                          .copyWith(height: MSXCryptoCellVisual.lineHeight),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: MSXCryptoCellVisual.coinGap),
        MSXCryptoCellPrice(
          price: widget.price,
          subPrice: widget.subPrice,
        ),
      ],
    );
  }

  Widget _coinImage() {
    final asset = widget.coinAsset;
    final image = asset.endsWith('.svg')
        ? SvgPicture.asset(
            asset,
            width: MSXCryptoCellVisual.coinSize,
            height: MSXCryptoCellVisual.coinSize,
            fit: BoxFit.contain,
          )
        : Image.asset(
            asset,
            width: MSXCryptoCellVisual.coinSize,
            height: MSXCryptoCellVisual.coinSize,
            fit: BoxFit.cover,
          );
    return ClipOval(
      key: MSXCryptoCell.coinKey,
      child: SizedBox(
        width: MSXCryptoCellVisual.coinSize,
        height: MSXCryptoCellVisual.coinSize,
        child: image,
      ),
    );
  }

  Widget _changeBadge(MSXColors colors) {
    // Disable 只灰涨跌胶囊，标题与价格保持原色
    Color background;
    switch (widget.status) {
      case MSXCryptoCellStatus.up:
        background = colors.tradeBuy;
        break;
      case MSXCryptoCellStatus.disabled:
        background = colors.textDisable;
        break;
      case MSXCryptoCellStatus.down:
        background = colors.tradeSell;
        break;
    }
    return Container(
      key: MSXCryptoCell.changeKey,
      width: MSXCryptoCellVisual.changeWidth,
      height: MSXCryptoCellVisual.changeHeight,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(MSXCryptoCellVisual.changeRadius),
      ),
      child: Text(
        widget.change,
        style: colors.colorWhite.s14W500
            .copyWith(height: MSXCryptoCellVisual.lineHeight),
      ),
    );
  }

  Widget _star(MSXColors colors) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onStarTap,
      child: SvgPicture.asset(
        MSXCryptoCellVisual.starAsset,
        key: MSXCryptoCell.starKey,
        width: MSXCryptoCellVisual.starSize,
        height: MSXCryptoCellVisual.starSize,
        fit: BoxFit.contain,
        theme: SvgTheme(currentColor: colors.textThird),
      ),
    );
  }
}
