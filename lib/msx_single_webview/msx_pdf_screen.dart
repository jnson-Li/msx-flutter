import 'package:flutter_cached_pdfview/flutter_cached_pdfview.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

class MSXPdfScreen extends StatelessWidget {
  const MSXPdfScreen({super.key, required this.pdfPath, required this.title});

  final String pdfPath;
  final String title;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: title,
      ),
      body: const PDF().fromUrl(pdfPath, placeholder: (process) {
        return Center(
          child: SizedBox(
            width: 30,
            height: 30,
            child: CircularProgressIndicator(
              strokeWidth: 2.0,
              color: context.cvColors().main,
            ),
          ),
        );
      }),
    );
  }
}
