import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';

/// Scans an address and hands nonempty results to the withdrawal form.
class MSXWithdrawAddressScanButton extends StatelessWidget {
  const MSXWithdrawAddressScanButton({super.key, required this.onAddress});

  final Future<void> Function(String address) onAddress;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        FocusManager.instance.primaryFocus?.unfocus();
        try {
          final result =
              await context.push<Object>(MSXRouterManifest.scanQrPage);
          if (!context.mounted || result is! String || result.trim().isEmpty) {
            return;
          }
          await onAddress(result);
        } catch (error) {
          debugPrint('[WithdrawScan] request failed: ${error.runtimeType}');
        }
      },
      child: context.walletScanCodeImg(),
    );
  }
}
