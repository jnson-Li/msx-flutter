import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

class MSXRankingListShimmer extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          const SizedBox(
            height: 10,
          ),
          shimmerItem(context),
          const SizedBox(
            height: 30,
          ),
          shimmerItem(context),
          const SizedBox(
            height: 30,
          ),
          shimmerItem(context),
          const SizedBox(
            height: 30,
          ),
          shimmerItem(context),
          const SizedBox(
            height: 30,
          ),
          shimmerItem(context),
          const SizedBox(
            height: 30,
          ),
          shimmerItem(context),
          const SizedBox(
            height: 30,
          ),
          shimmerItem(context),
          const SizedBox(
            height: 30,
          ),
          shimmerItem(context),
        ],
      ),
    );
  }

  Widget shimmerItem(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Container(
          height: 28,
          child: Text('*****', style: context.cvColors().textFirst.s16W500),
        ).intoShimmer(context, bgColor: context.cvColors().bgSecondTwo),
        Row(
          children: [
            Container(
              height: 28,
              child: Text(
                '*****',
                maxLines: 1,
                textAlign: TextAlign.end,
                style: context.cvColors().textFirst.s16W500,
              ),
            ).intoShimmer(context, bgColor: context.cvColors().bgSecondTwo),
            const SizedBox(width: 16),
            Container(
              width: 74,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
              child: Text(
                '*****',
                maxLines: 1,
                style: context.cvColors().textFirst.s16W500,
              ),
            ).intoShimmer(context, bgColor: context.cvColors().bgSecondTwo),
          ],
        ),
      ],
    );
  }
}
