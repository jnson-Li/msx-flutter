import 'dart:io';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_apis/msx_spot_trade/msx_spot_asset_cost_repository.dart';

/// 仅编辑成本价；提交期间阻止关闭和重复提交，失败保留输入。
Future<bool?> showModifyAssetCostDialog(
  BuildContext context, {
  required String initialPrice,
  required int? pricePrecision,
  required Future<void> Function(String price) onSubmit,
}) =>
    showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
      ),
      builder: (_) => MSXModifyAssetCostDialog(
        initialPrice: initialPrice,
        pricePrecision: pricePrecision,
        onSubmit: onSubmit,
      ),
    );

class MSXModifyAssetCostDialog extends StatefulWidget {
  const MSXModifyAssetCostDialog(
      {super.key, required this.initialPrice, required this.pricePrecision,
      required this.onSubmit});
  final String initialPrice;
  final int? pricePrecision;
  final Future<void> Function(String price) onSubmit;

  @override
  State<MSXModifyAssetCostDialog> createState() => _ModifyAssetCostState();
}

class _ModifyAssetCostState extends State<MSXModifyAssetCostDialog> {
  late final _input = TextEditingController(text: widget.initialPrice);
  bool _saving = false;
  bool _failed = false;
  bool _focused = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !MSXSpotAssetCostRepository.isValidPrice(
        _input.text, pricePrecision: widget.pricePrecision)) {
      return;
    }
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await widget.onSubmit(_input.text.trim());
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      // 业务层记录上下文；弹框保留原始输入并展示可重试错误。
      if (mounted) {
        setState(() {
          _saving = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // 沿用原始输入显示错误，键入、粘贴和初始回填都经过同一位数校验。
    final valid = MSXSpotAssetCostRepository.isValidPrice(
        _input.text, pricePrecision: widget.pricePrecision);
    final error = _failed
        ? context.l10n().spot_modify_cost_failed
        : (!valid && _input.text.isNotEmpty
            ? context.l10n().spot_modify_cost_invalid_price
            : null);
    // 与委托改价统一：左对齐标题、右侧关闭、46px 无边框输入和44px主题色确认。
    // 只保留成本价输入；键盘抬升与平台底部留白沿用委托弹框的布局规则。
    return PopScope(
      canPop: !_saving,
      child: AnimatedPadding(
        padding: MediaQuery.of(context).viewInsets,
        duration: const Duration(milliseconds: 50),
        child: SingleChildScrollView(
          padding:
              EdgeInsets.fromLTRB(16, 20, 16, Platform.isAndroid ? 20 : 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                    child: Text(context.l10n().spot_modify_cost_title,
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: context.cvColors().textFirst))),
                InkWell(
                  key: const ValueKey('asset-cost-close'),
                  onTap:
                      _saving ? null : () => Navigator.of(context).pop(false),
                  child: Image.asset(
                      context.asset(
                          MsximageAsset.assetWebpMsxIconsSearchCleanIcon),
                      width: 20,
                      height: 20),
                ),
              ]),
              const SizedBox(height: 20),
              Container(
                height: 46,
                width: double.infinity,
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: context.cvColors().inputBackground,
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(
                      color: _focused
                          ? context.cvColors().main
                          : context.cvColors().bgFirst),
                ),
                child: Focus(
                  onFocusChange: (focused) => setState(() {
                    _focused = focused;
                  }),
                  child: TextField(
                    controller: _input,
                    enabled: !_saving,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {
                      _failed = false;
                    }),
                    style: context.h8().copyWith(
                        height: 1, color: context.cvColors().textFirst),
                    decoration: InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      filled: false,
                      hintText: context.l10n().on_chain_kline_asset_cost_price,
                      hintStyle: context.h8().copyWith(
                          height: 1,
                          color: context.cvColors().textDisable,
                          fontWeight: MSXFontWeightXT.medium),
                      counterText: '',
                    ),
                  ),
                ),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(error,
                      style: context
                          .h4()
                          .copyWith(color: context.cvColors().negative)),
                ),
              Container(
                margin: const EdgeInsets.only(top: 30),
                child: InkWell(
                  key: const ValueKey('asset-cost-confirm'),
                  onTap: _saving || !valid ? null : _submit,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    width: double.infinity,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: context.cvColors().main,
                        borderRadius: BorderRadius.circular(3)),
                    child: _saving
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: context.cvColors().textBlack))
                        : Text(context.l10n().confirm,
                            style: context
                                .h2()
                                .copyWith(color: context.cvColors().textBlack)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
