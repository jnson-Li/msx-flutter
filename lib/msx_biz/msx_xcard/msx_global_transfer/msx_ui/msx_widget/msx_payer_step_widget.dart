import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_controller/msx_global_transfer_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_kyc_step_widgets.dart';

/// 全球速汇 - 步骤二：付款人选择与维护组件
///
/// 包含：
/// 1. 顶部转账交易信息摘要（汇出额 -> 到账额）
/// 2. 付款人卡片列表，支持单选高亮、状态标签（已通过、待审核、已拒绝）及修改入口
/// 3. 添加新付款人入口，支持跳转至付款人 KYC 页面
/// 4. 底部上一步/下一步导航操作
class MSXPayerStepWidget extends StatelessWidget {
  const MSXPayerStepWidget({Key? key}) : super(key: key);

  /// 解析当前上下文是否为深色模式（优先响应顶层 MSXAppTheme，无挂载时兼容 Theme.brightness、MSXAppInfoManager 与 Get.isDarkMode）
  bool _isDarkTheme(BuildContext context) {
    final inherited = MSXAppTheme.maybeOf(context);
    if (inherited != null) {
      return inherited.theme.colors.bgFirst.computeLuminance() < 0.5;
    }
    return Theme.of(context).brightness == Brightness.dark ||
        MSXAppInfoManager().isDark() ||
        Get.isDarkMode;
  }

  MSXColors _resolveColors(BuildContext context) {
    final inherited = MSXAppTheme.maybeOf(context);
    if (inherited != null) {
      return inherited.theme.colors;
    }
    return _isDarkTheme(context) ? MSXColors.dark() : MSXColors.light();
  }

