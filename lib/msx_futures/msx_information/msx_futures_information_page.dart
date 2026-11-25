import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_futures/msx_information/msx_futures_information_tab_page.dart';

class MSXFuturesInformationPage extends StatelessWidget {
  const MSXFuturesInformationPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: MSXJCAppBar(
          title: context.l10n().futures_information,
        ),
        body: const MSXFuturesInformationTabPage(
          showSelect: false, symbol: "eth_usdt", futuresTypeApi: "future-u",interval:"1m",
        ),
      ),
    );
  }
}