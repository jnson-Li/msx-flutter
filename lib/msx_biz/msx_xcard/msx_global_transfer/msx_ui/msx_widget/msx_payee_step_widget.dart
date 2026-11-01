import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_controller/msx_global_transfer_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_kyc_step_widgets.dart';

/// 全球速汇 - 步骤三：收款人选择与维护组件
///
/// 包含：
/// 1. 顶部转账交易信息摘要
/// 2. 收款人卡片列表，支持单选高亮、银行与账户信息展示、拒绝原因提示及修改入口
/// 3. 添加新收款人入口，支持跳转至收款人 KYC 录入页面
/// 4. 底部上一步/下一步导航操作
class MSXPayeeStepWidget extends StatelessWidget {
  const MSXPayeeStepWidget({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<MSXGlobalTransferController>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 顶部转账摘要卡片：显示发送与接收目标法币数量
        Obx(() {
          final payoutCcy =
              controller.selectedCurrency.value?['payoutCurrency'] ?? '';
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: context.cvColors().bgSecond,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color:
                      context.cvColors().borderSubtle.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  MSXGlobalTransferStrings.tr(context, 'transfer_info'),
                  style: context
                      .font12()
                      .copyWith(color: context.cvColors().textSecond),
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

        // 收款人模块区域：
        // - 当收款人列表为空时，严格对齐设计稿 `速汇当前币种收款人为空APP.png`：
        //   展示浅灰色“收款人”小标题 + 品牌绿提示“请先添加{token}币种的收款人” + 带“+”图标的胶囊按钮“+ 添加新收款人”；
        // - 当收款人列表非空时，严格按照设计稿 `速汇 · 05 选择收款人已通过 · APP.png` 渲染收款人卡片与底部添加按钮。
        Obx(() {
          final list = controller.payeeList;
          final selected = controller.selectedPayee.value;
          final isDark = Get.isDarkMode;
          final payoutCcy =
              (controller.selectedCurrency.value?['payoutCurrency'] ?? '')
                  .toString()
                  .trim();
          final emptyPayeeTip = payoutCcy.isNotEmpty
              ? MSXGlobalTransferStrings.tr(context, 'please_add_first')
                  .replaceAll('{token}', payoutCcy)
              : MSXGlobalTransferStrings.tr(context, 'please_add_payee_first');

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    MSXGlobalTransferStrings.tr(context, 'payee'),
                    style: list.isEmpty
                        ? context
                            .font14()
                            .copyWith(color: context.cvColors().textSecond)
                        : context.font15().copyWith(
                              fontWeight: MSXFontWeightXT.bold,
                              color: context.cvColors().textFirst,
                            ),
                  ),
                ],
              ),
              if (list.isEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  emptyPayeeTip,
                  key: const Key('global_transfer_payee_empty_tip'),
                  style: context.font15().copyWith(
                        fontWeight: MSXFontWeightXT.medium,
                        color: context.cvColors().textBrand,
                      ),
                ),
                const SizedBox(height: 20),
              ] else ...[
                const SizedBox(height: 12),
                ...list.map((payee) {
                  final isSelected =
                      selected != null && selected['id'] == payee['id'];
                  final status =
                      (payee['status']?.toString() ?? 'pending').toLowerCase();
                  final isRejected = status == 'rejected';
                  final isPassed = status == 'pass_audit' ||
                      status == 'approved' ||
                      status == 'completed';

                  // 提取联系人姓名与银行信息
                  final extData =
                      payee['extData'] is Map ? payee['extData'] : {};
                  final firstName = extData['receiverFirstName'] ??
                      payee['receiverFirstName'] ??
                      payee['firstName'] ??
                      '';
                  final lastName = extData['receiverLastName'] ??
                      payee['receiverLastName'] ??
                      payee['lastName'] ??
                      '';
                  final nativeFirst = extData['receiverNativeFirstName'] ??
                      payee['receiverNativeFirstName'] ??
                      '';
                  final nativeLast = extData['receiverNativeLastName'] ??
                      payee['receiverNativeLastName'] ??
                      '';

                  String displayName = '$firstName $lastName'.trim();
                  if (displayName.isEmpty) {
                    displayName = '$nativeFirst $nativeLast'.trim();
                  }
                  if (displayName.isEmpty) {
                    displayName = (payee['receiverName'] ??
                            payee['accountName'] ??
                            payee['name'] ??
                            '--')
                        .toString();
                  }

                  // 提取邮箱与手机号（对齐设计稿展示字段）
                  final email = (extData['receiverEmail'] ??
                          extData['email'] ??
                          payee['email'] ??
                          '')
                      .toString();
                  final areaCode = (extData['receiverMobileAreaCode'] ??
                          extData['areaCode'] ??
                          payee['areaCode'] ??
                          payee['mobileAreaCode'] ??
                          '')
                      .toString();
                  final mobile = (extData['receiverMobileNumber'] ??
                          extData['mobileNumber'] ??
                          payee['mobileNumber'] ??
                          payee['mobile'] ??
                          '')
                      .toString();
                  final phone = (areaCode.isNotEmpty || mobile.isNotEmpty)
                      ? '$areaCode $mobile'.trim()
                      : '';
                  final bankName =
                      extData['receiverBankName'] ?? payee['bankName'] ?? '';
                  final bankAccount = extData['receiverBankAccountNumber'] ??
                      payee['bankAccount'] ??
                      '';

                  // KYC 状态彩色背景标签映射
                  String statusLabel;
                  Color statusColor;
                  Color statusBgColor;
                  if (isPassed) {
                    statusLabel =
                        MSXGlobalTransferStrings.tr(context, 'approved');
                    statusColor = const Color(0xFF22C55E);
                    statusBgColor = isDark
                        ? const Color(0xFF143826)
                        : const Color(0xFFE8F9EE);
                  } else if (isRejected) {
                    statusLabel =
                        MSXGlobalTransferStrings.tr(context, 'rejected');
                    statusColor = const Color(0xFFEF4444);
                    statusBgColor = isDark
                        ? const Color(0xFF381015)
                        : const Color(0xFFFEF2F2);
                  } else {
                    statusLabel =
                        MSXGlobalTransferStrings.tr(context, 'pending');
                    statusColor = const Color(0xFFF59E0B);
                    statusBgColor = isDark
                        ? const Color(0xFF382D10)
                        : const Color(0xFFFEF3C7);
                  }

                  // 选中状态使用 Checkbox/Icon16px.svg，未选中状态使用灰色细边框圆角矩形
                  final Widget checkboxWidget = isSelected
                      ? SvgPicture.asset(
                          ImagesXcardAsset.assetSvgCheckboxIcon16px,
                          width: 16,
                          height: 16,
                          colorFilter: ColorFilter.mode(
                            context.cvColors().textFirst,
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
                        '/global-transfer/payee-kyc',
                        extra: {'payee': payee},
                      );
                    },
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      height: 24,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: context
                              .cvColors()
                              .textFirst
                              .withValues(alpha: 0.3),
                          width: 1.0,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        MSXGlobalTransferStrings.tr(context, 'modify'),
                        style: context.font12().copyWith(
                              color: context.cvColors().textFirst,
                              fontWeight: MSXFontWeightXT.medium,
                            ),
                      ),
                    ),
                  );

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: context.cvColors().bgSecond,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: InkWell(
                      onTap: isRejected
                          ? null
                          : () => controller.selectPayee(payee),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 首行：复选框 + 收款人姓名 + 黑白“修改”按钮
                          Row(
                            children: [
                              checkboxWidget,
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  displayName.isNotEmpty ? displayName : '--',
                                  style: context.font16().copyWith(
                                        fontWeight: MSXFontWeightXT.bold,
                                        color: context.cvColors().textFirst,
                                      ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              modifyButton,
                            ],
                          ),
                          // 第二行：邮箱地址展示（如有）
                          if (email.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text(
                              email,
                              style: context.font14().copyWith(
                                    color: context.cvColors().textFirst,
                                  ),
                            ),
                          ],
                          // 第三行：手机号码展示（如有）
                          if (phone.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              phone,
                              style: context.font14().copyWith(
                                    color: context.cvColors().textFirst,
                                  ),
                            ),
                          ],
                          // 兜底展示：若邮箱和手机均为空，但包含银行账户要素则展示银行信息
                          if (email.isEmpty &&
                              phone.isEmpty &&
                              (bankName.isNotEmpty ||
                                  bankAccount.isNotEmpty)) ...[
                            const SizedBox(height: 10),
                            Text(
                              '$bankName $bankAccount'.trim(),
                              style: context.font14().copyWith(
                                    color: context.cvColors().textFirst,
                                  ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          // 第四行：KYC 审核状态标签（带背景色胶囊）
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: statusBgColor,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              statusLabel,
                              style: context.font12().copyWith(
                                    color: statusColor,
                                    fontWeight: MSXFontWeightXT.medium,
                                  ),
                            ),
                          ),
                          // 被拒绝原因展示（仅在 rejected 时呈现）
                          if (isRejected && payee['reason'] != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              '${MSXGlobalTransferStrings.tr(context, 'rejected_reasons')}: ${payee['reason']}',
                              style: context.font12().copyWith(
                                    color: context.cvColors().textError,
                                  ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ],

              // “+ 添加新收款人”按钮：对齐设计稿 `速汇当前币种收款人为空APP.png` 高 48、全圆角 24 胶囊样式、浅灰背景与居中“+ 添加新收款人”
              GestureDetector(
                key: const Key('global_transfer_add_new_payee_btn'),
                onTap: () {
                  context.push('/global-transfer/payee-kyc');
                },
                behavior: HitTestBehavior.opaque,
                child: Container(
                  width: double.infinity,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF2B2E33)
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
                        color: context.cvColors().textFirst,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        MSXGlobalTransferStrings.tr(context, 'add_new_payee'),
                        style: context.font16().copyWith(
                              fontWeight: MSXFontWeightXT.medium,
                              color: context.cvColors().textFirst,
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
