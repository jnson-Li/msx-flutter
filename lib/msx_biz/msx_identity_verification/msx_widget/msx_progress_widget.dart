import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXProgressWidget extends StatelessWidget {
  const MSXProgressWidget({super.key, required this.size, this.progress});

  final double size;

  final double? progress;

  @override
  Widget build(BuildContext context) {
    final p = progress;
    return Stack(
      children: [
        SizedBox(
          width: size,
          height: size,
          child: CircularProgressIndicator(
            value: p == null
                ? null
                : p == 1
                    ? null
                    : p,
            color: context.cvColors().main,
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          bottom: 0,
          right: 0,
          child: Center(
            child: Text(
              p != null ? '${(p * 100).toDecimalString(scale: 0)}%' : '',
              style: context.h4().copyWith(
                color: context.cvColors().main,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
