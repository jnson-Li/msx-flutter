import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_env_config.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> showAccountMigrationDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierColor: context.cvColors().maskFirstColor,
    barrierDismissible: true,
    builder: (_) => const _AccountMigrationDialog(),
  );
}

class _AccountMigrationDialog extends StatefulWidget {
  const _AccountMigrationDialog();

  @override
  State<_AccountMigrationDialog> createState() =>
      _AccountMigrationDialogState();
}

class _AccountMigrationDialogState extends State<_AccountMigrationDialog> {
  bool _opening = false;

  // 按点击时的 App 环境选择迁移站点；开发环境沿用测试站点，返回后可重试。
  Future<void> _openMigration() async {
    if (_opening) return;
    setState(() => _opening = true);
    var opened = false;
    try {
      final String host;
      switch (jcEnv) {
        case MSXEnv.develop:
        case MSXEnv.test:
          host = 'wwwtest.test9529.xyz';
          break;
        case MSXEnv.pre:
          host = 'testv2.test9529.xyz';
          break;
        case MSXEnv.prd:
          host = 'msx.com';
          break;
      }
      opened = await launchUrl(
        Uri.https(host, '/login'),
        mode: LaunchMode.externalApplication,
      );
    } catch (error) {
      logger.w('Account migration link launch failed: ${error.runtimeType}');
    } finally {
      if (mounted) {
        setState(() => _opening = false);
        if (!opened) XCMToast.error(context.l10n().set_failed);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    // 标题、插图和迁移说明按设计垂直排列，小屏或大字号时可滚动查看按钮。
    return Dialog(
      backgroundColor: colors.layerModel,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: SizedBox(
        width: 312,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.auth_migration_title,
                textAlign: TextAlign.center,
                style: colors.textFirst.s18W500.copyWith(height: 1.3),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 200,
                child: Center(
                  child: Image.asset(
                    ImagesStatusAsset.assetPngAccountMigration,
                    width: 170,
                    height: 146,
                    fit: BoxFit.fill,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.auth_migration_description,
                style: colors.textFirst.s14W400.copyWith(height: 1.3),
              ),
              const SizedBox(height: 32),
              MSXCommonButton(
                l10n.auth_migrate_now,
                btnStyle: MSXCommonButtonStyle.black,
                enableBackgroundColor: colors.btnPrimary,
                enableTextColor: colors.btnTextPrimary,
                borderRadius: 20,
                height: 40,
                textSize: 14,
                enable: !_opening,
                onTap: _openMigration,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
