import 'package:flutter/services.dart';
import 'package:pinput/pinput.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_controller/msx_global_transfer_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_result_page.dart';

/// 全球速汇 - 步骤四：汇款目的动态表单与最终提交
///
/// 包含：
/// 1. 顶部汇款目的模块标识
/// 2. 动态加载由后端下发的 fieldUserType === 'common' 动态字段（含加载态与失败重试入口）
/// 3. 动态表单必填与正则校验，提交前唤起谷歌验证码（Google 2FA）底部弹窗
/// 4. 提交订单成功后流转至结果页面，失败时透传明确业务错误信息
class MSXPurposeStepWidget extends StatelessWidget {
  const MSXPurposeStepWidget({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<MSXGlobalTransferController>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 汇款目的信息页面主标题：纯文本粗体大字左对齐，去除非必要的卡片包裹背景（对齐设计图）
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 20),
          child: Text(
            MSXGlobalTransferStrings.tr(context, 'remittance_purpose_info'),
            style: context.font20().copyWith(
                  fontWeight: MSXFontWeightXT.bold,
                  color: context.cvColors().textFirst,
                ),
          ),
        ),

        // 汇款目的信息表单区域：加载中展示进度指示器，接口失败展示重试入口，成功后优先渲染服务端动态字段
        Obx(() {
          if (controller.isFieldParamsLoading.value &&
              controller.commonFields.isEmpty) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 36),
              child: Center(
                child: CircularProgressIndicator(
                  key: Key('purpose_fields_loading'),
                ),
              ),
            );
          }

          if (controller.fieldParamsLoadError.value &&
              controller.commonFields.isEmpty) {
            // 动态字段拉取失败占位区域：展示错误提示与重试按钮，阻断使用错误兜底模板提交
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    MSXGlobalTransferStrings.tr(context, 'load_failed_retry'),
                    textAlign: TextAlign.center,
                    style: context.font14().copyWith(
                          color: context.cvColors().textSecond,
                        ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    key: const Key('purpose_fields_retry_btn'),
                    onPressed: controller.fetchFieldParams,
                    child: Text(
                      MSXGlobalTransferStrings.tr(context, 'retry'),
                      style: context.font14().copyWith(
                            color: context.cvColors().textFirst,
                          ),
                    ),
                  ),
                ],
              ),
            );
          }

          final List<dynamic> fields = controller.commonFields.isNotEmpty
              ? controller.commonFields.toList()
              : _getDefaultCommonFields(context);

          return Column(
            children: fields.map((field) {
              final name = field['fieldName']?.toString() ?? '';
              final lowerName = name.toLowerCase();
              final title = _getFieldTitle(context, name, field, controller);
              final type = field['fieldType']?.toString() ?? 'text';
              final helperText =
                  _getFieldHelperText(context, name, field, controller);
              final selectValues = field['selectValues'] is List
                  ? List<dynamic>.from(field['selectValues'])
                  : _getDefaultSelectValues(context, name);
              final isAmount = type == 'amount' ||
                  lowerName == 'transferamount' ||
                  lowerName == 'transfer_amount';

              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 字段 Label 标题：14 号常规/微加粗文字，紧凑排版
                    Text(
                      title,
                      style: context.font14().copyWith(
                            fontWeight: FontWeight.w500,
                            color: context.cvColors().textFirst,
                          ),
                    ),
                    const SizedBox(height: 8),

                    // 字段输入或选择框容器：统一浅灰圆角底色、高度 48，无深边框
                    if (isAmount)
                      _buildAmountDisplayField(context, controller, name)
                    else if ((type == 'select' || selectValues.isNotEmpty))
                      _buildSelectField(
                          context, controller, name, title, selectValues)
                    else
                      _buildInputField(context, controller, name, field),

                    // 字段下方提示区域：对齐 Web 端规范，存在校验报错时显示红字，无报错时展示业务辅助说明
                    Obx(() {
                      final error = controller.purposeFormErrors[name] ?? '';
                      if (error.isNotEmpty) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            error,
                            style: context.font12().copyWith(
                                  color: const Color(0xFFD32F2F),
                                  fontWeight: MSXFontWeightXT.regular,
                                ),
                          ),
                        );
                      }
                      if (helperText.isNotEmpty) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            helperText,
                            style: context.font12().copyWith(
                                  color: context.cvColors().textThird,
                                ),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    }),
                  ],
                ),
              );
            }).toList(),
          );
        }),
        const SizedBox(height: 16),
      ],
    );
  }

  /// 获取字段标题：优先服务端动态翻译字典（支持 String 与 {title} 对象），其次精确匹配本地标准字段名，最后兜底 fieldTitle
  String _getFieldTitle(
    BuildContext context,
    String name,
    dynamic field,
    MSXGlobalTransferController controller,
  ) {
    final dynamic dynamicTrans = controller.fieldsTranslation[name];
    if (dynamicTrans is String && dynamicTrans.trim().isNotEmpty) {
      return dynamicTrans.trim();
    }
    if (dynamicTrans is Map &&
        dynamicTrans['title']?.toString().trim().isNotEmpty == true) {
      return dynamicTrans['title'].toString().trim();
    }

    final lowerName = name.toLowerCase();
    if (lowerName == 'purposeofremittance') {
      return MSXGlobalTransferStrings.tr(context, 'purpose');
    } else if (lowerName == 'relationshipwithreceiver') {
      return MSXGlobalTransferStrings.tr(context, 'relationship');
    } else if (lowerName == 'remark' || lowerName == 'postscript') {
      return MSXGlobalTransferStrings.tr(context, 'remark');
    } else if (lowerName == 'transferamount' ||
        lowerName == 'transfer_amount') {
      return MSXGlobalTransferStrings.tr(context, 'receive_amount');
    } else if (lowerName == 'sendersourceoffunds' ||
        lowerName == 'remittancesourceoffunds' ||
        lowerName == 'sourceoffunds') {
      return MSXGlobalTransferStrings.tr(context, 'sender_source_of_fund');
    }

    return field['fieldTitle']?.toString() ??
        field['fieldLabel']?.toString() ??
        name;
  }

  /// 获取字段下方的辅助解释说明文本：优先服务端翻译字典描述，其次精确匹配标准字段本地字典，最后兜底 fieldDescription
  String _getFieldHelperText(
    BuildContext context,
    String name,
    dynamic field,
    MSXGlobalTransferController controller,
  ) {
    final dynamic dynamicTrans = controller.fieldsTranslation[name];
    if (dynamicTrans is Map &&
        dynamicTrans['desc']?.toString().trim().isNotEmpty == true) {
      return dynamicTrans['desc'].toString().trim();
    }
    final rawDescKey = field['fieldDescription']?.toString().trim() ?? '';
    if (rawDescKey.isNotEmpty) {
      final descTrans = controller.fieldsTranslation[rawDescKey];
      if (descTrans is String && descTrans.trim().isNotEmpty) {
        return descTrans.trim();
      }
      if (descTrans is Map &&
          descTrans['desc']?.toString().trim().isNotEmpty == true) {
        return descTrans['desc'].toString().trim();
      }
    }

    final lowerName = name.toLowerCase();
    if (lowerName == 'purposeofremittance') {
      return MSXGlobalTransferStrings.tr(context, 'purpose_explanation');
    } else if (lowerName == 'relationshipwithreceiver') {
      return MSXGlobalTransferStrings.tr(context, 'relationship_explanation');
    } else if (lowerName == 'remark' || lowerName == 'postscript') {
      return MSXGlobalTransferStrings.tr(context, 'remark_explanation');
    } else if (lowerName == 'transferamount' ||
        lowerName == 'transfer_amount') {
      return MSXGlobalTransferStrings.tr(context, 'receive_amount_explanation');
    } else if (lowerName == 'sendersourceoffunds' ||
        lowerName == 'remittancesourceoffunds' ||
        lowerName == 'sourceoffunds') {
      return MSXGlobalTransferStrings.tr(
          context, 'sender_source_of_fund_explanation');
    }

    return rawDescKey;
  }

  /// 获取下拉选项在当前语言下的国际化显示文案（优先服务端翻译映射，再匹配标准枚举选项）
  static String _getOptionDisplayLabel(
    BuildContext context,
    String fieldName,
    dynamic opt, [
    MSXGlobalTransferController? controller,
  ]) {
    if (opt == null) return '';
    final valId = opt['valueId']?.toString() ?? opt['value']?.toString() ?? '';
    final valStr = opt['label']?.toString() ?? opt['value']?.toString() ?? '';

    final dynamic rawFieldTrans = controller?.fieldsTranslation[fieldName];
    if (rawFieldTrans is Map &&
        rawFieldTrans['fieldContent'] is Map &&
        valId.isNotEmpty) {
      final translatedOpt = (rawFieldTrans['fieldContent'] as Map)[valId];
      if (translatedOpt != null && translatedOpt.toString().trim().isNotEmpty) {
        return translatedOpt.toString().trim();
      }
    }

    final lower = fieldName.toLowerCase();
    final lowerVal = valStr.toLowerCase();

    // 汇款目的预置选项多语言映射（双向支持 valueId 与中英文文本识别）
    if (lower == 'purposeofremittance') {
      if (valId == '1' || valStr == '家庭支持' || lowerVal == 'family support') {
        return MSXGlobalTransferStrings.tr(context, 'purpose_family_support');
      } else if (valId == '2' ||
          valStr == '生活费用' ||
          lowerVal == 'living expenses') {
        return MSXGlobalTransferStrings.tr(context, 'purpose_living_expenses');
      } else if (valId == '3' ||
          valStr == '商业服务' ||
          lowerVal.contains('business')) {
        return MSXGlobalTransferStrings.tr(context, 'purpose_business');
      } else if (valId == '4' ||
          valStr == '旅行费用' ||
          lowerVal.contains('travel')) {
        return MSXGlobalTransferStrings.tr(context, 'purpose_travel');
      } else if (valId == '5' ||
          valStr == '教育培训' ||
          lowerVal.contains('education')) {
        return MSXGlobalTransferStrings.tr(context, 'purpose_education');
      } else if (valId == '6' ||
          valStr == '投资/资产配置' ||
          lowerVal.contains('investment')) {
        return MSXGlobalTransferStrings.tr(context, 'purpose_investment');
      } else if (valId == '9' || valStr == '其他' || lowerVal == 'other') {
        return MSXGlobalTransferStrings.tr(context, 'other');
      }
    }

    // 与收款人关系预置选项多语言映射（双向支持 valueId 与中英文文本识别）
    if (lower == 'relationshipwithreceiver') {
      if (valId == '1' || valStr == '本人' || lowerVal == 'self') {
        return MSXGlobalTransferStrings.tr(context, 'relationship_self');
      } else if (valId == '2' ||
          valStr == '亲属/家人' ||
          lowerVal.contains('family')) {
        return MSXGlobalTransferStrings.tr(context, 'relationship_family');
      } else if (valId == '3' || valStr == '朋友' || lowerVal == 'friend') {
        return MSXGlobalTransferStrings.tr(context, 'relationship_friend');
      } else if (valId == '4' ||
          valStr == '业务伙伴' ||
          lowerVal.contains('partner')) {
        return MSXGlobalTransferStrings.tr(
            context, 'relationship_business_partner');
      } else if (valId == '5' ||
          valStr == '雇员/雇主' ||
          lowerVal.contains('employee')) {
        return MSXGlobalTransferStrings.tr(context, 'relationship_employee');
      } else if (valId == '6' ||
          valStr == '服务商' ||
          lowerVal.contains('service')) {
        return MSXGlobalTransferStrings.tr(
            context, 'relationship_service_provider');
      } else if (valId == '9' || valStr == '其他' || lowerVal == 'other') {
        return MSXGlobalTransferStrings.tr(context, 'other');
      }
    }

    return valStr;
  }

  /// 构建默认的4项汇款目的表单字段模板（用于服务端字段未返回时的保底呈现）
  List<Map<String, dynamic>> _getDefaultCommonFields(BuildContext context) {
    return [
      {
        'fieldName': 'purposeOfRemittance',
        'fieldTitle': MSXGlobalTransferStrings.tr(context, 'purpose'),
        'fieldType': 'select',
        'fieldDescription':
            MSXGlobalTransferStrings.tr(context, 'purpose_explanation'),
        'mandatory': true,
        'selectValues': _getDefaultPurposeOptions(context),
      },
      {
        'fieldName': 'relationshipWithReceiver',
        'fieldTitle': MSXGlobalTransferStrings.tr(context, 'relationship'),
        'fieldType': 'select',
        'fieldDescription':
            MSXGlobalTransferStrings.tr(context, 'relationship_explanation'),
        'mandatory': true,
        'selectValues': _getDefaultRelationshipOptions(context),
      },
      {
        'fieldName': 'remark',
        'fieldTitle': MSXGlobalTransferStrings.tr(context, 'remark'),
        'fieldType': 'text',
        'fieldDescription':
            MSXGlobalTransferStrings.tr(context, 'remark_explanation'),
        'mandatory': true,
      },
      {
        'fieldName': 'transferAmount',
        'fieldTitle': MSXGlobalTransferStrings.tr(context, 'receive_amount'),
        'fieldType': 'amount',
        'fieldDescription':
            MSXGlobalTransferStrings.tr(context, 'receive_amount_explanation'),
        'mandatory': false,
      },
    ];
  }

  /// 获取特定字段的默认下拉选项
  List<dynamic> _getDefaultSelectValues(BuildContext context, String name) {
    final lower = name.toLowerCase();
    if (lower.contains('purpose')) {
      return _getDefaultPurposeOptions(context);
    } else if (lower.contains('relationship')) {
      return _getDefaultRelationshipOptions(context);
    }
    return [];
  }

  /// 汇款目的预置选项列表
  List<Map<String, String>> _getDefaultPurposeOptions(BuildContext context) {
    return [
      {
        'valueId': '1',
        'value': MSXGlobalTransferStrings.tr(context, 'purpose_family_support')
      },
      {
        'valueId': '2',
        'value': MSXGlobalTransferStrings.tr(context, 'purpose_living_expenses')
      },
      {
        'valueId': '3',
        'value': MSXGlobalTransferStrings.tr(context, 'purpose_business')
      },
      {
        'valueId': '4',
        'value': MSXGlobalTransferStrings.tr(context, 'purpose_travel')
      },
      {
        'valueId': '5',
        'value': MSXGlobalTransferStrings.tr(context, 'purpose_education')
      },
      {
        'valueId': '6',
        'value': MSXGlobalTransferStrings.tr(context, 'purpose_investment')
      },
      {'valueId': '9', 'value': MSXGlobalTransferStrings.tr(context, 'other')},
    ];
  }

  /// 与收款人关系预置选项列表
  List<Map<String, String>> _getDefaultRelationshipOptions(
      BuildContext context) {
    return [
      {
        'valueId': '1',
        'value': MSXGlobalTransferStrings.tr(context, 'relationship_self')
      },
      {
        'valueId': '2',
        'value': MSXGlobalTransferStrings.tr(context, 'relationship_family')
      },
      {
        'valueId': '3',
        'value': MSXGlobalTransferStrings.tr(context, 'relationship_friend')
      },
      {
        'valueId': '4',
        'value': MSXGlobalTransferStrings.tr(
            context, 'relationship_business_partner')
      },
      {
        'valueId': '5',
        'value': MSXGlobalTransferStrings.tr(context, 'relationship_employee')
      },
      {
        'valueId': '6',
        'value': MSXGlobalTransferStrings.tr(
            context, 'relationship_service_provider')
      },
      {'valueId': '9', 'value': MSXGlobalTransferStrings.tr(context, 'other')},
    ];
  }

  /// 构建下拉选择控件（对齐设计图：浅灰圆角容器、右侧小黑箭头）
  Widget _buildSelectField(
    BuildContext context,
    MSXGlobalTransferController controller,
    String name,
    String title,
    List<dynamic> selectValues,
  ) {
    final isDark = Get.isDarkMode;
    final containerBg =
        isDark ? const Color(0xFF23272E) : const Color(0xFFF7F8FA);

    return Obx(() {
      final currentVal = controller.purposeFormValues[name] ?? '';
      final error = controller.purposeFormErrors[name] ?? '';
      final hasError = error.isNotEmpty;
      dynamic selectedOption;
      for (var opt in selectValues) {
        if (opt['valueId']?.toString() == currentVal ||
            opt['value']?.toString() == currentVal) {
          selectedOption = opt;
          break;
        }
      }
      final displayLabel = selectedOption != null
          ? _getOptionDisplayLabel(context, name, selectedOption, controller)
          : '';

      return GestureDetector(
        onTap: () {
          // 唤起半屏底部选项选择弹窗
          showModalBottomSheet(
            context: context,
            backgroundColor: context.cvColors().bgFirst,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            builder: (ctx) {
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                height: MediaQuery.of(ctx).size.height * 0.45,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: ctx.cvColors().borderSubtle,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Text(
                      title,
                      style: ctx.font16().copyWith(
                            fontWeight: MSXFontWeightXT.bold,
                            color: ctx.cvColors().textFirst,
                          ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      // 下拉选项列表区域：无额外内边距，使各选项文案与上方弹窗标题（title）在左侧垂直对齐
                      child: ListView.separated(
                        padding: EdgeInsets.zero,
                        itemCount: selectValues.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (c, idx) {
                          final opt = selectValues[idx];
                          final valId = opt['valueId']?.toString() ??
                              opt['value']?.toString() ??
                              '';
                          final label =
                              _getOptionDisplayLabel(c, name, opt, controller);
                          final isItemChecked = valId == currentVal;

                          // 选项行：将 contentPadding 设为 zero，消除 ListTile 默认的 16px 额外水平缩进，
                          // 确保选项文字起始 X 坐标与弹窗顶部标题左边缘严格上下对齐
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            onTap: () {
                              controller.onPurposeFieldChanged(name, valId);
                              Navigator.pop(ctx);
                            },
                            title: Text(
                              label,
                              style: c.font14().copyWith(
                                    color: isItemChecked
                                        ? c.cvColors().textFirst
                                        : c.cvColors().textSecond,
                                    fontWeight: isItemChecked
                                        ? MSXFontWeightXT.bold
                                        : MSXFontWeightXT.regular,
                                  ),
                            ),
                            // 汇款目的弹窗选中状态图标：使用 circle-filled-success.svg 实心深黑对勾徽章
                            trailing: isItemChecked
                                ? SvgPicture.asset(
                                    ImagesXcardAsset
                                        .assetSvgCircleFilledSuccess,
                                    width: 20,
                                    height: 20,
                                  )
                                : null,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: containerBg,
            borderRadius: BorderRadius.circular(8),
            // 校验失败时输入框报红，对齐 Web 端风格
            border: Border.all(
              color: hasError ? const Color(0xFFD32F2F) : Colors.transparent,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                displayLabel.isNotEmpty
                    ? displayLabel
                    : MSXGlobalTransferStrings.tr(context, 'please_select'),
                style: context.font14().copyWith(
                      color: displayLabel.isNotEmpty
                          ? context.cvColors().textFirst
                          : context.cvColors().textThird,
                    ),
              ),
              Icon(
                Icons.keyboard_arrow_down,
                size: 20,
                color: context.cvColors().textFirst,
              ),
            ],
          ),
        ),
      );
    });
  }

  /// 构建文本输入框控件（对齐设计图：浅灰圆角容器、无深边框、提示文字）
  Widget _buildInputField(
    BuildContext context,
    MSXGlobalTransferController controller,
    String name,
    dynamic field,
  ) {
    final isDark = Get.isDarkMode;
    final containerBg =
        isDark ? const Color(0xFF23272E) : const Color(0xFFF7F8FA);
    final initialValue = controller.purposeFormValues[name] ?? '';
    final ccyKey =
        controller.selectedCurrency.value?['payoutCurrency']?.toString() ?? '';

    return Obx(() {
      final error = controller.purposeFormErrors[name] ?? '';
      final hasError = error.isNotEmpty;

      return Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: containerBg,
          borderRadius: BorderRadius.circular(8),
          // 校验失败时输入框报红，对齐 Web 端规范
          border: Border.all(
            color: hasError ? const Color(0xFFD32F2F) : Colors.transparent,
            width: 1,
          ),
        ),
        child: TextFormField(
          key: ValueKey('purpose_input_${ccyKey}_$name'),
          initialValue: initialValue,
          style: context.font14().copyWith(color: context.cvColors().textFirst),
          decoration: InputDecoration(
            hintText: MSXGlobalTransferStrings.tr(context, 'please_enter'),
            hintStyle:
                context.font14().copyWith(color: context.cvColors().textThird),
            border: InputBorder.none,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
          ),
          onChanged: (val) => controller.onPurposeFieldChanged(name, val),
        ),
      );
    });
  }

  /// 构建收款金额只读展示框（仅展示真实计算后的接收金额与当前币种，缺失时展示 `--`）
  Widget _buildAmountDisplayField(
    BuildContext context,
    MSXGlobalTransferController controller,
    String name,
  ) {
    final isDark = Get.isDarkMode;
    final containerBg =
        isDark ? const Color(0xFF23272E) : const Color(0xFFF7F8FA);

    return Obx(() {
      final payoutCurrency = controller
              .selectedCurrency.value?['payoutCurrency']
              ?.toString()
              .trim() ??
          '';
      final receiveAmt = controller.receiveNumber.value.trim();
      final displayAmount = (receiveAmt.isNotEmpty && payoutCurrency.isNotEmpty)
          ? '$receiveAmt $payoutCurrency'
          : (receiveAmt.isNotEmpty ? receiveAmt : '--');

      return Container(
        height: 48,
        width: double.infinity,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: containerBg,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          displayAmount,
          style: context.font14().copyWith(
                color:
                    isDark ? const Color(0xFF86909C) : const Color(0xFF9EA4AF),
                fontWeight: MSXFontWeightXT.regular,
              ),
        ),
      );
    });
  }

  /// 确认转账：校验必填/正则项并唤起谷歌验证码（Google 2FA）安全校验底部弹窗
  static void handleConfirmTransfer(
    BuildContext context,
    MSXGlobalTransferController controller,
  ) {
    final err = controller.validateStepFour(context);
    if (err != null) {
      // 像 Web 端一样：已在所有未填写或格式错误的输入框报红并在其下方展示红字，阻断提交
      return;
    }

    final verifySheetKey = GlobalKey<MSXGlobalTransferGoogleVerifySheetState>();
    final failMsg =
        MSXGlobalTransferStrings.tr(context, 'transfer_submit_failed');
    final errMsg = MSXGlobalTransferStrings.tr(context, 'network_anomaly');
    showGlobalTransferGoogleVerifySheet(
      context,
      sheetKey: verifySheetKey,
      onConfirm: (code) async {
        try {
          // 对齐 Web 端提交契约：仅向转账接口传递 twoFACode（日志中严禁输出验证码明文）
          final res = await controller.submitTransfer(
            twoFACode: code,
          );
          if (res != null) {
            if (res is Map &&
                res.containsKey('code') &&
                res['code'] != 0 &&
                res['code'] != '0') {
              final bizMsg =
                  (res['msg'] ?? res['message'] ?? failMsg).toString().trim();
              verifySheetKey.currentState
                  ?.showErrorMsg(bizMsg.isNotEmpty ? bizMsg : failMsg);
              return;
            }
            final Map? dataMap = (res is Map && res['data'] is Map)
                ? (res['data'] as Map)
                : (res is Map ? res : null);
            final merchantOrderNo =
                (dataMap?['merchantOrderNo'] ?? dataMap?['orderNo'] ?? '')
                    .toString();
            verifySheetKey.currentState?.closeSheet();
            if (context.mounted) {
              // 导航至转账记录已生成页面：通过 GoRouter.maybeOf 探测路由环境，无需使用 try/catch 控制流
              final router = GoRouter.maybeOf(context);
              if (router != null) {
                router.push(
                  '/global-transfer/result',
                  extra: {'merchantOrderNo': merchantOrderNo},
                );
              } else {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => MSXGlobalTransferResultPage(
                      merchantOrderNo: merchantOrderNo,
                      repository: controller.repository,
                    ),
                  ),
                );
              }
            }
          } else {
            verifySheetKey.currentState?.showErrorMsg(failMsg);
          }
        } catch (e) {
          debugPrint(
            '[MSXPurposeStepWidget] submitTransfer error: ${e.runtimeType}',
          );
          String resolvedMsg = errMsg;
          if (e is MSXGlobalTransferValidationException) {
            resolvedMsg = context.mounted
                ? MSXGlobalTransferStrings.tr(context, e.errorKeyOrMessage)
                : e.errorKeyOrMessage;
          } else if (e is MSXJCBizError && e.message.trim().isNotEmpty) {
            resolvedMsg = e.message.trim();
          }
          verifySheetKey.currentState?.showErrorMsg(resolvedMsg);
        }
      },
    );
  }
}

