import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXPaymentChannelPlaceholder extends StatefulWidget {
  const MSXPaymentChannelPlaceholder({super.key, this.padding});

  final EdgeInsets? padding;

  @override
  State<StatefulWidget> createState() {
    return MSX_ThirdPayPlaceHold();
  }
}

class MSX_ThirdPayPlaceHold extends State<MSXPaymentChannelPlaceholder> {
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(
          height: 35,
        ),
        Padding(
          padding: widget.padding ?? const EdgeInsets.only(left: 20, right: 20),
          child: const Text('You pay').intoShimmer(context),
        ),
        const SizedBox(
          height: 10,
        ),
        Padding(
          padding: widget.padding ?? const EdgeInsets.only(left: 20, right: 20),
          child: Container(
            height: 48,
            color: context.cvColors().bgThird,
          ).intoShimmer(context),
        ),
        const SizedBox(
          height: 16,
        ),
        Padding(
          padding: widget.padding ?? const EdgeInsets.only(left: 20, right: 20),
          child: const Text('You pay').intoShimmer(context),
        ),
        const SizedBox(
          height: 10,
        ),
        Padding(
          padding: widget.padding ?? const EdgeInsets.only(left: 20, right: 20),
          child: Container(
            height: 48,
            color: context.cvColors().bgThird,
          ).intoShimmer(context),
        ),
        const SizedBox(
          height: 16,
        ),
        Padding(
          padding: widget.padding ?? const EdgeInsets.only(left: 20, right: 20),
          child: const Text('You pay').intoShimmer(context),
        ),
        const SizedBox(
          height: 10,
        ),
        Padding(
          padding: widget.padding ?? const EdgeInsets.only(left: 20, right: 20),
          child: Container(
            height: 48,
            color: context.cvColors().bgThird,
          ).intoShimmer(context),
        ),
      ],
    );
  }
}
