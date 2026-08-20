import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';

import 'package:msx/generated/jc_assets.dart';

/// 钱包类型枚举
enum MSXWalletType {
  normal,
  vault,
}

/// 钱包添加枚举
enum MSXWalletAddType {
  import,
  create,
}

/// 显示选择钱包类型弹窗
Future<MSXWalletType?> showJuSelectCreateWalletTypeDialog(BuildContext context, MSXWalletAddType type) {
  return showModalBottomSheet<MSXWalletType>(
    context: context,
    barrierColor: context.cvColors().toastBackground,
    backgroundColor: context.cvColors().bgFirst,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
    ),
    builder: (context) {
      return MSXSelectCreateWalletTypeDialog(addType: type);
    },
  );
}

class MSXSelectCreateWalletTypeDialog extends StatefulWidget {
  final MSXWalletAddType addType;
  MSXSelectCreateWalletTypeDialog({Key? key, required this.addType}) : super(key: key);

  @override
  State<MSXSelectCreateWalletTypeDialog> createState() =>
      MSX_JuSelectCreateWalletTypeDialogState();
}

class MSX_JuSelectCreateWalletTypeDialogState
    extends State<MSXSelectCreateWalletTypeDialog> {
  MSXWalletType? _selectedType;

  Widget _buildOption({
    required BuildContext context,
    required String svgiconpath,
    required String title,
    required String subtitle,
    required MSXWalletType type,
  }) {
    final bool isSelected = _selectedType == type;

    return InkWell(
      onTap: () {
        setState(() {
          _selectedType = type;
        });
        // 延时关闭，给点击动画/反馈机会
        Future.delayed(const Duration(milliseconds: 150), () {
          Navigator.of(context).pop(type);
        });
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? context.cvColors().blackWhite : context.cvColors().borderSubtle,
            width: 1,
          ),
          color: context.cvColors().layerModel,
        ),
        child: Row(
          children: [
            SvgPicture.asset(
              context.assetNoDark(svgiconpath),
              width: 32,
              height: 32,
              colorFilter: ColorFilter.mode(
                context.cvColors().blackWhite,
                BlendMode.srcIn,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold, color: context.cvColors().textFirst)),
                  const SizedBox(height: 4),
                  Text(subtitle,
                      style: TextStyle(
                        fontWeight: FontWeight.w400,
                          fontSize: 12, color: context.cvColors().textSecond,)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 31,
            height: 3,
            margin: const EdgeInsets.only(top: 6),
            decoration: BoxDecoration(
              color: context.cvColors().borderSubtle,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          Container(
            padding: EdgeInsets.all(16.0),
            alignment: Alignment.centerLeft,
            child: Text(
              context.l10n().safewallet_create_wallet_type_title,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: context.cvColors().textFirst),
            ),
          ),
          _buildOption(
            context: context,
            svgiconpath: MsximageAsset.assetSvgMsxSpotJuNormalAccountIcon,
            title: widget.addType == MSXWalletAddType.create ? context.l10n().safewallet_create_wallet_normal : context.l10n().safewallet_import_wallet_normal,
            subtitle: context.l10n().safewallet_create_wallet_desc,
            type: MSXWalletType.normal,
          ),
          _buildOption(
            context: context,
            svgiconpath: MsximageAsset.assetSvgMsxSpotJuVaultAccountIcon,
            title: widget.addType == MSXWalletAddType.create ? context.l10n().safewallet_create_wallet_vault : context.l10n().safewallet_import_wallet_vault,
            subtitle: context.l10n().safewallet_create_wallet_vault_desc,
            type: MSXWalletType.vault,
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