/// 唤起全球速汇谷歌验证码（Google 2FA）底部安全校验弹窗
///
/// 布局严格对齐设计稿 `速汇 · 11 谷歌验证码 · APP.png`：
/// 1. 顶部主标题“谷歌验证码”与右侧关闭按钮 ×
/// 2. 副标题灰色说明文字：“请输入谷歌验证器中的6位验证码以完成安全验证。”
/// 3. 6 格明文数字验证码框（聚焦态白底黑框+绿色光标，未聚焦态浅灰底色无边框）
/// 4. 左对齐绿色“粘贴”操作入口，支持一键提取剪贴板 6 位数字填充
/// 5. 底部双胶囊按钮：“取消”（浅灰底黑字）与“确认”（满 6 位前浅灰禁用态，满 6 位后黑底白字激活态）
Future<void> showGlobalTransferGoogleVerifySheet(
  BuildContext context, {
  GlobalKey<MSXGlobalTransferGoogleVerifySheetState>? sheetKey,
  required ValueChanged<String> onConfirm,
  bool? isGoogleBound,
  VoidCallback? onNavigateToBindGoogle,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    isDismissible: true,
    backgroundColor: context.cvColors().bgFirst,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (sheetContext) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
        ),
        child: MSXGlobalTransferGoogleVerifySheet(
          key: sheetKey,
          onConfirm: onConfirm,
          isGoogleBound: isGoogleBound,
          onNavigateToBindGoogle: onNavigateToBindGoogle,
        ),
      );
    },
  );
}

