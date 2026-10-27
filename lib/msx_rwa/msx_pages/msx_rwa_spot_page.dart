import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

/// RWA 现货独立页面：接口尚未接通，保持待开放状态，不创建普通现货的交易数据或订阅。
class MSXRwaSpotPage extends StatelessWidget {
  const MSXRwaSpotPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(context.l10n().home_rwa_spot_pending),
    );
  }
}
