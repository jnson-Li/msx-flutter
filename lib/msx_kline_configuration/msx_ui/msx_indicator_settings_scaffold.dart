import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

class MSXIndicatorSettingsScaffold extends StatelessWidget {
  const MSXIndicatorSettingsScaffold({
    super.key,
    required this.title,
    required this.body,
    required this.onReset,
    required this.onSave,
    this.header,
  });

  final String title;
  final Widget body;
  final Widget? header;
  final VoidCallback onReset;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Scaffold(
      appBar: MSXJCAppBar(
        title: title,
        actions: [
          InkWell(
            onTap: onReset,
            child: Text(
              context.l10n().reset,
              style: context.h3().copyWith(color: colors.main),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (header != null) header!,
            Expanded(child: body),
            InkWell(
              onTap: () {
                onSave();
                context.popHybrid();
              },
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.main,
                  borderRadius: BorderRadius.circular(24),
                ),
                width: double.infinity,
                height: 48,
                child: Text(
                  context.l10n().confirm,
                  style: context.h3().copyWith(
                        color: colors.textWhite,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
