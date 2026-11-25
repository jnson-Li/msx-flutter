import 'package:msx/msx_common/msx_common_export.dart';

class MSXOnChainTradeRightTitle extends StatelessWidget {
  const MSXOnChainTradeRightTitle({
    super.key,
    required this.quoteCurrency,
    required this.baseCurrency,
  });

  final String quoteCurrency;
  final String baseCurrency;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.only(left: MSXUIConstants.px_6, bottom: 10, right: 0),
      child: Row(
        children: [
          Text('${context.l10n().price}\n($quoteCurrency)',
              style: context
                  .font12()
                  .copyWith(color: context.cvColors().textSecond)),
          Expanded(
              child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${context.l10n().count}\n($baseCurrency)',
                  textAlign: TextAlign.end,
                  style: context.font12().copyWith(
                      color: context.cvColors().textSecond)),
            ],
          ),
          )
        ],
      ),
    );
  }
}