/// 全球速汇谷歌验证码底部弹窗组件
class MSXGlobalTransferGoogleVerifySheet extends StatefulWidget {
  final ValueChanged<String> onConfirm;
  final bool? isGoogleBound;
  final VoidCallback? onNavigateToBindGoogle;

  const MSXGlobalTransferGoogleVerifySheet({
    Key? key,
    required this.onConfirm,
    this.isGoogleBound,
    this.onNavigateToBindGoogle,
  }) : super(key: key);

  @override
  State<MSXGlobalTransferGoogleVerifySheet> createState() =>
      MSXGlobalTransferGoogleVerifySheetState();
}

class MSXGlobalTransferGoogleVerifySheetState
    extends State<MSXGlobalTransferGoogleVerifySheet> {
  final TextEditingController _pinController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  String _code = '';
  String? _errorMsg;
  bool _isLoading = false;

  /// 判断当前用户是否已绑定谷歌身份验证器（对齐 Web `userInfo?.two_fa_enabled`）
  bool get _hasBoundGoogleAuth {
    if (widget.isGoogleBound != null) {
      return widget.isGoogleBound!;
    }
    final userInfo = MSXUserInfoManager().getUserInfo();
    if (userInfo == null) {
      return true;
    }
    return userInfo.googleAuth == 1;
  }

  @override
  void dispose() {
    _pinController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  /// 展示校验或提交失败错误文案并解除按钮加载锁
  void showErrorMsg(String msg) {
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _errorMsg = msg;
    });
  }

  /// 关闭当前验证码底部弹窗
  void closeSheet() {
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  /// 未绑定谷歌身份验证器时点击“确认”：关闭当前弹窗并跳转到安全中心绑定页
  void _handleGoBindGoogle() {
    closeSheet();
    if (widget.onNavigateToBindGoogle != null) {
      widget.onNavigateToBindGoogle!();
      return;
    }
    MSXSecurityCenterRouters.goFaItemManagementPage(
      context,
      faType: MSXSecurityFaType.ga,
    );
  }

  /// 供外部或粘贴功能直接写入验证码并同步更新状态
  void fillCode(String rawText) {
    final digits = rawText.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return;
    final clipped = digits.length > 6 ? digits.substring(0, 6) : digits;
    _pinController.setText(clipped);
    if (!mounted) return;
    setState(() {
      _code = clipped;
      _errorMsg = null;
    });
  }

  /// 从系统剪贴板读取文本并提取前 6 位数字填充到验证码框
  Future<void> _handlePasteFromClipboard() async {
    if (_isLoading) return;
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text ?? '';
      if (text.isNotEmpty) {
        fillCode(text);
      }
    } catch (e) {
      debugPrint(
        '[MSXGlobalTransferGoogleVerifySheet] clipboard read error: ${e.runtimeType}',
      );
    }
  }

  /// 点击“确认”按钮触发 Google 2FA 提交回调
  void _handleConfirmTap() {
    if (_code.length < 6 || _isLoading) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _errorMsg = null;
    });
    widget.onConfirm(_code);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = MSXAppInfoManager().appInfo?.themeMode == 'dark';

    // 若当前用户未绑定谷歌身份验证器，展示“设置身份验证器App”引导弹窗
    if (!_hasBoundGoogleAuth) {
      return Container(
        padding: EdgeInsets.fromLTRB(
          16,
          24,
          16,
          MediaQuery.of(context).padding.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    MSXGlobalTransferStrings.tr(
                        context, 'stonks_authenticator_app_setup'),
                    style: context.font20().copyWith(
                          fontWeight: MSXFontWeightXT.bold,
                          color: context.cvColors().textFirst,
                        ),
                  ),
                ),
                GestureDetector(
                  key: const Key('google_2fa_close_btn'),
                  onTap: closeSheet,
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      Icons.close,
                      size: 22,
                      color: context.cvColors().textFirst,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              MSXGlobalTransferStrings.tr(
                  context, 'stonks_authenticator_app_bind_required_tip'),
              style: context.font14().copyWith(
                    color: const Color(0xFF86909C),
                    fontWeight: MSXFontWeightXT.regular,
                  ),
            ),
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    key: const Key('google_2fa_cancel_btn'),
                    onTap: closeSheet,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF2B2E33)
                            : const Color(0xFFF2F4F6),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Text(
                        MSXGlobalTransferStrings.tr(context, 'cancel'),
                        style: context.font16().copyWith(
                              fontWeight: MSXFontWeightXT.medium,
                              color: context.cvColors().textFirst,
                            ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    key: const Key('google_2fa_confirm_btn'),
                    onTap: _handleGoBindGoogle,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: context.cvColors().textFirst,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Text(
                        MSXGlobalTransferStrings.tr(context, 'confirm'),
                        style: context.font16().copyWith(
                              fontWeight: MSXFontWeightXT.bold,
                              color: context.cvColors().bgFirst,
                            ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final bool canConfirm = _code.length == 6 && !_isLoading;
    final Color boxFillColor =
        isDark ? const Color(0xFF1E2026) : const Color(0xFFF2F4F6);
    const Color errorColor = Color(0xFFD32F2F);
    const Color pasteGreen = Color(0xFF73C000);

    // 底部弹窗主体布局：包含标题栏、说明文案、6位验证码格子、左对齐粘贴按钮及底部取消/确认双按钮
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        24,
        16,
        MediaQuery.of(context).padding.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. 顶部标题栏：左侧“谷歌验证码”粗体标题，右侧关闭图标 ×
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                MSXGlobalTransferStrings.tr(
                    context, 'google_verification_code'),
                style: context.font20().copyWith(
                      fontWeight: MSXFontWeightXT.bold,
                      color: context.cvColors().textFirst,
                    ),
              ),
              GestureDetector(
                key: const Key('google_2fa_close_btn'),
                onTap: closeSheet,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.close,
                    size: 22,
                    color: context.cvColors().textFirst,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 2. 副标题说明文案：14号次级灰色文本
          Text(
            MSXGlobalTransferStrings.tr(
                context, 'google_verification_code_tip'),
            style: context.font14().copyWith(
                  color: const Color(0xFF86909C),
                  fontWeight: MSXFontWeightXT.regular,
                ),
          ),
          const SizedBox(height: 24),

          // 3. 6 位数字验证码输入区域：聚焦格白底黑框+绿色竖光标，未聚焦格浅灰底色无边框
          LayoutBuilder(
            builder: (context, constraints) {
              final availableWidth =
                  constraints.maxWidth.isFinite ? constraints.maxWidth : 343.0;
              final itemWidth =
                  ((availableWidth - 5 * 10) / 6).clamp(40.0, 52.0);
              final separatorWidth = availableWidth > itemWidth * 6
                  ? (availableWidth - itemWidth * 6) / 5
                  : 8.0;

              final defaultPinTheme = PinTheme(
                width: itemWidth,
                height: 56,
                textStyle: context.font20().copyWith(
                      fontWeight: MSXFontWeightXT.bold,
                      color: context.cvColors().textFirst,
                    ),
                decoration: BoxDecoration(
                  color: boxFillColor,
                  borderRadius: BorderRadius.circular(8),
                  border: _errorMsg != null
                      ? Border.all(color: errorColor, width: 1)
                      : null,
                ),
              );

              final focusedPinTheme = defaultPinTheme.copyWith(
                decoration: BoxDecoration(
                  color: context.cvColors().bgFirst,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _errorMsg != null
                        ? errorColor
                        : context.cvColors().textFirst,
                    width: 1,
                  ),
                ),
              );

              return Directionality(
                textDirection: TextDirection.ltr,
                child: Pinput(
                  key: const Key('google_2fa_pinput'),
                  length: 6,
                  controller: _pinController,
                  focusNode: _focusNode,
                  autofocus: true,
                  obscureText: false,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  separatorBuilder: (_) => SizedBox(width: separatorWidth),
                  defaultPinTheme: defaultPinTheme,
                  focusedPinTheme: focusedPinTheme,
                  submittedPinTheme: defaultPinTheme,
                  cursor: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 2,
                        height: 22,
                        color: const Color(0xFF7ED321),
                      ),
                    ],
                  ),
                  onChanged: (val) {
                    setState(() {
                      _code = val;
                      if (_errorMsg != null) {
                        _errorMsg = null;
                      }
                    });
                  },
                  onCompleted: (val) {
                    setState(() {
                      _code = val;
                    });
                  },
                ),
              );
            },
          ),

          // 错误提示文案：当接口校验失败时在输入框下方展示红字
          if (_errorMsg != null && _errorMsg!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _errorMsg!,
                style: context.font12().copyWith(
                      color: errorColor,
                      fontWeight: MSXFontWeightXT.regular,
                    ),
              ),
            ),

          const SizedBox(height: 16),

          // 4. 左对齐绿色“粘贴”操作入口
          Align(
            alignment: Alignment.centerLeft,
            child: GestureDetector(
              key: const Key('google_2fa_paste_btn'),
              onTap: _handlePasteFromClipboard,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(
                  MSXGlobalTransferStrings.tr(context, 'paste'),
                  style: context.font14().copyWith(
                        color: pasteGreen,
                        fontWeight: MSXFontWeightXT.medium,
                      ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 28),

          // 5. 底部操作按钮行：左侧“取消”浅灰胶囊，右侧“确认”胶囊（未满6位置灰禁用，满6位黑底白字）
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    key: const Key('google_2fa_cancel_btn'),
                    onPressed: closeSheet,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark
                          ? const Color(0xFF2B2E33)
                          : const Color(0xFFF2F4F6),
                      foregroundColor: context.cvColors().textFirst,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      MSXGlobalTransferStrings.tr(context, 'cancel'),
                      style: context.font16().copyWith(
                            fontWeight: MSXFontWeightXT.medium,
                            color: context.cvColors().textFirst,
                          ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    key: const Key('google_2fa_confirm_btn'),
                    onPressed: canConfirm ? _handleConfirmTap : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: canConfirm
                          ? context.cvColors().textFirst
                          : (isDark
                              ? const Color(0xFF2B2E33)
                              : const Color(0xFFF2F4F6)),
                      disabledBackgroundColor: isDark
                          ? const Color(0xFF2B2E33)
                          : const Color(0xFFF2F4F6),
                      foregroundColor: canConfirm
                          ? context.cvColors().bgFirst
                          : (isDark
                              ? const Color(0xFF5C626E)
                              : const Color(0xFF9EA4AF)),
                      disabledForegroundColor: isDark
                          ? const Color(0xFF5C626E)
                          : const Color(0xFF9EA4AF),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      MSXGlobalTransferStrings.tr(context, 'confirm'),
                      style: context.font16().copyWith(
                            fontWeight: canConfirm
                                ? MSXFontWeightXT.bold
                                : MSXFontWeightXT.medium,
                            color: canConfirm
                                ? context.cvColors().bgFirst
                                : (isDark
                                    ? const Color(0xFF5C626E)
                                    : const Color(0xFF9EA4AF)),
                          ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
