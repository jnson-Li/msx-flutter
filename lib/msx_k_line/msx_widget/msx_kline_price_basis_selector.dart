import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_k_line/msx_utils/msx_kline_price_basis.dart';
import 'package:msx/msx_widgets/msx_dropdown_menu.dart';

/// 最新价 / 标记价切换。文案在价格上方，点开后按最新价、标记价排列。
class MSXKlinePriceBasisSelector extends StatefulWidget {
  const MSXKlinePriceBasisSelector({
    super.key,
    required this.basis,
    required this.onChanged,
  });

  final MSXKlinePriceBasis basis;

  final ValueChanged<MSXKlinePriceBasis> onChanged;

  static const triggerKey = Key('msx_kline_price_basis_trigger');

  @override
  State<MSXKlinePriceBasisSelector> createState() =>
      _MSXKlinePriceBasisSelectorState();
}

class _MSXKlinePriceBasisSelectorState
    extends State<MSXKlinePriceBasisSelector> {
  final GlobalKey _anchorKey = GlobalKey();
  bool _open = false;

  String _label(BuildContext context, MSXKlinePriceBasis basis) {
    switch (basis) {
      case MSXKlinePriceBasis.latest:
        return context.l10n().jc_last_price;
      case MSXKlinePriceBasis.mark:
        return context.l10n().flutter_futures_mark_price;
    }
  }

  Future<void> _openMenu() async {
    if (_open) {
      return;
    }
    setState(() => _open = true);
    // 菜单挂在全屏对话框上，关闭后再把箭头收回向下。
    await showMSXDropdownMenu(
      context,
      anchorKey: _anchorKey,
      size: MSXDropdownMenuSize.s32,
      items: [
        for (final basis in msxKlinePriceBasisMenuOrder)
          MSXDropdownMenuItem(
            label: _label(context, basis),
            onTap: () => widget.onChanged(basis),
          ),
      ],
    );
    if (mounted) {
      setState(() => _open = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return GestureDetector(
      key: MSXKlinePriceBasisSelector.triggerKey,
      behavior: HitTestBehavior.opaque,
      onTap: _openMenu,
      child: Row(
        key: _anchorKey,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _label(context, widget.basis),
            style: colors.textSecond.s10W400.copyWith(height: 1.3),
          ),
          const SizedBox(width: MSXUIConstants.spacing2),
          SizedBox(
            width: MSXUIConstants.px_12,
            height: MSXUIConstants.px_12,
            child: Center(
              child: SvgPicture.asset(
                _open
                    ? MsximageAsset.assetSvgMsxIconsArrowUp
                    : MsximageAsset.assetSvgMsxIconsArrowDown,
                width: MSXUIConstants.px_8,
                height: MSXUIConstants.spacing4,
                colorFilter:
                    ColorFilter.mode(colors.textSecond, BlendMode.srcIn),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
