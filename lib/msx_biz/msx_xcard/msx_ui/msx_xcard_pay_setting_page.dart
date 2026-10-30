import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_pay_setting_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_pay_setting_bottom_sheet.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';

/// XCard 支付设置页面
///
/// 对齐 Web 端 `PaySetting.jsx`：
/// 1. 展示“Xcard支付密码”设置项，点击弹出三步修改 PIN 码底部弹窗（`changePayPIN`）
/// 2. 展示“免密支付额度”设置项及当前额度（`$amount`），点击弹出两步设置免密额度底部弹窗（`setLimit`）
class MSXXCardPaySettingPage extends StatefulWidget {
  final String cardNo;
  final MSXXCardRepository? repository;

  const MSXXCardPaySettingPage({
    super.key,
    required this.cardNo,
    this.repository,
  });

  @override
  State<MSXXCardPaySettingPage> createState() => _MSXXCardPaySettingPageState();
}

class _MSXXCardPaySettingPageState extends State<MSXXCardPaySettingPage> {
  late final MSXXCardPaySettingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = Get.put(
      MSXXCardPaySettingController(
        cardNo: widget.cardNo,
        repository: widget.repository,
      ),
    );
  }

  @override
  void dispose() {
    if (Get.isRegistered<MSXXCardPaySettingController>()) {
      Get.delete<MSXXCardPaySettingController>();
    }
    super.dispose();
  }

  void _openSettingSheet(String payType) {
    if (widget.cardNo.trim().isEmpty) {
      XCMToast.error(
        MSXGlobalTransferStrings.tr(context, 'xcard_operation_failed_retry'),
      );
      return;
    }
    // 免密额度配置加载中或失败时拦截弹窗打开，避免使用失真的默认限额提交
    if (payType == 'setLimit') {
      if (_controller.isLoading.value) return;
      if (_controller.loadError.value) {
        XCMToast.error(
          MSXGlobalTransferStrings.tr(context, 'load_failed_retry'),
        );
        _controller.fetchNoPinLimitInfo();
        return;
      }
    }
    showXCardPaySettingBottomSheet(
      context,
      controller: _controller,
      payType: payType,
    );
  }

  @override
  Widget build(BuildContext context) {
    final textPrimary = context.cvColors().textFirst;
    final textWeak = context.cvColors().textSecond;
    final iconWeak = context.cvColors().textThird;

    // 支付设置主页面布局：包含顶部导航栏与两项支付设置入口（Xcard支付密码、免密支付额度）
    return Scaffold(
      backgroundColor: context.cvColors().bgFirst,
      appBar: MSXJCAppBar(
        title: MSXGlobalTransferStrings.tr(context, 'stonks_payment_settings'),
        backgroundColor: context.cvColors().bgFirst,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: [
            // 1. Xcard支付密码修改入口行
            InkWell(
              key: const Key('xcard_pay_setting_pin_row'),
              onTap: () => _openSettingSheet('changePayPIN'),
              child: SizedBox(
                height: 56,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      MSXGlobalTransferStrings.tr(context, 'stonks_pin_code'),
                      style: TextStyle(
                        color: textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          MSXGlobalTransferStrings.tr(context, 'modify'),
                          style: TextStyle(
                            color: textWeak,
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.chevron_right,
                          size: 18,
                          color: iconWeak,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            // 2. 免密支付额度设置入口行（响应式展示加载态、失败占位符或当前额度）
            Obx(
              () {
                final isInitialLoading = _controller.isLoading.value &&
                    !_controller.hasLoadedLimit.value;
                final isLoadFailed = _controller.loadError.value;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      key: const Key('xcard_pay_setting_limit_row'),
                      onTap: () => _openSettingSheet('setLimit'),
                      child: SizedBox(
                        height: 56,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              MSXGlobalTransferStrings.tr(
                                context,
                                'stonks_pin_free_payment_limit',
                              ),
                              style: TextStyle(
                                color: textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isInitialLoading)
                                  SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 1.8,
                                      color: textWeak,
                                    ),
                                  )
                                else
                                  Text(
                                    isLoadFailed
                                        ? '--'
                                        : '\$${_controller.currentLimitValue.value}',
                                    style: TextStyle(
                                      color: textWeak,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.chevron_right,
                                  size: 18,
                                  color: iconWeak,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    // 免密支付额度配置加载失败提示与一键重试条
                    if (isLoadFailed)
                      Container(
                        margin: const EdgeInsets.only(top: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: context.cvColors().red.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                MSXGlobalTransferStrings.tr(
                                  context,
                                  'load_failed_retry',
                                ),
                                style: TextStyle(
                                  color: context.cvColors().red,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              key: const Key('xcard_pay_setting_retry_btn'),
                              onTap: () => _controller.fetchNoPinLimitInfo(),
                              behavior: HitTestBehavior.opaque,
                              child: Text(
                                MSXGlobalTransferStrings.tr(context, 'retry'),
                                style: const TextStyle(
                                  color: Color(0xFF7AA61E),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
