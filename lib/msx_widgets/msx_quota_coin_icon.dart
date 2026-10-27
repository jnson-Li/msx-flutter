import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_image.dart';

/// 行情列表币种 icon：24 圆形网络图；无地址或加载失败时用灰色圆 + symbol 首字母。
class MSXQuotaCoinIcon extends StatelessWidget {
  const MSXQuotaCoinIcon({
    super.key,
    required this.logo,
    this.symbol,
    this.size = MSXUIConstants.px_24,
  });

  final String? logo;
  final String? symbol;
  final double size;

  /// 取币种 symbol 的首个可见字符并转大写，作为 logo 兜底文字。
  static String fallbackInitial(String? symbol) {
    final String trimmed = symbol?.trim() ?? '';
    if (trimmed.isEmpty) {
      return '';
    }
    return trimmed[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final String logoUrl = logo ?? '';
    final Widget fallback = _buildLetterFallback(context);
    if (logoUrl.isEmpty) {
      return fallback;
    }
    return SizedBox(
      width: size,
      height: size,
      child: MSXJCNetWorkImage(
        logoUrl,
        isCircle: true,
        fit: BoxFit.cover,
        placeholderWidget: fallback,
      ),
    );
  }

  /// 灰色圆形底 + symbol 首字母，替代默认币种 icon。
  Widget _buildLetterFallback(BuildContext context) {
    final String initial = fallbackInitial(symbol);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.cvColors().bgGray,
        shape: BoxShape.circle,
      ),
      child: initial.isEmpty
          ? null
          : Text(
              initial,
              style: TextStyle(
                color: context.cvColors().textSecond,
                fontSize: size * 0.5,
                fontWeight: FontWeight.w500,
                height: 1,
              ),
            ),
    );
  }
}
