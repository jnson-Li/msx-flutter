import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'package:msx/msx_common/msx_common_export.dart';

class MSXEventTimeWidget extends StatelessWidget {
  const MSXEventTimeWidget({required this.date, required this.time, super.key});
  final DateTime date;
  final Duration time;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 20,
      child: StreamBuilder<DateTime>(
        stream: Stream.periodic(const Duration(seconds: 1), (i) => DateTime.now()),
        builder: (context, snapshot) {
          final targetTime = date.add(time);
          final difference = targetTime.difference(DateTime.now());

          if (difference.isNegative) {
            return Text('', style: context.cvColors().textInverseMain.s14W400);
          }
          final hours = difference.inHours;
          final minutes = difference.inMinutes.remainder(60);
          final seconds = difference.inSeconds.remainder(60);

          String formatTwoDigits(int n) => n.toString().padLeft(2, '0');

          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildTimeBox(context, formatTwoDigits(hours)),
              const SizedBox(width: 4),
              Text(':', style: context.cvColors().textDisable.s12W500),
              const SizedBox(width: 4),
              _buildTimeBox(context, formatTwoDigits(minutes)),
              const SizedBox(width: 4),
              Text(':', style: context.cvColors().textDisable.s12W500),
              const SizedBox(width: 4),
              _buildTimeBox(context, formatTwoDigits(seconds)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTimeBox(BuildContext context, String timePart) {
    return Container(
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.cvColors().bgInversePrimary,
        borderRadius: BorderRadius.circular(2),
      ),
      child: Text(
        timePart,
        style: context.cvColors().textInverseMain.s12W400,
      ),
    );
  }

}