  @override
  Widget build(BuildContext context) {
    _isDarkTheme(context);
    _resolveColors(context);
    final controller = Get.find<MSXGlobalTransferController>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 顶部转账摘要卡片：显示发送与接收目标法币数量
        Obx(() {
          final colors = _resolveColors(context);
          final payoutCcy =
              controller.selectedCurrency.value?['payoutCurrency'] ?? '';
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: colors.bgSecond,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: colors.borderSubtle.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  MSXGlobalTransferStrings.tr(context, 'transfer_info'),
                  style: context.font12().copyWith(color: colors.textSecond),
                ),
                const SizedBox(height: 6),
                MSXTransferSummaryAmountText(
                  sendAmount: controller.sendNumber.value,
                  receiveAmount: controller.receiveNumber.value,
                  payoutCurrency: payoutCcy.toString(),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 16),

        // 付款人模块区域：采用与收款人一致的结构规范
        // - 当付款人列表为空时，对齐 `速汇当前币种收款人为空APP.png` 与 Web 端规范：
        //   展示浅灰色“付款人”小标题 + 品牌绿提示“请先添加{token}币种的付款人” + 带“+”图标的胶囊按钮“+ 添加新付款人”；
        // - 当付款人列表非空时，渲染付款人卡片（复选框指示器、姓名、黑白修改按钮、联系电话、KYC状态标签）与底部添加按钮。
        Obx(() {
          final list = controller.payerList;
          final selected = controller.selectedPayer.value;
          final isDark = _isDarkTheme(context);
          final colors = _resolveColors(context);
          final payoutCcy =
              (controller.selectedCurrency.value?['payoutCurrency'] ?? '')
                  .toString()
                  .trim();
          final emptyPayerTip = payoutCcy.isNotEmpty
              ? MSXGlobalTransferStrings.tr(context, 'please_add_sender')
                  .replaceAll('{token}', payoutCcy)
              : MSXGlobalTransferStrings.tr(context, 'please_add_sender_first');

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    MSXGlobalTransferStrings.tr(context, 'payer'),
                    style: list.isEmpty
                        ? context.font14().copyWith(color: colors.textSecond)
                        : context.font15().copyWith(
                              fontWeight: MSXFontWeightXT.bold,
                              color: colors.textFirst,
                            ),
                  ),
                ],
              ),
              if (list.isEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  emptyPayerTip,
                  key: const Key('global_transfer_payer_empty_tip'),
                  style: context.font15().copyWith(
                        fontWeight: MSXFontWeightXT.medium,
                        color: colors.textBrand,
                      ),
                ),
                const SizedBox(height: 20),
              ] else ...[
                const SizedBox(height: 12),
                ...list.map((payer) {
                  final isSelected =
                      selected != null && selected['id'] == payer['id'];
                  final status =
                      (payer['status']?.toString() ?? 'pending').toLowerCase();
                  final isRejected = status == 'rejected';
                  final isPassed = status == 'pass_audit' ||
                      status == 'approved' ||
                      status == 'completed';

                  // 提取联系人姓名与电话
                  final extData =
                      payer['extData'] is Map ? payer['extData'] : {};
                  final firstName = extData['senderFirstName'] ??
                      payer['senderFirstName'] ??
                      '';
                  final lastName = extData['senderLastName'] ??
                      payer['senderLastName'] ??
                      '';
                  final fullName = '$firstName $lastName'.trim();
                  final phone = extData['senderMobileNumber'] ??
                      payer['mobileNumber'] ??
                      payer['mobile'] ??
                      '';
                  final areaCode = extData['senderMobileAreaCode'] ??
                      payer['areaCode'] ??
                      '';
                  final displayPhone = (areaCode.isNotEmpty || phone.isNotEmpty)
                      ? '$areaCode $phone'.trim()
                      : '';

                  // KYC 状态文字颜色映射（无背景色）
                  String statusLabel;
                  Color statusColor;
                  if (isPassed) {
                    statusLabel =
                        MSXGlobalTransferStrings.tr(context, 'approved');
                    statusColor = const Color(0xFF22C55E);
                  } else if (isRejected) {
                    statusLabel =
                        MSXGlobalTransferStrings.tr(context, 'rejected');
                    statusColor = const Color(0xFFEF4444);
                  } else {
                    statusLabel =
                        MSXGlobalTransferStrings.tr(context, 'pending');
                    statusColor = const Color(0xFFF59E0B);
                  }

                  // 选中状态使用 Checkbox/Icon16px.svg，未选中状态使用灰色细边框圆角矩形
                  final Widget checkboxWidget = isSelected
                      ? SvgPicture.asset(
                          ImagesXcardAsset.assetSvgCheckboxIcon16px,
                          width: 16,
                          height: 16,
                          colorFilter: ColorFilter.mode(
                            colors.textFirst,
                            BlendMode.srcIn,
                          ),
                        )
                      : Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(3),
                            border: Border.all(
                              color: const Color(0xFFC2C7D0),
                              width: 1.5,
                            ),
                          ),
                        );

                  // 保留修改按钮改成黑白配色规范（高度 24、全圆角胶囊、黑白边框与文字）
                  final Widget modifyButton = GestureDetector(
                    onTap: () {
                      context.push(
                        '/global-transfer/payer-kyc',
                        extra: {'payer': payer},
                      );
                    },
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      height: 24,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: colors.textFirst.withValues(alpha: 0.3),
                          width: 1.0,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        MSXGlobalTransferStrings.tr(context, 'modify'),
                        style: context.font12().copyWith(
                              color: colors.textFirst,
                              fontWeight: MSXFontWeightXT.medium,
                            ),
                      ),
                    ),
                  );

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colors.bgSecond,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: InkWell(
                      onTap: isRejected
                          ? null
                          : () => controller.selectPayer(payer),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 首行：复选框 + 付款人姓名 + 黑白“修改”按钮
                          Row(
                            children: [
                              checkboxWidget,
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  fullName.isNotEmpty ? fullName : '--',
                                  style: context.font16().copyWith(
                                        fontWeight: MSXFontWeightXT.bold,
                                        color: colors.textFirst,
                                      ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              modifyButton,
                            ],
                          ),
                          // 第二行：手机号码展示（如有）
                          if (displayPhone.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text(
                              displayPhone,
                              style: context.font14().copyWith(
                                    color: colors.textFirst,
                                  ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          // 第三行：KYC 审核状态文字（无背景色）
                          Text(
                            statusLabel,
                            style: context.font12().copyWith(
                                  color: statusColor,
                                  fontWeight: MSXFontWeightXT.medium,
                                ),
                          ),
                          // 被拒绝原因展示（仅在 rejected 时呈现）
                          if (isRejected && payer['reason'] != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              '${MSXGlobalTransferStrings.tr(context, 'rejected_reasons')}: ${payer['reason']}',
                              style: context.font12().copyWith(
                                    color: colors.textError,
                                  ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ],

              // “+ 添加新付款人”按钮：对齐全圆角 24 胶囊样式、浅灰/深灰背景与居中“+ 添加新付款人”
              GestureDetector(
                key: const Key('global_transfer_add_new_payer_btn'),
                onTap: () {
                  context.push('/global-transfer/payer-kyc');
                },
                behavior: HitTestBehavior.opaque,
                child: Container(
                  width: double.infinity,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF33373D)
                        : const Color(0xFFF2F4F6),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add,
                        size: 20,
                        color: isDark ? Colors.white : colors.textFirst,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        MSXGlobalTransferStrings.tr(
                            context, 'field_add_new_payee'),
                        style: context.font16().copyWith(
                              fontWeight: MSXFontWeightXT.medium,
                              color: isDark ? Colors.white : colors.textFirst,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }),
      ],
    );
  }
}
