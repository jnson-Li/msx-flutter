import 'package:flutter/widgets.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_locales_es_tr.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_locales_id_ms.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_locales_ja_ko.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_locales_th_vi.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';

/// 全球速汇与 XCard 公共文案 11 语种字典及解析工具
///
/// 严格对齐 Web 端 `src/view/global-transfer/data/translater.json` 与 `src/view/xcard/data/translater.json`，
/// 完整覆盖 App 支持的 11 种语言（`zh`、`zh_TW`、`en`、`es`、`id`、`ja`、`ko`、`ms`、`th`、`tr`、`vi`），
/// 未收录语种自动回退至英文/中文，遵守用户可见文案不硬编码的规范。
class MSXGlobalTransferStrings {
  /// App 全量支持的 11 种标准语言编码（对应 `lib/l10n/intl_*.arb`）
  static const List<String> appSupportedLanguageCodes = <String>[
    'zh',
    'zh_TW',
    'en',
    'es',
    'id',
    'ja',
    'ko',
    'ms',
    'th',
    'tr',
    'vi',
  ];

  static const Map<String, Map<String, String>> _localizedValues = {
    'zh': {
      'transfer_history': '转账记录',
      'payer_list': '付款人列表',
      'payee_list': '收款人列表',
      'select_token': '选择代币',
      'search_token': '搜索币种',
      'search_nationality': '搜索国籍',
      'search_country_region': '搜索国家/地区',
      'payee_detail': '收款人详情',
      'payer_detail': '付款人详情',
      'basic_info': '基础信息',
      'payee_id': '收款人ID',
      'payer_id': '付款人ID',
      'currency': '币种',
      'transfer_type': '转账类型',
      'payment_method': '支付方式',
      'bank_transfer': '银行转账',
      'compliance_info': '合规信息',
      'kyc_status': 'KYC状态',
      'approved': '通过',
      'rejected': '未通过',
      'pending': '待审核',
      'bank_info': '银行信息',
      'bank_id': '银行ID',
      'bank_name': '银行',
      'bank_code': '银行代码',
      'branch_name': '分行名称',
      'branch_code': '分行代码',
      'bank_province': '银行所在省/州',
      'bank_city': '银行城市',
      'bank_account': '银行账号',
      'account_type': '账户类型',
      'account_holder': '账户持有人',
      'identity_info': '身份信息',
      'name': '姓名',
      'local_name': '本地语言姓名',
      'gender': '性别',
      'id_type': '证件类型',
      'id_number': '证件号码',
      'birth_date': '出生日期',
      'nationality': '国籍',
      'occupation': '职业',
      'contact_info': '联系方式',
      'email': '邮箱',
      'phone_number': '手机号',
      'address_info': '地址信息',
      'country_region': '国家/地区',
      'region': '区域',
      'province_state': '省/州',
      'city': '城市',
      'detailed_address': '详细地址',
      'postal_code': '邮编',
      'local_language_address': '本地语言地址',
      'status': '状态',
      'rejected_reasons': '未通过原因',
      'copy_success': '复制成功',
      'supplement_compliance_info': '补充合规资料',
      'submit': '去提交',
      'under_review_compliance_info': '正在审核合规资料',
      'under_review': '审核中',
      'processing': '处理中',
      'bank_paying': '银行支付中',
      'transaction_failed': '交易失败',
      'transaction_rejected': '已拒绝',
      'transaction_success': '交易成功',
      'payee': '收款人',
      'payee_account': '收款人账号',
      'payee_bank': '收款银行',
      'remittance_amount': '汇款金额',
      'received_amount': '到账金额',
      'exchange_rate': '汇率',
      'transaction_reference': '交易参考号',
      'remittance_purpose': '汇款用途',
      'transaction_date': '交易日期',
      'error_message': '错误信息',
      'processing_subtitle': '汇款处理中，请耐心等待',
      'completed': '已到账',
      'completed_subtitle': '汇款已到账',
      'failed': '转账失败',
      'failed_subtitle': '汇款失败，请重试或联系客服',
      'know_it': '我知道了',
      'global_transfer': '全球速汇',
      'please_complete_kyc': '请先进行付款人 KYC 认证以使用汇款服务。',
      'go_to_authenticate': '去认证',
      'kyc_under_review': '您的 KYC 认证正在审核中，审核通过后即可使用汇款服务。',
      'kyc_rejected': 'KYC身份认证被拒绝，请按规定再次进行认证',
      'please_complete_sender_kyc': '请先完成汇款人KYC认证',
      'sender_kyc_under_review': '正在审核汇款人kyc,请耐心等待',
      'please_enter_valid_send_amount': '请输入有效的发送金额',
      'please_select_exchange_currency': '请选择兑换的币种',
      'minimum_limit_not_met': '最小限额不能低于',
      'maximum_limit_exceeded': '最大限额不能超过',
      'please_add_payee_first': '请先添加收款人',
      'please_add_sender_first': '请先添加付款人',
      'please_add_first': '请先添加{token}币种的收款人',
      'please_add_sender': '请先添加{token}币种的付款人',
      'please_select_payee': '请选择收款人',
      'please_select_sender': '请选择付款人',
      'payee_kyc_rejected': '该收款人审核未通过，暂不可使用',
      'next_step': '下一步',
      'previous_step': '上一步',
      'confirm_transfer': '确认转账',
      'you_will_send': '您汇出',
      'you_will_receive': '对方收到',
      'exchange_rate_value': '汇率',
      'fee_rate': '费率',
      'fee': '手续费',
      'actual_deduction': '实际扣减',
      'arrival_time': '到账时间',
      'real_time_t_plus_1': '实时-T+1',
      'limit': '限额',
      'insufficient_xcard_balance': '资金账户余额不足',
      'xcard_account_balance': '资金账户可用余额',
      'transfer_info': '转账信息',
      'payer': '付款人',
      'modify': '修改',
      'add_new_payee': '添加新收款人',
      'field_add_new_payee': '添加新付款人',
      'remittance_purpose_info': '汇款目的信息',
      'global_transfer_detail': '全球速汇详情',
      'all': '全部',
      'save_and_next': '保存并继续',
      'save': '保存',
      'transfer_now': '立即转账',
      'view_transfer_history': '查看转账记录',
      'back_to_home': '返回速汇首页',
      'no_records': '暂无记录',
      'order_no': '订单号',
      'reason': '原因',
      'step_currency_and_rate': '币种汇率',
      'step_remittance_info': '汇款信息',
      'step_generate_records': '生成转账记录',
      'quotation_disclaimer': '汇率、费用及到账时间以实际报价为准。',
      'purpose': '汇款目的',
      'purpose_description': '汇款目的说明',
      'purpose_explanation': '解释金融交易或汇款的原因',
      'relationship': '与收款人的关系',
      'relationship_description': '关系说明',
      'relationship_explanation': '付款人与收款人的关系',
      'source_of_fund_description': '来源说明',
      'id_issue_country_explanation': '签发有效身份证件的国家或地区',
      'remark': '附言',
      'please_enter_remark': '请输入附言',
      'remark_explanation': '付款人关于交易的任何额外评论或备注',
      'receive_amount': '收款金额',
      'receive_amount_explanation': '此次交易的收款金额',
      'please_select': '请选择',
      'please_enter': '请输入',
      'purpose_family_support': '家庭支持',
      'purpose_family_expenses': '家庭开支',
      'purpose_living_expenses': '生活费用',
      'purpose_savings': '储蓄',
      'purpose_salary_repatriation': '薪金汇回',
      'purpose_property_purchase': '购置房产',
      'purpose_goods_services': '购买商品/服务',
      'purpose_medical_expenses': '医疗费用',
      'purpose_tuition': '学费',
      'purpose_rent': '租金',
      'purpose_tax_payment': '税款缴纳',
      'purpose_insurance_premium': '保险费缴纳',
      'purpose_other_bills': '其他账单',
      'purpose_business': '商业服务',
      'purpose_travel': '旅行费用',
      'purpose_education': '教育培训',
      'purpose_investment': '投资/资产配置',
      'relationship_self': '本人',
      'relationship_family': '亲属/家人',
      'relationship_friend': '朋友',
      'relationship_business_partner': '业务伙伴',
      'relationship_employee': '雇员/雇主',
      'relationship_service_provider': '服务商',
      'relationship_client': '客户',
      'relationship_supplier': '供应商',
      'relationship_colleague': '同事',
      'relationship_spouse': '配偶',
      'relationship_parent': '父母',
      'relationship_child': '子女',
      'relationship_sibling': '兄弟姐妹',
      'source_salary': '工资收入',
      'source_savings': '个人储蓄',
      'source_business_income': '经营收入',
      'source_investment': '投资收益',
      'source_gift_inheritance': '赠与/继承',
      'source_loan': '借款/贷款',
      'source_property_sale': '资产/房产出售',
      'source_pension': '退休金',
      'payee_info': '收款人信息',
      'payer_info': '付款人信息',
      'kyc_upload_photos': '上传照片',
      'please_ensure_photo_quality': '请确保照片清晰、完整，四角可见，信息无遮挡',
      'passport_photo': '护照个人信息页',
      'id_card_front_photo': '证件正面照片',
      'id_card_back_photo': '证件背面照片',
      'portrait_photo': '人像照片',
      'not_uploaded_yet': '尚未上传照片',
      'choose_photo': '选择照片',
      'select_gender': '请选择性别',
      'male': '男',
      'female': '女',
      'select_birth_date': '请选择出生日期',
      'select_id_type': '请选择证件类型',
      'passport': '护照',
      'id_card': '身份证',
      'submit_btn': '提交',
      'take_photo': '拍照',
      'choose_from_gallery': '从相册选择',
      'cancel': '取消',
      'please_upload_required_photos': '请上传所需证件照片',
      'upload_success': '上传成功',
      'upload_failed_retry': '上传失败，请重试',
      'upload_file_empty': '文件内容不能为空',
      'upload_file_too_large': '文件大小不能超过 50MB',
      'upload_invalid_file_type': '请上传受支持的文件格式',
      'upload_too_frequent': '操作过于频繁，请稍后再试',
      'field_payer_english_name': '付款人英文名字',
      'field_payer_english_surname': '付款人英文姓氏',
      'field_payer_english_address': '付款人英文地址',
      'field_payer_mobile_area_code': '付款人手机区号',
      'field_payee_english_name': '收款人英文名字',
      'field_payee_english_surname': '收款人英文姓氏',
      'field_payee_chinese_name': '收款人中文名字',
      'field_payee_chinese_surname': '收款人中文姓氏',
      'field_payee_english_address': '收款人英文地址',
      'field_payee_mobile_area_code': '收款人手机区号',
      'field_payee_bank_account_type': '收款人银行账户类型',
      'field_payee_id_type': '收款人的证件类型',
      'field_payee_currency': '收款货币',
      'document_expiry_date': '证件有效期',
      'please_select_document_expiry_date': '请选择证件有效期',
      'region_residence': '居住的国家/地区',
      'please_select_nationality': '请选择国籍',
      'please_select_region_residence': '请选择居住的国家/地区',
      'please_select_country': '请选择国家/地区',
      'please_select_area_code': '请选择手机区号',
      'please_select_account_type': '请选择账户类型',
      'please_select_occupation': '请选择职业',
      'personal_account': '个人账户',
      'savings_account': '储蓄账户',
      'current_account': '活期账户',
      'checking_account': '支票账户',
      'work_permit': '工作许可',
      'other': '其他',
      'occupation_pmet': '专业人士/经理/执行人员/技术人员',
      'occupation_blue_collar': '蓝领',
      'occupation_sales_marketing': '销售/市场',
      'occupation_it_security': 'IT/网络安全',
      'occupation_student': '学生',
      'occupation_engineer': '工程师',
      'occupation_customer_service': '客户服务',
      'occupation_business_owner': '企业所有者/自雇人士',
      'occupation_retired': '退休',
      'transfer_submit_failed': '转账提交失败，请稍后重试',
      'network_anomaly': '网络异常，请稍后重试',
      'is_required': '为必填项',
      'field_required': '{name}不能为空',
      'field_min_length': '{name}至少需要{length}个字符',
      'field_max_length': '{name}不能超过{length}个字符',
      'field_invalid': '{name}只允许包含英文字母、拼音、空格',
      'field_format_invalid': '{name}格式不正确',
      'field_payer_mobile_area_code_required': '付款人手机区号不能为空',
      'field_payee_mobile_area_code_required': '收款人手机区号不能为空',
      'field_payee_bank_account_type_invalid': '{name}请输入中文名字',
      'field_payee_bank_account_type_invalid_last_name': '{name}请输入中文姓氏',
      'field_payee_currency_invalid': '只允许输入数字，并且至少要有1位数字',
      'field_payee_currency_invalid_id_card': '不允许输入中国身份证号码格式的字符串',
      'field_payee_currency_invalid_format':
          '只允许输入由英文字母、数字、空格、点（.）、逗号（,）、横杠（-）组成，并且至少1个字符',
      'field_payee_currency_invalid_characters':
          '只允许输入由英文字母、空格、点（.）、逗号（,）、横杠（-）组成，并且至少1个字符',
      'field_payee_currency_invalid_end': '只允许是字母和数字',
      'field_payee_currency_invalid_number_only': '只允许输入由数字组成，且至少有一个数字',
      'field_payee_currency_invalid_format_description':
          '必须是前4位大写字母，第5位固定是0，后6位是大写字母或数字，总共11位',
      'field_payee_currency_invalid_format_description_2':
          '只允许输入字母和数字,且长度至少1个字符',
      'field_payee_currency_invalid_format_description_3':
          '只允许输入英文字母和空格，且至少 1 个字符',
      'field_payee_currency_invalid_format_description_4':
          '只允许输入由字母、数字、空格、点（.）、横杠（-）组成，且至少 1 个字符',
      'transfer_amount_regex_error': '转账金额整数部分可以为空或是任意多个数字，小数部分必须是恰好两个零',
      'fee_rate_cny_id_card_restriction': '收款币种为CNY时，不支持付款人使用中国身份证（可使用护照）',
      'fee_rate_cny_residence_restriction': '收款币种为CNY时，不支持付款人居住地填写中国',
      'id_issue_country': '证件签发国家/地区',
      'load_failed_retry': '数据加载失败，请点击重试',
      'retry': '重试',
      'save_success': '信息保存成功',
      'save_failed_retry': '保存失败，请稍后重试',
      'sender_source_of_fund': '汇款人资金来源',
      'sender_source_of_fund_explanation': '解释汇款人的资金来源',
      'google_verification_code': '谷歌验证码',
      'google_verification_code_tip': '请输入谷歌验证器中的6位验证码以完成安全验证。',
      'auth_code_invalid': '验证码无效，请检查后重试',
      'auth_request_failed': '操作未完成，请重试',
      'paste': '粘贴',
      'confirm': '确认',
      'transfer_record_generated': '转账记录已生成',
      'transfer_record_generated_subtitle': '汇款正在处理中，\n可在转账记录中查看最新状态。',
      'remittance_summary': '汇款摘要',
      'estimated_received_amount': '预计到账金额',
      'transaction_exchange_rate': '交易汇率',
      'summary_disclaimer': '金额、汇率及手续费均为示例，实际以报价为准。',
      'view_this_transfer_detail': '查看本次转账详情',
      'back_to_global_transfer': '返回全球速汇',
      'transfer_detail_title': '转账详情',
      'submit_compliance_documents': '提交合规资料',
      'transfer_failed_need_compliance_documents': '转账失败，需补充合规资料信息文件',
      'field_remitter_info': '汇款人信息',
      'field_payee_info': '收款人信息',
      'submit_success': '提交成功',
      'submit_failed': '提交失败',
      'xcard_step_set_pin_spaced': '设置 PIN',
      'xcard_pin_bank_hint': '这是您的银行卡 PIN 码，请记住。',
      'xcard_pin_atm_hint': '如果 ATM 仅支持四位数，请输入前四位。',
      'xcard_activation_email_link_hint': '请通过邮件中的激活链接进行确认',
      'stonks_payment_settings': '支付设置',
      'stonks_pin_code': 'Xcard支付密码',
      'stonks_pin_free_payment_limit': '免密支付额度',
      'stonks_change_pin_code': '修改Xcard支付密码',
      'stonks_email_verification_code_input': '请输入邮件收到的验证码',
      'stonks_change_bankcard_pin': '修改您的银行卡Xcard支付密码',
      'stonks_pin_rule_length': '6位数字',
      'stonks_pin_rule_complexity': '不能是连续或重复的简单密码',
      'stonks_pin_atm_4_digit_tip': '如果ATM仅支持四位数，请输入前四位。',
      'stonks_input_new_pin': '输入新Xcard支付密码',
      'stonks_confirm_new_pin': '再次确认新Xcard支付密码',
      'stonks_pin_not_match': '两次Xcard支付密码输入不一致',
      'stonks_pin_change_success': '新Xcard支付密码修改成功',
      'stonks_set_pin_free_payment_limit': '设置免密支付额度',
      'stonks_pin_free_payment_limit_tip': '请根据消费习惯设置，超出额度需输入PIN。',
      'stonks_pin_free_payment_limit_label': '设置免密支付额度：',
      'stonks_amount_out_of_range': '输入金额超出范围',
      'stonks_pin_free_payment_limit_success': '免密额度修改成功',
      'stonks_enter_limit_amount': '请输入额度',
      'stonks_send_code': '发送验证码',
      'stonks_resend_code': '重新发送',
      'stonks_code_sent_success': '验证码已发送',
      'stonks_authenticator_app_setup': '设置身份验证器App',
      'stonks_authenticator_app_bind_required_tip':
          '此操作需要先绑定身份验证器App，是否前往绑定身份验证器App',
      'xcard_contact_support_unfreeze': '联系客服解冻',
      'xcard_unfreeze_prompt_title': '卡片解冻提示',
      'xcard_unfreeze_contact_support_desc':
          '当前卡片已处于冻结状态，暂不支持自助解冻。如需恢复使用，请联系在线客服申请解冻。',
      'xcard_recharge_min_amount_usdt': '充值金额不能小于最小充值金额 {amount} USDT',
      'xcard_recharge_max_amount_usdt': '充值金额不能大于最大充值金额 {amount} USDT',
      'xcard_operation_failed_retry': '操作失败，请稍后重试',
      'xcard_auth_status': '授权',
      'xcard_auth_type': '授权',
      'xcard_cardholder': '持卡人',
      'xcard_set_cardholder': '设置持卡人',
      'xcard_cardholder_last_name': '姓氏',
      'xcard_cardholder_first_name': '名字',
      'xcard_input_cardholder_last_name': '请输入持卡人的姓氏',
      'xcard_input_cardholder_first_name': '请输入持卡人的名字',
      'xcard_cardholder_name_required': '请输入持卡人的姓氏和名字',
      'xcard_cardholder_name_invalid': '持卡人姓名仅支持中文、英文、日文、韩文，姓/名各最多16个字符',
      'xcard_cardholder_name_script_mismatch': '姓氏和名字请使用同一种语言',
      'xcard_cardholder_detail_fetch_failed': '获取持卡人信息失败，请稍后重试',
      'xcard_operation_success': '操作成功',
      'xcard_complete': '完成',
      'xcard_set_btn': '设置',
      'xcard_blocked': '已锁卡',
      'more': '更多',
      'bank_full_name': '银行名称',
      'rejected_reasons_colon': '未通过原因：',
      'id_photo': '证件照片',
      'id_photo_front': '证件正面',
      'id_photo_back': '证件背面',
      'xcard_validity_period': '有效期',
      'xcard_recharge_btn': '充值',
      'xcard_activate_card_btn': '激活卡片',
      'xcard_status_normal_label': '正常',
      'xcard_status_unactivated_label': '未激活',
      'xcard_available_balance': '可用余额',
      'xcard_single_transaction_limit': '单笔交易额度',
      'xcard_verify_google_view_holder_desc': '请输入谷歌验证码以查看持卡人姓名。',
      'xcard_virtual_card': '虚拟卡',
      'xcard_subscribe_card': '订阅卡',
      'xcard_err_load_card_details': '加载卡片详情失败，请稍后重试',
      'xcard_err_card_number_required': '卡号不能为空',
      'xcard_err_verify_failed_retry': '验证失败，请重试',
      'xcard_err_holder_info_missing': '持卡人信息缺失',
      'xcard_err_merchant_order_missing': '商户订单号缺失',
      'xcard_err_shipping_first_name_required': '请输入收件人名字',
      'xcard_feature_not_available': '暂不支持此功能',
      'xcard_country_code_label': '国家区号',
      'xcard_select_this_bin': '选择此 BIN',
    },
    'zh_TW': {
      'transfer_history': '轉帳記錄',
      'payer_list': '付款人列表',
      'payee_list': '收款人列表',
      'select_token': '選擇代幣',
      'search_token': '搜尋幣種',
      'search_nationality': '搜尋國籍',
      'search_country_region': '搜尋國家／地區',
      'payee_detail': '收款人詳情',
      'payer_detail': '付款人詳情',
      'basic_info': '基本資訊',
      'payee_id': '收款人ID',
      'payer_id': '付款人ID',
      'currency': '幣種',
      'transfer_type': '轉帳類型',
      'payment_method': '付款方式',
      'bank_transfer': '銀行轉帳',
      'compliance_info': '合規資訊',
      'kyc_status': 'KYC 狀態',
      'approved': '通過',
      'rejected': '未通過',
      'pending': '待審核',
      'bank_info': '銀行資訊',
      'bank_id': '銀行 ID',
      'bank_name': '銀行',
      'bank_code': '銀行代碼',
      'branch_name': '分行名稱',
      'branch_code': '分行代碼',
      'bank_province': '銀行所在省／州',
      'bank_city': '銀行城市',
      'bank_account': '銀行帳號',
      'account_type': '帳戶類型',
      'account_holder': '帳戶持有人',
      'identity_info': '身份資訊',
      'name': '姓名',
      'local_name': '本地語言姓名',
      'gender': '性別',
      'id_type': '證件類型',
      'id_number': '證件號碼',
      'birth_date': '出生日期',
      'nationality': '國籍',
      'occupation': '職業',
      'contact_info': '聯絡方式',
      'email': '電子郵件',
      'phone_number': '手機號碼',
      'address_info': '地址資訊',
      'country_region': '國家／地區',
      'region': '區域',
      'province_state': '省／州',
      'city': '城市',
      'detailed_address': '詳細地址',
      'postal_code': '郵遞區號',
      'local_language_address': '本地語言地址',
      'status': '狀態',
      'rejected_reasons': '未通過原因',
      'copy_success': '複製成功',
      'supplement_compliance_info': '補充合規資料',
      'submit': '前往提交',
      'under_review_compliance_info': '正在審核合規資料',
      'under_review': '審核中',
      'processing': '處理中',
      'bank_paying': '銀行支付中',
      'transaction_failed': '交易失敗',
      'transaction_rejected': '已拒絕',
      'transaction_success': '交易成功',
      'payee': '收款人',
      'payee_account': '收款人帳號',
      'payee_bank': '收款銀行',
      'remittance_amount': '匯款金額',
      'received_amount': '到帳金額',
      'exchange_rate': '交易匯率',
      'transaction_reference': '交易參考號',
      'remittance_purpose': '匯款用途',
      'transaction_date': '交易日期',
      'error_message': '錯誤資訊',
      'processing_subtitle': '匯款處理中，請耐心等待',
      'completed': '已到帳',
      'completed_subtitle': '匯款已到帳',
      'failed': '轉帳失敗',
      'failed_subtitle': '匯款失敗，請重試或聯絡客服',
      'know_it': '我知道了',
      'global_transfer': '全球速匯',
      'please_complete_kyc': '請先完成付款人 KYC 認證以使用匯款服務。',
      'go_to_authenticate': '前往認證',
      'kyc_under_review': '您的 KYC 認證正在審核中，通過後即可使用匯款服務',
      'kyc_rejected': 'KYC 身份認證被拒絕，請依規定重新認證',
      'please_complete_sender_kyc': '請先完成匯款人 KYC 認證',
      'sender_kyc_under_review': '正在審核匯款人 KYC，請耐心等待',
      'please_enter_valid_send_amount': '請輸入有效的發送金額',
      'please_select_exchange_currency': '請選擇兌換的幣種',
      'minimum_limit_not_met': '最小限額不能低於',
      'maximum_limit_exceeded': '最大限額不能超過',
      'please_add_payee_first': '請先新增收款人',
      'please_add_sender_first': '請先新增付款人',
      'please_add_first': '請先新增 {token} 幣種的收款人',
      'please_add_sender': '請先新增 {token} 幣種的付款人',
      'please_select_payee': '請選擇收款人',
      'please_select_sender': '請選擇付款人',
      'payee_kyc_rejected': '該收款人審核未通過，暫不可使用',
      'next_step': '下一步',
      'previous_step': '上一步',
      'confirm_transfer': '確認轉帳',
      'you_will_send': '您將發送',
      'you_will_receive': '預計您將收到',
      'exchange_rate_value': '匯率',
      'fee_rate': '手續費率',
      'fee': '手續費',
      'actual_deduction': '實際扣減',
      'arrival_time': '到帳時間',
      'real_time_t_plus_1': '即時／T+1',
      'limit': '限額：',
      'insufficient_xcard_balance': '資金帳戶餘額不足',
      'xcard_account_balance': '資金帳戶餘額：',
      'transfer_info': '轉帳資訊',
      'payer': '付款人',
      'modify': '修改',
      'add_new_payee': '新增收款人',
      'field_add_new_payee': '新增付款人',
      'remittance_purpose_info': '匯款目的資訊',
      'global_transfer_detail': '速匯詳情',
      'all': '全部',
      'save_and_next': '儲存並繼續',
      'save': '儲存',
      'transfer_now': '立即轉帳',
      'view_transfer_history': '查看轉帳記錄',
      'back_to_home': '返回速匯首頁',
      'no_records': '暫無記錄',
      'order_no': '訂單號',
      'reason': '原因',
      'step_currency_and_rate': '幣種匯率',
      'step_remittance_info': '匯款資訊',
      'step_generate_records': '生成轉帳記錄',
      'quotation_disclaimer': '匯率、費用及到帳時間以實際報價為準。',
      'purpose': '匯款目的',
      'purpose_description': '匯款目的說明',
      'purpose_explanation': '說明金融交易或匯款原因',
      'relationship': '與收款人的關係',
      'relationship_description': '關係說明',
      'relationship_explanation': '付款人與收款人的關係',
      'source_of_fund_description': '來源說明',
      'id_issue_country_explanation': '簽發有效身分證件的國家或地區',
      'remark': '附言',
      'please_enter_remark': '請輸入附言',
      'remark_explanation': '付款人對交易的任何補充說明或備註',
      'receive_amount': '收款金額',
      'receive_amount_explanation': '此次交易的收款金額',
      'please_select': '請選擇',
      'please_enter': '請輸入',
      'purpose_family_support': '家庭支持',
      'purpose_family_expenses': '家庭開支',
      'purpose_living_expenses': '生活費用',
      'purpose_savings': '儲蓄',
      'purpose_salary_repatriation': '薪金匯回',
      'purpose_property_purchase': '購置房產',
      'purpose_goods_services': '購買商品/服務',
      'purpose_medical_expenses': '醫療費用',
      'purpose_tuition': '學費',
      'purpose_rent': '租金',
      'purpose_tax_payment': '稅款繳納',
      'purpose_insurance_premium': '保險費繳納',
      'purpose_other_bills': '其他帳單',
      'purpose_business': '商業服務',
      'purpose_travel': '旅行費用',
      'purpose_education': '教育培訓',
      'purpose_investment': '投資/資產配置',
      'relationship_self': '本人',
      'relationship_family': '親屬/家人',
      'relationship_friend': '朋友',
      'relationship_business_partner': '業務夥伴',
      'relationship_employee': '僱員/雇主',
      'relationship_service_provider': '服務商',
      'relationship_client': '客戶',
      'relationship_supplier': '供應商',
      'relationship_colleague': '同事',
      'relationship_spouse': '配偶',
      'relationship_parent': '父母',
      'relationship_child': '子女',
      'relationship_sibling': '兄弟姐妹',
      'source_salary': '工資收入',
      'source_savings': '個人儲蓄',
      'source_business_income': '經營收入',
      'source_investment': '投資收益',
      'source_gift_inheritance': '贈與/繼承',
      'source_loan': '借款/貸款',
      'source_property_sale': '資產/房產出售',
      'source_pension': '退休金',
      'payee_info': '收款人資訊',
      'payer_info': '付款人資訊',
      'kyc_upload_photos': '上傳照片',
      'please_ensure_photo_quality': '請確保照片清晰、完整，四角可見，資訊無遮擋',
      'passport_photo': '護照照片',
      'id_card_front_photo': '證件正面照片',
      'id_card_back_photo': '證件背面照片',
      'portrait_photo': '人像照片',
      'not_uploaded_yet': '尚未上傳照片',
      'choose_photo': '選擇照片',
      'select_gender': '請選擇性別',
      'male': '男',
      'female': '女',
      'select_birth_date': '請選擇出生日期',
      'select_id_type': '請選擇證件類型',
      'passport': '護照',
      'id_card': '身分證',
      'submit_btn': '提交',
      'take_photo': '拍照',
      'choose_from_gallery': '從相簿選擇',
      'cancel': '取消',
      'please_upload_required_photos': '請上傳所需證件照片',
      'upload_success': '上傳成功',
      'upload_failed_retry': '上傳失敗，請重試',
      'upload_file_empty': '檔案內容不能為空',
      'upload_file_too_large': '檔案大小不能超過 50MB',
      'upload_invalid_file_type': '請上傳支援的檔案格式',
      'upload_too_frequent': '操作過於頻繁，請稍後再試',
      'field_payer_english_name': '付款人英文名字',
      'field_payer_english_surname': '付款人英文姓氏',
      'field_payer_english_address': '付款人英文地址',
      'field_payer_mobile_area_code': '付款人手機區號',
      'field_payee_english_name': '收款人英文名字',
      'field_payee_english_surname': '收款人英文姓氏',
      'field_payee_chinese_name': '收款人中文名字',
      'field_payee_chinese_surname': '收款人中文姓氏',
      'field_payee_english_address': '收款人英文地址',
      'field_payee_mobile_area_code': '收款人手機區號',
      'field_payee_bank_account_type': '收款人銀行帳戶類型',
      'field_payee_id_type': '收款人的證件類型',
      'field_payee_currency': '收款貨幣',
      'document_expiry_date': '證件有效期限',
      'please_select_document_expiry_date': '請選擇證件有效期限',
      'region_residence': '居住的國家／地區',
      'please_select_nationality': '請選擇國籍',
      'please_select_region_residence': '請選擇居住的國家／地區',
      'please_select_country': '請選擇國家/地區',
      'please_select_area_code': '請選擇手機區號',
      'please_select_account_type': '請選擇帳戶類型',
      'please_select_occupation': '請選擇職業',
      'personal_account': '個人帳戶',
      'savings_account': '儲蓄帳戶',
      'current_account': '活期帳戶',
      'checking_account': '支票帳戶',
      'work_permit': '工作許可證',
      'other': '其他',
      'occupation_pmet': '專業人士、經理、執行人員和技術人員 (PMET)',
      'occupation_blue_collar': '藍領員工',
      'occupation_sales_marketing': '銷售／市場營銷人員',
      'occupation_it_security': 'IT／網絡安全人員',
      'occupation_student': '學生',
      'occupation_engineer': '工程師',
      'occupation_customer_service': '客戶服務人員',
      'occupation_business_owner': '企業主',
      'occupation_retired': '退休人員',
      'transfer_submit_failed': '轉帳提交失敗，請稍後重試',
      'network_anomaly': '網路異常，請稍後重試',
      'is_required': '為必填項',
      'field_required': '{name} 不可為空',
      'field_min_length': '{name} 至少需 {length} 個字元',
      'field_max_length': '{name} 不可超過 {length} 個字元',
      'field_invalid': '{name} 只允許包含英文字母、拼音與空格',
      'field_format_invalid': '{name} 格式不正確',
      'field_payer_mobile_area_code_required': '付款人手機區號不能為空',
      'field_payee_mobile_area_code_required': '收款人手機區號不能為空',
      'field_payee_bank_account_type_invalid': '{name}請輸入中文名字',
      'field_payee_bank_account_type_invalid_last_name': '{name}請輸入中文姓氏',
      'field_payee_currency_invalid': '只允許輸入數字，且至少需 1 位數字',
      'field_payee_currency_invalid_id_card': '不允許輸入中國身分證號碼格式的字串',
      'field_payee_currency_invalid_format':
          '只允許輸入由英文字母、數字、空格、點（.）、逗號（,）、橫槓（-）組成，且至少 1 個字元',
      'field_payee_currency_invalid_characters':
          '只允許輸入由英文字母、空格、點（.）、逗號（,）、橫槓（-）組成，且至少 1 個字元',
      'field_payee_currency_invalid_end': '只允許為字母和數字',
      'field_payee_currency_invalid_number_only': '只允許輸入由數字組成，且至少有 1 個數字',
      'field_payee_currency_invalid_format_description':
          '必須是前 4 位大寫字母，第 5 位固定為 0，後 6 位為大寫字母或數字，總共 11 位',
      'field_payee_currency_invalid_format_description_2':
          '只允許輸入字母和數字，且長度至少 1 個字元',
      'field_payee_currency_invalid_format_description_3':
          '只允許輸入英文字母和空格，且至少 1 個字元',
      'field_payee_currency_invalid_format_description_4':
          '只允許輸入由字母、數字、空格、點（.）、橫槓（-）組成，且至少 1 個字元',
      'transfer_amount_regex_error': '轉帳金額整數部分可以為空或是任意多個數字，小數部分必須是恰好兩個零',
      'fee_rate_cny_id_card_restriction': '收款幣種為CNY時，不支援付款人使用中國身分證（可使用護照）',
      'fee_rate_cny_residence_restriction': '收款幣種為CNY時，不支援付款人居住地填寫中國',
      'id_issue_country': '證件簽發國家／地區',
      'load_failed_retry': '資料載入失敗，請點擊重試',
      'retry': '重試',
      'save_success': '資訊儲存成功',
      'save_failed_retry': '儲存失敗，請稍後重試',
      'sender_source_of_fund': '匯款人資金來源',
      'sender_source_of_fund_explanation': '說明匯款人的資金來源',
      'google_verification_code': '谷歌驗證碼',
      'google_verification_code_tip': '請輸入谷歌驗證器中的6位驗證碼以完成安全驗證。',
      'auth_code_invalid': '驗證碼無效，請檢查後重試',
      'auth_request_failed': '操作未完成，請重試',
      'paste': '貼上',
      'confirm': '確認',
      'transfer_record_generated': '轉帳記錄已生成',
      'transfer_record_generated_subtitle': '匯款正在處理中，\n可在轉帳記錄中查看最新狀態。',
      'remittance_summary': '匯款摘要',
      'estimated_received_amount': '預計到帳金額',
      'transaction_exchange_rate': '交易匯率',
      'summary_disclaimer': '金額、匯率及手續費均為示例，實際以報價為準。',
      'view_this_transfer_detail': '查看本次轉帳詳情',
      'back_to_global_transfer': '返回全球速匯',
      'transfer_detail_title': '轉帳詳情',
      'submit_compliance_documents': '提交合規資料',
      'transfer_failed_need_compliance_documents': '轉帳失敗，需補充合規資料文件',
      'field_remitter_info': '匯款人信息',
      'field_payee_info': '收款人信息',
      'submit_success': '提交成功',
      'submit_failed': '提交失敗',
      'xcard_step_set_pin_spaced': '設置 PIN',
      'xcard_pin_bank_hint': '這是您的銀行卡 PIN 碼，請記住。',
      'xcard_pin_atm_hint': '如果 ATM 僅支持四位數，請輸入前四位。',
      'xcard_activation_email_link_hint': '請通過郵件中的激活鏈接進行確認',
      'stonks_payment_settings': '支付設置',
      'stonks_pin_code': 'Xcard支付密碼',
      'stonks_pin_free_payment_limit': '免密支付額度',
      'stonks_change_pin_code': '修改Xcard支付密碼',
      'stonks_email_verification_code_input': '請輸入郵件收到的驗證碼',
      'stonks_change_bankcard_pin': '修改您的銀行卡Xcard支付密碼',
      'stonks_pin_rule_length': '6位數字',
      'stonks_pin_rule_complexity': '不能是連續或重複的簡單密碼',
      'stonks_pin_atm_4_digit_tip': '如果ATM僅支持四位數，請輸入前四位。',
      'stonks_input_new_pin': '輸入新Xcard支付密碼',
      'stonks_confirm_new_pin': '再次確認新Xcard支付密碼',
      'stonks_pin_not_match': '兩次Xcard支付密碼輸入不一致',
      'stonks_pin_change_success': '新Xcard支付密碼修改成功',
      'stonks_set_pin_free_payment_limit': '設置免密支付額度',
      'stonks_pin_free_payment_limit_tip': '請根據消費習慣設置，超出額度需輸入PIN。',
      'stonks_pin_free_payment_limit_label': '設置免密支付額度：',
      'stonks_amount_out_of_range': '輸入金額超出範圍',
      'stonks_pin_free_payment_limit_success': '免密額度修改成功',
      'stonks_enter_limit_amount': '請輸入額度',
      'stonks_send_code': '發送驗證碼',
      'stonks_resend_code': '重新發送',
      'stonks_code_sent_success': '驗證碼已發送',
      'stonks_authenticator_app_setup': '設定身份驗證器App',
      'stonks_authenticator_app_bind_required_tip':
          '此操作需先綁定身份驗證器App，是否前往綁定身份驗證器App',
      'xcard_contact_support_unfreeze': '聯繫客服解凍',
      'xcard_unfreeze_prompt_title': '卡片解凍提示',
      'xcard_unfreeze_contact_support_desc':
          '目前卡片已處於凍結狀態，暫不支援自助解凍。如需恢復使用，請聯繫線上客服申請解凍。',
      'xcard_recharge_min_amount_usdt': '儲值金額不能小於最小儲值金額 {amount} USDT',
      'xcard_recharge_max_amount_usdt': '儲值金額不能大於最大儲值金額 {amount} USDT',
      'xcard_operation_failed_retry': '操作失敗，請稍後重試',
      'xcard_auth_status': '授權',
      'xcard_auth_type': '授權',
      'xcard_cardholder': '持卡人',
      'xcard_set_cardholder': '設置持卡人',
      'xcard_cardholder_last_name': '姓氏',
      'xcard_cardholder_first_name': '名字',
      'xcard_input_cardholder_last_name': '請輸入持卡人的姓氏',
      'xcard_input_cardholder_first_name': '請輸入持卡人的名字',
      'xcard_cardholder_name_required': '請輸入持卡人的姓氏和名字',
      'xcard_cardholder_name_invalid': '持卡人姓名僅支援中文、英文、日文、韓文，姓/名各最多16個字元',
      'xcard_cardholder_name_script_mismatch': '姓氏和名字請使用同一種語言',
      'xcard_cardholder_detail_fetch_failed': '獲取持卡人資訊失敗，請稍後重試',
      'xcard_operation_success': '操作成功',
      'xcard_complete': '完成',
      'xcard_set_btn': '設置',
      'xcard_blocked': '已鎖卡',
      'more': '更多',
      'bank_full_name': '銀行名稱',
      'rejected_reasons_colon': '未通過原因：',
      'id_photo': '證件照片',
      'id_photo_front': '證件正面',
      'id_photo_back': '證件背面',
      'xcard_validity_period': '有效期',
      'xcard_recharge_btn': '充值',
      'xcard_activate_card_btn': '啟用卡片',
      'xcard_status_normal_label': '正常',
      'xcard_status_unactivated_label': '未啟用',
      'xcard_available_balance': '可用餘額',
      'xcard_single_transaction_limit': '單筆交易額度',
      'xcard_verify_google_view_holder_desc': '請輸入谷歌驗證碼以查看持卡人姓名。',
      'xcard_virtual_card': '虛擬卡',
      'xcard_subscribe_card': '訂閱卡',
      'xcard_err_load_card_details': '載入卡片詳情失敗，請稍後重試',
      'xcard_err_card_number_required': '卡號不能為空',
      'xcard_err_verify_failed_retry': '驗證失敗，請重試',
      'xcard_err_holder_info_missing': '持卡人資訊缺失',
      'xcard_err_merchant_order_missing': '商戶訂單號缺失',
      'xcard_err_shipping_first_name_required': '請輸入收件人名字',
      'xcard_feature_not_available': '暫不支援此功能',
      'xcard_country_code_label': '國家區號',
      'xcard_select_this_bin': '選擇此 BIN',
    },
    'en': {
      'transfer_history': 'Transfer History',
      'payer_list': 'Payer List',
      'payee_list': 'Payee List',
      'select_token': 'Select Token',
      'search_token': 'Search Currency',
      'search_nationality': 'Search Nationality',
      'search_country_region': 'Search Country/Region',
      'payee_detail': 'Payee Detail',
      'payer_detail': 'Payer Detail',
      'basic_info': 'Basic Info',
      'payee_id': 'Payee ID',
      'payer_id': 'Payer ID',
      'currency': 'Currency',
      'transfer_type': 'Transfer Type',
      'payment_method': 'Payment Method',
      'bank_transfer': 'Bank Transfer',
      'compliance_info': 'Compliance Info',
      'kyc_status': 'KYC Status',
      'approved': 'Approved',
      'rejected': 'Rejected',
      'pending': 'Pending',
      'bank_info': 'Bank Info',
      'bank_id': 'Bank ID',
      'bank_name': 'Bank',
      'bank_code': 'Bank Code',
      'branch_name': 'Branch Name',
      'branch_code': 'Branch Code',
      'bank_province': 'Bank Province/State',
      'bank_city': 'Bank City',
      'bank_account': 'Bank Account',
      'account_type': 'Account Type',
      'account_holder': 'Account Holder',
      'identity_info': 'Identity Info',
      'name': 'Name',
      'local_name': 'Local Language Name',
      'gender': 'Gender',
      'id_type': 'ID Type',
      'id_number': 'ID Number',
      'birth_date': 'Date of Birth',
      'nationality': 'Nationality',
      'occupation': 'Occupation',
      'contact_info': 'Contact Info',
      'email': 'Email',
      'phone_number': 'Phone Number',
      'address_info': 'Address Info',
      'country_region': 'Country/Region',
      'region': 'Region',
      'province_state': 'Province/State',
      'city': 'City',
      'detailed_address': 'Address',
      'postal_code': 'Postal Code',
      'local_language_address': 'Local Language Address',
      'status': 'Status',
      'rejected_reasons': 'Rejection Reason',
      'copy_success': 'Copied Successfully',
      'supplement_compliance_info': 'Submit Compliance Info',
      'submit': 'Submit',
      'under_review_compliance_info': 'Compliance info under review',
      'under_review': 'Under Review',
      'processing': 'Processing',
      'bank_paying': 'Bank Paying',
      'transaction_failed': 'Failed',
      'transaction_rejected': 'Rejected',
      'transaction_success': 'Success',
      'payee': 'Payee',
      'payee_account': 'Payee Account',
      'payee_bank': 'Payee Bank',
      'remittance_amount': 'Remit Amount',
      'received_amount': 'Receive Amount',
      'exchange_rate': 'Exchange Rate',
      'transaction_reference': 'Reference No.',
      'remittance_purpose': 'Purpose of Remittance',
      'transaction_date': 'Transaction Date',
      'error_message': 'Error Message',
      'processing_subtitle': 'Transfer in progress, please wait',
      'completed': 'Completed',
      'completed_subtitle': 'Transfer completed',
      'failed': 'Transfer Failed',
      'failed_subtitle': 'Transfer failed, please retry or contact support',
      'know_it': 'OK',
      'global_transfer': 'Global Remit',
      'please_complete_kyc':
          'Please complete sender KYC first to use remittance services.',
      'go_to_authenticate': 'Authenticate',
      'kyc_under_review': 'Your KYC is under review.',
      'kyc_rejected': 'KYC verification rejected, please re-authenticate.',
      'please_complete_sender_kyc': 'Please complete sender KYC first',
      'sender_kyc_under_review': 'Sender KYC is under review, please wait',
      'please_enter_valid_send_amount': 'Please enter a valid send amount',
      'please_select_exchange_currency': 'Please select exchange currency',
      'minimum_limit_not_met': 'The minimum limit cannot be lower than',
      'maximum_limit_exceeded': 'The maximum limit cannot exceed',
      'please_add_payee_first': 'Please add a payee first',
      'please_add_sender_first': 'Please add a payer first',
      'please_add_first': 'Please add a payee for the {token} currency first',
      'please_add_sender': 'Please add a sender for the {token} currency first',
      'please_select_payee': 'Please select a payee',
      'please_select_sender': 'Please select a payer',
      'payee_kyc_rejected': 'This payee was rejected and cannot be used',
      'next_step': 'Next',
      'previous_step': 'Previous',
      'confirm_transfer': 'Confirm Transfer',
      'you_will_send': 'You will send',
      'you_will_receive': 'Recipient gets',
      'exchange_rate_value': 'Exchange Rate',
      'fee_rate': 'Fee Rate',
      'fee': 'Fee',
      'actual_deduction': 'Total Deduction',
      'arrival_time': 'Arrival Time',
      'real_time_t_plus_1': 'Real-time ~ T+1',
      'limit': 'Limit',
      'insufficient_xcard_balance': 'Insufficient fund balance',
      'xcard_account_balance': 'Available Fund Balance',
      'transfer_info': 'Transfer Info',
      'payer': 'Payer',
      'modify': 'Modify',
      'add_new_payee': 'Add New Payee',
      'field_add_new_payee': 'Add New Payer',
      'remittance_purpose_info': 'Purpose of Remittance',
      'global_transfer_detail': 'Global Remit Detail',
      'all': 'All',
      'save_and_next': 'Save and Continue',
      'save': 'Save',
      'transfer_now': 'Transfer Now',
      'view_transfer_history': 'View History',
      'back_to_home': 'Back to Home',
      'no_records': 'No records found',
      'order_no': 'Order No',
      'reason': 'Reason',
      'step_currency_and_rate': 'Currency Rate',
      'step_remittance_info': 'Remittance Info',
      'step_generate_records': 'Generate Records',
      'quotation_disclaimer':
          'Exchange rates, fees, and arrival times are subject to actual quotes.',
      'purpose': 'Remittance Purpose',
      'purpose_description': 'Purpose Description',
      'purpose_explanation':
          'Explain the reason for financial transaction or remittance',
      'relationship': 'Relationship with Payee',
      'relationship_description': 'Relationship Description',
      'relationship_explanation': 'Relationship between sender and payee',
      'source_of_fund_description': 'Source Description',
      'id_issue_country_explanation':
          'Country or region where the ID document was issued',
      'remark': 'Remarks',
      'please_enter_remark': 'Please enter remarks',
      'remark_explanation':
          'Any additional comments or notes about the transaction from sender',
      'receive_amount': 'Receive Amount',
      'receive_amount_explanation': 'Receiving amount for this transaction',
      'please_select': 'Please select',
      'please_enter': 'Please enter',
      'purpose_family_support': 'Family Support',
      'purpose_family_expenses': 'Family Expenses',
      'purpose_living_expenses': 'Living Expenses',
      'purpose_savings': 'Savings',
      'purpose_salary_repatriation': 'Salary Repatriation',
      'purpose_property_purchase': 'Property Purchase',
      'purpose_goods_services': 'Purchase of Goods/Services',
      'purpose_medical_expenses': 'Medical Expenses',
      'purpose_tuition': 'Tuition Fees',
      'purpose_rent': 'Rent',
      'purpose_tax_payment': 'Tax Payment',
      'purpose_insurance_premium': 'Insurance Premium',
      'purpose_other_bills': 'Other Bills',
      'purpose_business': 'Business Services',
      'purpose_travel': 'Travel Expenses',
      'purpose_education': 'Education & Training',
      'purpose_investment': 'Investment',
      'relationship_self': 'Self',
      'relationship_family': 'Family/Relatives',
      'relationship_friend': 'Friend',
      'relationship_business_partner': 'Business Partner',
      'relationship_employee': 'Employee/Employer',
      'relationship_service_provider': 'Service Provider',
      'relationship_client': 'Client',
      'relationship_supplier': 'Supplier',
      'relationship_colleague': 'Colleague',
      'relationship_spouse': 'Spouse',
      'relationship_parent': 'Parent',
      'relationship_child': 'Child',
      'relationship_sibling': 'Sibling',
      'source_salary': 'Salary',
      'source_savings': 'Savings',
      'source_business_income': 'Business Income',
      'source_investment': 'Investment Income',
      'source_gift_inheritance': 'Gift/Inheritance',
      'source_loan': 'Loan',
      'source_property_sale': 'Sale of Property/Assets',
      'source_pension': 'Pension',
      'payee_info': 'Payee Info',
      'payer_info': 'Payer Info',
      'kyc_upload_photos': 'Upload Photos',
      'please_ensure_photo_quality':
          'Please ensure photos are clear, complete, all four corners visible, and details unblocked.',
      'passport_photo': 'Passport Information Page',
      'id_card_front_photo': 'ID Card Front Photo',
      'id_card_back_photo': 'ID Card Back Photo',
      'portrait_photo': 'Portrait Photo',
      'not_uploaded_yet': 'No photo uploaded yet',
      'choose_photo': 'Select Photo',
      'select_gender': 'Select Gender',
      'male': 'Male',
      'female': 'Female',
      'select_birth_date': 'Select Date of Birth',
      'select_id_type': 'Select ID Type',
      'passport': 'Passport',
      'id_card': 'ID Card',
      'submit_btn': 'Submit',
      'take_photo': 'Take Photo',
      'choose_from_gallery': 'Choose from Gallery',
      'cancel': 'Cancel',
      'please_upload_required_photos': 'Please upload required photos',
      'upload_success': 'Upload Success',
      'upload_failed_retry': 'Upload failed, please retry',
      'upload_file_empty': 'The file content is empty',
      'upload_file_too_large': 'File size is not allowed to exceed 50M',
      'upload_invalid_file_type': 'Please upload the correct file type',
      'upload_too_frequent':
          'The operation is too frequent, please try again later',
      'field_payer_english_name': 'Sender English First Name',
      'field_payer_english_surname': 'Sender English Surname',
      'field_payer_english_address': 'Sender English Address',
      'field_payer_mobile_area_code': 'Sender Mobile Area Code',
      'field_payee_english_name': 'Payee English First Name',
      'field_payee_english_surname': 'Payee English Surname',
      'field_payee_chinese_name': 'Payee Chinese First Name',
      'field_payee_chinese_surname': 'Payee Chinese Surname',
      'field_payee_english_address': 'Payee English Address',
      'field_payee_mobile_area_code': 'Payee Mobile Area Code',
      'field_payee_bank_account_type': 'Payee Bank Account Type',
      'field_payee_id_type': 'Payee ID Type',
      'field_payee_currency': 'Payout Currency',
      'document_expiry_date': 'Document Expiry Date',
      'please_select_document_expiry_date':
          'Please select document expiry date',
      'region_residence': 'Country/Region of Residence',
      'please_select_nationality': 'Please select nationality',
      'please_select_region_residence':
          'Please select country/region of residence',
      'please_select_country': 'Please select country/region',
      'please_select_area_code': 'Please select mobile area code',
      'please_select_account_type': 'Please select account type',
      'please_select_occupation': 'Please select occupation',
      'personal_account': 'Personal Account',
      'savings_account': 'Savings Account',
      'current_account': 'Current Account',
      'checking_account': 'Checking Account',
      'work_permit': 'Work Permit',
      'other': 'Other',
      'occupation_pmet': 'Professional/Manager/Executive/Technician',
      'occupation_blue_collar': 'Blue Collar',
      'occupation_sales_marketing': 'Sales/Marketing',
      'occupation_it_security': 'IT/Cybersecurity',
      'occupation_student': 'Student',
      'occupation_engineer': 'Engineer',
      'occupation_customer_service': 'Customer Service',
      'occupation_business_owner': 'Business Owner/Self-employed',
      'occupation_retired': 'Retired',
      'transfer_submit_failed':
          'Transfer submission failed, please retry later',
      'network_anomaly': 'Network anomaly, please retry later',
      'is_required': 'is required',
      'field_required': '{name} is required',
      'field_min_length': '{name} must be at least {length} characters',
      'field_max_length': '{name} must not exceed {length} characters',
      'field_invalid':
          '{name} may only contain English letters, pinyin, and spaces',
      'field_format_invalid': '{name} format is invalid',
      'field_payer_mobile_area_code_required':
          'Payer mobile area code is required',
      'field_payee_mobile_area_code_required':
          'Payee mobile area code is required',
      'field_payee_bank_account_type_invalid':
          '{name} should be a Chinese given name',
      'field_payee_bank_account_type_invalid_last_name':
          '{name} should be a Chinese family name',
      'field_payee_currency_invalid':
          'Only digits are allowed, with at least 1 digit',
      'field_payee_currency_invalid_id_card':
          'Strings in the format of a Chinese ID card number are not allowed',
      'field_payee_currency_invalid_format':
          'Only English letters, digits, spaces, dots (.), commas (,) and hyphens (-) are allowed, with at least 1 character',
      'field_payee_currency_invalid_characters':
          'Only English letters, spaces, dots (.), commas (,) and hyphens (-) are allowed, with at least 1 character',
      'field_payee_currency_invalid_end': 'Only letters and digits are allowed',
      'field_payee_currency_invalid_number_only':
          'Only digits are allowed, and there must be at least one digit',
      'field_payee_currency_invalid_format_description':
          'The first 4 characters must be uppercase letters, the 5th must be 0, and the last 6 must be uppercase letters or digits, for a total of 11 characters',
      'field_payee_currency_invalid_format_description_2':
          'Only letters and digits are allowed, with a minimum length of 1 character',
      'field_payee_currency_invalid_format_description_3':
          'Only English letters and spaces are allowed, with at least 1 character',
      'field_payee_currency_invalid_format_description_4':
          'Only letters, digits, spaces, dots (.), and hyphens (-) are allowed, with at least 1 character',
      'transfer_amount_regex_error':
          'Transfer amount must contain exactly two zero decimal places (.00)',
      'fee_rate_cny_id_card_restriction':
          'When the receiving currency is CNY, the payer cannot use a Chinese ID card (passport is supported).',
      'fee_rate_cny_residence_restriction':
          'When the receiving currency is CNY, the payer’s residence cannot be set to China.',
      'id_issue_country': 'ID Issuing Country/Region',
      'load_failed_retry': 'Failed to load data, please tap to retry',
      'retry': 'Retry',
      'save_success': 'Saved successfully',
      'save_failed_retry': 'Failed to save, please retry later',
      'sender_source_of_fund': 'Sender Source of Funds',
      'sender_source_of_fund_explanation': 'Explain the sender source of funds',
      'google_verification_code': 'Google Verification Code',
      'google_verification_code_tip':
          'Please enter the 6-digit verification code from Google Authenticator to complete security verification.',
      'auth_code_invalid': 'Invalid code. Check and try again.',
      'auth_request_failed': 'Unable to complete. Please try again.',
      'paste': 'Paste',
      'confirm': 'Confirm',
      'transfer_record_generated': 'Transfer Record Generated',
      'transfer_record_generated_subtitle':
          'Your remittance is being processed.\nYou can check the latest status in Transfer History.',
      'remittance_summary': 'Remittance Summary',
      'estimated_received_amount': 'Estimated Amount Received',
      'transaction_exchange_rate': 'Exchange Rate',
      'summary_disclaimer':
          'Amounts, exchange rates, and fees are for reference only and subject to actual quotes.',
      'view_this_transfer_detail': 'View Transfer Details',
      'back_to_global_transfer': 'Back to Global Remit',
      'transfer_detail_title': 'Transfer Details',
      'submit_compliance_documents': 'Submit Compliance Documents',
      'transfer_failed_need_compliance_documents':
          'Transfer failed. Additional compliance documents are required.',
      'field_remitter_info': 'Remitter Information',
      'field_payee_info': 'Payee Information',
      'submit_success': 'Submission Successful',
      'submit_failed': 'Submission Failed',
      'xcard_step_set_pin_spaced': 'Set PIN',
      'xcard_pin_bank_hint': 'This is your bank card PIN, please remember it.',
      'xcard_pin_atm_hint':
          'If ATM only supports 4 digits, enter the first 4 digits.',
      'xcard_activation_email_link_hint':
          'Please confirm via the activation link in your email',
      'stonks_payment_settings': 'Payment Settings',
      'stonks_pin_code': 'Xcard Payment Password',
      'stonks_pin_free_payment_limit': 'PIN-Free Payment Limit',
      'stonks_change_pin_code': 'Change Xcard Payment Password',
      'stonks_email_verification_code_input':
          'Please enter the verification code sent to your email',
      'stonks_change_bankcard_pin':
          'Change Your Bank Card Xcard Payment Password',
      'stonks_pin_rule_length': '6 digits',
      'stonks_pin_rule_complexity':
          'Must not be simple consecutive or repeated numbers',
      'stonks_pin_atm_4_digit_tip':
          'If the ATM only supports 4 digits, please enter the first four digits.',
      'stonks_input_new_pin': 'Enter New Xcard Payment Password',
      'stonks_confirm_new_pin': 'Confirm New Xcard Payment Password',
      'stonks_pin_not_match':
          'The two Xcard payment password entries do not match',
      'stonks_pin_change_success':
          'New Xcard payment password successfully updated',
      'stonks_set_pin_free_payment_limit': 'Set PIN-Free Payment Limit',
      'stonks_pin_free_payment_limit_tip':
          'Set according to your spending habits. PIN is required when exceeding the limit.',
      'stonks_pin_free_payment_limit_label': 'Set PIN-Free Payment Limit:',
      'stonks_amount_out_of_range': 'Entered amount is out of range',
      'stonks_pin_free_payment_limit_success':
          'PIN-free payment limit updated successfully',
      'stonks_enter_limit_amount': 'Enter limit amount',
      'stonks_send_code': 'Send Code',
      'stonks_resend_code': 'Resend',
      'stonks_code_sent_success': 'Verification code sent',
      'stonks_authenticator_app_setup': 'Set Up Authenticator App',
      'stonks_authenticator_app_bind_required_tip':
          'This operation requires binding an Authenticator App first. Would you like to proceed?',
      'xcard_contact_support_unfreeze': 'Contact Support to Unfreeze',
      'xcard_unfreeze_prompt_title': 'Card Unfreeze Notice',
      'xcard_unfreeze_contact_support_desc':
          'This card is currently frozen and self-service unfreezing is not supported. Please contact online customer support to request unfreezing.',
      'xcard_recharge_min_amount_usdt':
          'The recharge amount cannot be less than the minimum amount of {amount} USDT',
      'xcard_recharge_max_amount_usdt':
          'The recharge amount cannot exceed the maximum amount of {amount} USDT',
      'xcard_operation_failed_retry':
          'Operation failed, please try again later',
      'xcard_auth_status': 'Authorized',
      'xcard_auth_type': 'Authorization',
      'xcard_cardholder': 'Cardholder',
      'xcard_set_cardholder': 'Set Cardholder',
      'xcard_cardholder_last_name': 'Last Name',
      'xcard_cardholder_first_name': 'First Name',
      'xcard_input_cardholder_last_name':
          "Please enter the cardholder's last name",
      'xcard_input_cardholder_first_name':
          "Please enter the cardholder's first name",
      'xcard_cardholder_name_required':
          "Please enter the cardholder's last name and first name",
      'xcard_cardholder_name_invalid':
          'Name supports Chinese, English, Japanese, Korean only; last/first name max 16 characters each',
      'xcard_cardholder_name_script_mismatch':
          'Last name and first name must use the same language',
      'xcard_cardholder_detail_fetch_failed':
          'Failed to fetch cardholder info. Please try again later',
      'xcard_operation_success': 'Operation successful',
      'xcard_complete': 'Complete',
      'xcard_set_btn': 'Set',
      'xcard_blocked': 'Blocked',
      'more': 'More',
      'bank_full_name': 'Bank Name',
      'rejected_reasons_colon': 'Rejection Reason: ',
      'id_photo': 'ID Photo',
      'id_photo_front': 'ID Front',
      'id_photo_back': 'ID Back',
      'xcard_validity_period': 'Valid Thru',
      'xcard_recharge_btn': 'Recharge',
      'xcard_activate_card_btn': 'Activate Card',
      'xcard_status_normal_label': 'Normal',
      'xcard_status_unactivated_label': 'Unactivated',
      'xcard_available_balance': 'Available Balance',
      'xcard_single_transaction_limit': 'Single Transaction Limit',
      'xcard_verify_google_view_holder_desc':
          'Please enter Google verification code to view cardholder name.',
      'xcard_virtual_card': 'Virtual Card',
      'xcard_subscribe_card': 'Subscription Card',
      'xcard_err_load_card_details':
          'Failed to load card details, please try again later',
      'xcard_err_card_number_required': 'Card number is required',
      'xcard_err_verify_failed_retry': 'Verification failed, please try again',
      'xcard_err_holder_info_missing': 'Holder information is missing',
      'xcard_err_merchant_order_missing': 'Merchant order number is missing',
      'xcard_err_shipping_first_name_required':
          'Please enter recipient first name',
      'xcard_feature_not_available': 'This feature is not available yet',
      'xcard_country_code_label': 'Country Code',
      'xcard_select_this_bin': 'Select This BIN',
    },
    ...msxGlobalTransferLocalesJaKo,
    ...msxGlobalTransferLocalesIdMs,
    ...msxGlobalTransferLocalesThVi,
    ...msxGlobalTransferLocalesEsTr,
  };

  /// 返回基准字典（`zh`）收录的全部标准词条 key 集合（供多语言完整性单测核验）
  static Iterable<String> get allBaseKeys => _localizedValues['zh']!.keys;

  /// 将原始语言标签（含历史 `cn`/`hk`/`in`/`jp`/`kr`/`vn` 及区域后缀）归一化为 11 语种标准码；未知语种统一回退至 `en`
  static String normalizeLanguageTag(String rawLang) {
    final lower = rawLang.trim().toLowerCase().replaceAll('-', '_');
    if (lower.isEmpty) return '';
    // 优先识别繁中区域与脚本，再匹配简中及东南亚/东亚/欧亚语种别名
    if (lower == 'hk' ||
        lower.contains('tw') ||
        lower.contains('_hk') ||
        lower.contains('_mo') ||
        lower.contains('hant')) {
      return 'zh_TW';
    }
    if (lower.contains('zh') ||
        lower == 'cn' ||
        lower.startsWith('cn_') ||
        lower.contains('hans')) {
      return 'zh';
    }
    if (lower == 'in' ||
        lower.startsWith('in_') ||
        lower == 'id' ||
        lower.startsWith('id_')) {
      return 'id';
    }
    if (lower == 'jp' || lower == 'ja' || lower.startsWith('ja_')) {
      return 'ja';
    }
    if (lower == 'kr' || lower == 'ko' || lower.startsWith('ko_')) {
      return 'ko';
    }
    if (lower == 'vn' || lower == 'vi' || lower.startsWith('vi_')) {
      return 'vi';
    }
    if (lower == 'my' || lower == 'ms' || lower.startsWith('ms_')) {
      return 'ms';
    }
    for (final code in const <String>['en', 'es', 'th', 'tr']) {
      if (lower == code || lower.startsWith('${code}_')) {
        return code;
      }
    }
    return 'en';
  }

  static String _normalizeLanguageTag(String rawLang) =>
      normalizeLanguageTag(rawLang);

  /// 获取当前生效的语言代码（优先级：原生注入应用语言 > 上下文 Localizations > 默认中文）
  static String getCurrentLanguageCode([BuildContext? context]) {
    final appLang = MSXAppInfoManager().appInfo?.lang;
    if (appLang != null && appLang.trim().isNotEmpty) {
      return _normalizeLanguageTag(appLang);
    }

    if (context != null) {
      try {
        final locale = Localizations.maybeLocaleOf(context);
        if (locale != null) {
          final cCode = (locale.countryCode ?? '').toUpperCase();
          final sCode = (locale.scriptCode ?? '').toLowerCase();
          if (cCode == 'TW' ||
              cCode == 'HK' ||
              cCode == 'MO' ||
              sCode == 'hant') {
            return 'zh_TW';
          }
          final fullTag = cCode.isNotEmpty
              ? '${locale.languageCode}_$cCode'
              : locale.languageCode;
          return _normalizeLanguageTag(fullTag);
        }
      } catch (e) {
        debugPrint(
          '[MSXGlobalTransferStrings] resolve context locale fallback: ${e.runtimeType}',
        );
      }
    }

    return 'zh';
  }

  /// 按指定语言码直接读取词条（供单测与跨语种标签识别复用）
  static String trForLang(String rawLang, String key) {
    final lang = _normalizeLanguageTag(rawLang);
    if (_localizedValues.containsKey(lang) &&
        _localizedValues[lang]!.containsKey(key)) {
      return _localizedValues[lang]![key]!;
    }
    if (lang == 'zh_TW' && _localizedValues['zh']!.containsKey(key)) {
      return _localizedValues['zh']![key]!;
    }
    if (lang.contains('zh')) {
      return _localizedValues['zh']?[key] ?? key;
    }
    return _localizedValues['en']?[key] ?? _localizedValues['zh']?[key] ?? key;
  }

  /// 获取对应语言文本，按语言代码回退，默认英语或中文
  static String tr(BuildContext? context, String key) {
    final lang = getCurrentLanguageCode(context);

    // 1. 精确匹配当前语言分支（如 zh_TW、en、zh）
    if (_localizedValues.containsKey(lang) &&
        _localizedValues[lang]!.containsKey(key)) {
      return _localizedValues[lang]![key]!;
    }

    // 2. 繁体中文兜底简体中文
    if (lang == 'zh_TW' && _localizedValues['zh']!.containsKey(key)) {
      return _localizedValues['zh']![key]!;
    }

    // 3. 中文其它区域兜底
    if (lang.contains('zh')) {
      return _localizedValues['zh']?[key] ?? key;
    }

    // 4. 其它语言优先回退到英文，再回退到中文
    return _localizedValues['en']?[key] ?? _localizedValues['zh']?[key] ?? key;
  }

  /// 解析文件上传异常对应的用户可见提示文案：
  /// 优先匹配已知多语言 key（空文件、超过 50MB、扩展名不在白名单、频率超限），其次保留后端业务文案，最终兜底 `upload_failed_retry`
  static String resolveUploadErrorToast(BuildContext? context, Object error) {
    if (error is MSXXCardFileUploadException) {
      if (error.trKey != null && error.trKey!.isNotEmpty) {
        return tr(context, error.trKey!);
      }
      if (error.backendMessage != null &&
          error.backendMessage!.trim().isNotEmpty) {
        return error.backendMessage!.trim();
      }
    }
    return tr(context, 'upload_failed_retry');
  }
}

/// 全球速汇步骤四（汇款目的信息）动态字段的标准语义分类
enum MSXPurposeFieldCategory {
  purpose,
  purposeDescription,
  relationship,
  relationshipDescription,
  sourceOfFund,
  sourceOfFundDescription,
  remark,
  receiveAmount,
  idIssueCountry,
}

/// 全球速汇步骤四（汇款目的信息）动态字段多语言标题、辅助说明与下拉枚举统一解析工具
///
/// 供步骤四页面组件与控制器校验共同复用，确保页面展示与必填/格式报错文案始终保持一致：
/// 1. 优先采用服务端 `fieldsTranslation` 下发的当前语言动态翻译；
/// 2. 当中文环境下服务端未收录某字段而回退返回纯 ASCII 英文，或 `fieldsTranslation` 缺失该键时，
///    按驼峰/下划线分词语义精准匹配标准字段（覆盖 `senderRelationship`、`relationship`、`senderSourceOfFund`、
///    `sourceDescription`、`sourceOfFundsDescription` 等变体，并严格排除 `refund*` 防止误匹配）；
/// 3. 下拉选项优先保留服务端按 `my-stonks-lang` 下发的本地化文案，服务端返回英文枚举时按语义映射而非盲目按 `valueId` 覆盖。
class MSXPurposeFieldL10n {
  const MSXPurposeFieldL10n._();

  static const Set<String> _descriptionTokens = <String>{
    'description',
    'desc',
    'explanation',
    'explain',
    'detail',
    'details',
    'statement',
    'note',
    'notes',
    'other',
  };

  /// 将字段名或英文标题按缩写与驼峰/非字母数字边界切分为小写语义词列表
  static List<String> tokenizeIdentifier(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return const <String>[];
    final separated = trimmed
        .replaceAllMapped(
          RegExp(r'([A-Z]+)([A-Z][a-z])'),
          (m) => '${m[1]}_${m[2]}',
        )
        .replaceAllMapped(
          RegExp(r'([a-z0-9])([A-Z])'),
          (m) => '${m[1]}_${m[2]}',
        );
    return separated
        .toLowerCase()
        .split(RegExp(r'[^a-z0-9]+'))
        .where((w) => w.isNotEmpty)
        .toList();
  }

  /// 判断文本是否为包含拉丁字母的纯 ASCII 英文文本（用于识别中文环境下服务端未翻译的英文回退文案）
  static bool isPureAsciiEnglishText(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return false;
    bool hasAsciiLetter = false;
    for (int i = 0; i < trimmed.length; i++) {
      final code = trimmed.codeUnitAt(i);
      if (code > 0x7F) {
        return false;
      }
      if ((code >= 0x41 && code <= 0x5A) ||
          (code >= 0x61 && code <= 0x7A)) {
        hasAsciiLetter = true;
      }
    }
    return hasAsciiLetter;
  }

  /// 判断当前语种在已有标准本地翻译时是否应拒绝服务端回退的纯 ASCII 英文：
  /// 1. 非拉丁脚本语种（`zh`/`zh_TW`/`ja`/`ko`/`th`）下，纯 ASCII 英文必为未翻译兜底文案；
  /// 2. `id`/`ms`/`tr` 因全局请求头 `my-stonks-lang` 映射为 `en`，服务端 `fieldsTranslation` 固定返回英文，标准字段优先采用本地多语言字典。
  static bool prefersLocalOverAsciiServerFallback(String dictLang) {
    return dictLang == 'zh' ||
        dictLang == 'zh_TW' ||
        dictLang == 'ja' ||
        dictLang == 'ko' ||
        dictLang == 'th' ||
        dictLang == 'id' ||
        dictLang == 'ms' ||
        dictLang == 'tr';
  }

  /// 判断是否应采纳服务端动态翻译文本：自定义无本地映射字段或已返回对应语种本地化文本时直接采纳
  static bool _shouldAcceptServerText(
    String serverText, {
    required String dictLang,
    required bool hasLocalStandardFallback,
  }) {
    final trimmed = serverText.trim();
    if (trimmed.isEmpty) return false;
    if (prefersLocalOverAsciiServerFallback(dictLang) &&
        hasLocalStandardFallback &&
        isPureAsciiEnglishText(trimmed)) {
      return false;
    }
    return true;
  }

  /// 根据 `fieldName`（及兜底英文 `fieldTitle`/`fieldLabel`）识别步骤四动态字段的标准语义分类
  static MSXPurposeFieldCategory? classifyField(
    String fieldName, [
    dynamic field,
  ]) {
    final lowerName = fieldName.trim().toLowerCase();
    if (lowerName.isEmpty) return null;

    if (lowerName == 'transferamount' || lowerName == 'transfer_amount') {
      return MSXPurposeFieldCategory.receiveAmount;
    }

    final words = tokenizeIdentifier(fieldName);
    if (lowerName == 'senderidissuecountry' ||
        lowerName == 'receiveridissuecountry' ||
        lowerName == 'idissuecountry' ||
        (words.contains('issue') && words.contains('country'))) {
      return MSXPurposeFieldCategory.idIssueCountry;
    }

    final byWords = _classifyFromTokens(words, lowerName: lowerName);
    if (byWords != null) {
      return byWords;
    }

    // 字段名本身为渠道扩展编码时，进一步根据英文 fieldTitle / fieldLabel 识别关系或来源说明语义
    if (field is Map) {
      final rawTitle =
          (field['fieldTitle'] ?? field['fieldLabel'] ?? '').toString().trim();
      if (rawTitle.isNotEmpty) {
        final titleWords = tokenizeIdentifier(rawTitle);
        final byTitle = _classifyFromTokens(
          titleWords,
          lowerName: rawTitle.toLowerCase(),
        );
        if (byTitle != null) {
          return byTitle;
        }
      }
    }
    return null;
  }

  /// 基于分词结果识别目的、关系、资金来源、来源说明与附言类别，并严格排除 `refund` 退汇类字段
  static MSXPurposeFieldCategory? _classifyFromTokens(
    List<String> words, {
    required String lowerName,
  }) {
    if (words.isEmpty) return null;
    final bool hasDescOrRemark = words.any(_descriptionTokens.contains) ||
        words.contains('remark') ||
        words.contains('remarks');

    if (words.contains('purpose') || words.contains('purposes')) {
      return hasDescOrRemark
          ? MSXPurposeFieldCategory.purposeDescription
          : MSXPurposeFieldCategory.purpose;
    }

    if (words.contains('relationship') ||
        words.contains('relationships') ||
        words.contains('relation') ||
        words.contains('relations')) {
      return hasDescOrRemark
          ? MSXPurposeFieldCategory.relationshipDescription
          : MSXPurposeFieldCategory.relationship;
    }

    if (!words.contains('refund') && !words.contains('refunds')) {
      final bool isSofToken = words.contains('sof');
      final bool hasSourceToken =
          words.contains('source') || words.contains('sources');
      final bool hasFundOrWealthToken = words.contains('fund') ||
          words.contains('funds') ||
          words.contains('wealth') ||
          words.contains('income');

      if ((isSofToken || hasSourceToken) && hasDescOrRemark) {
        return MSXPurposeFieldCategory.sourceOfFundDescription;
      }
      if (isSofToken ||
          (hasSourceToken &&
              (hasFundOrWealthToken ||
                  words.contains('sender') ||
                  words.contains('remittance') ||
                  words.length == 1))) {
        return MSXPurposeFieldCategory.sourceOfFund;
      }
    }

    if (lowerName == 'remark' ||
        lowerName == 'remarks' ||
        lowerName == 'postscript' ||
        lowerName == 'remittanceremark' ||
        lowerName == 'transferremark' ||
        lowerName == 'paymentremark') {
      return MSXPurposeFieldCategory.remark;
    }
    return null;
  }

  static const Map<MSXPurposeFieldCategory, String> _categoryTitleKeys = {
    MSXPurposeFieldCategory.purpose: 'purpose',
    MSXPurposeFieldCategory.purposeDescription: 'purpose_description',
    MSXPurposeFieldCategory.relationship: 'relationship',
    MSXPurposeFieldCategory.relationshipDescription: 'relationship_description',
    MSXPurposeFieldCategory.sourceOfFund: 'sender_source_of_fund',
    MSXPurposeFieldCategory.sourceOfFundDescription:
        'source_of_fund_description',
    MSXPurposeFieldCategory.remark: 'remark',
    MSXPurposeFieldCategory.receiveAmount: 'receive_amount',
    MSXPurposeFieldCategory.idIssueCountry: 'id_issue_country',
  };

  static const Map<MSXPurposeFieldCategory, String> _categoryHelperKeys = {
    MSXPurposeFieldCategory.purpose: 'purpose_explanation',
    MSXPurposeFieldCategory.purposeDescription: 'purpose_explanation',
    MSXPurposeFieldCategory.relationship: 'relationship_explanation',
    MSXPurposeFieldCategory.relationshipDescription: 'relationship_explanation',
    MSXPurposeFieldCategory.sourceOfFund: 'sender_source_of_fund_explanation',
    MSXPurposeFieldCategory.sourceOfFundDescription:
        'sender_source_of_fund_explanation',
    MSXPurposeFieldCategory.remark: 'remark_explanation',
    MSXPurposeFieldCategory.receiveAmount: 'receive_amount_explanation',
    MSXPurposeFieldCategory.idIssueCountry: 'id_issue_country_explanation',
  };

  static const Map<String, Set<String>> _purposeExactKeyAliases = {
    'purpose_family_support': {'家庭支持', 'family support'},
    'purpose_family_expenses': {'家庭开支', 'family expenses', 'household expenses'},
    'purpose_living_expenses': {'生活费用', 'living expenses'},
    'purpose_savings': {'储蓄', 'savings', 'saving'},
    'purpose_salary_repatriation': {'薪金汇回'},
    'purpose_property_purchase': {'购置房产'},
    'purpose_goods_services': {'购买商品/服务'},
    'purpose_medical_expenses': {'医疗费用'},
    'purpose_tuition': {'学费'},
    'purpose_rent': {'租金', 'rent'},
    'purpose_tax_payment': {'税款缴纳'},
    'purpose_insurance_premium': {'保险费缴纳'},
    'purpose_other_bills': {'其他账单'},
    'purpose_business': {'商业服务'},
    'purpose_travel': {'旅行费用'},
    'purpose_education': {'教育培训'},
    'purpose_investment': {'投资/资产配置'},
    'other': {'其他', 'other', 'others'},
  };

  static const Map<String, List<String>> _purposeKeywordMap = {
    'purpose_salary_repatriation': ['salary', 'payroll'],
    'purpose_property_purchase': ['property', 'real estate'],
    'purpose_goods_services': ['goods'],
    'purpose_medical_expenses': ['medical', 'health'],
    'purpose_tuition': ['tuition'],
    'purpose_rent': ['rental'],
    'purpose_tax_payment': ['tax'],
    'purpose_insurance_premium': ['insurance'],
    'purpose_other_bills': ['bill'],
    'purpose_business': ['business'],
    'purpose_travel': ['travel'],
    'purpose_education': ['education'],
    'purpose_investment': ['investment'],
  };

  static const Map<String, String> _purposeIdFallbackKeys = {
    '1': 'purpose_family_support',
    '2': 'purpose_living_expenses',
    '3': 'purpose_business',
    '4': 'purpose_travel',
    '5': 'purpose_education',
    '6': 'purpose_investment',
    '9': 'other',
  };

  static const Map<String, Set<String>> _relationshipExactKeyAliases = {
    'relationship_self': {'本人', 'self', 'myself', 'own account'},
    'relationship_family': {'亲属/家人'},
    'relationship_spouse': {'配偶', 'spouse'},
    'relationship_parent': {'父母', 'parent', 'parents'},
    'relationship_child': {'子女', 'child', 'children'},
    'relationship_sibling': {'兄弟姐妹', 'sibling', 'siblings'},
    'relationship_friend': {'朋友', 'friend', 'friends'},
    'relationship_business_partner': {'业务伙伴'},
    'relationship_employee': {'雇员/雇主'},
    'relationship_service_provider': {'服务商'},
    'relationship_client': {'客户', 'client', 'clients', 'customer', 'customers'},
    'relationship_supplier': {'供应商', 'supplier', 'suppliers', 'vendor', 'vendors'},
    'relationship_colleague': {'同事', 'colleague', 'colleagues', 'coworker'},
    'other': {'其他', 'other', 'others'},
  };

  static const Map<String, List<String>> _relationshipKeywordMap = {
    'relationship_family': ['family', 'relative'],
    'relationship_business_partner': ['partner'],
    'relationship_employee': ['employee', 'employer'],
    'relationship_service_provider': ['service'],
  };

  static const Map<String, String> _relationshipIdFallbackKeys = {
    '1': 'relationship_self',
    '2': 'relationship_family',
    '3': 'relationship_friend',
    '4': 'relationship_business_partner',
    '5': 'relationship_employee',
    '6': 'relationship_service_provider',
    '7': 'relationship_client',
    '8': 'relationship_supplier',
    '9': 'other',
  };

  static const Map<String, Set<String>> _sourceExactKeyAliases = {
    'source_salary': {'salary'},
    'source_savings': {'savings', 'saving'},
    'purpose_family_support': {'family support'},
    'other': {'other', 'others'},
  };

  static const Map<String, List<String>> _sourceKeywordMap = {
    'source_salary': ['salary', 'wage', 'employment'],
    'source_savings': ['saving'],
    'source_business_income': ['business', 'self-employed', 'self employed'],
    'source_investment': ['investment', 'dividend', 'capital gain'],
    'source_gift_inheritance': ['gift', 'inheritance'],
    'source_loan': ['loan', 'borrow'],
    'source_property_sale': ['property', 'sale'],
    'source_pension': ['pension', 'retirement'],
    'purpose_family_support': ['allowance'],
  };

  /// 返回语义分类对应的本地多语言标题 key
  static String? titleKeyForCategory(MSXPurposeFieldCategory? category) =>
      category == null ? null : _categoryTitleKeys[category];

  /// 返回语义分类对应的本地多语言辅助说明 key
  static String? helperKeyForCategory(MSXPurposeFieldCategory? category) =>
      category == null ? null : _categoryHelperKeys[category];

  /// 解析步骤四动态字段标题：优先服务端已本地化 `fieldsTranslation`，其次标准字段本地字典，最后兜底 `fieldTitle`
  static String resolveFieldTitle({
    required BuildContext? context,
    required String name,
    required dynamic field,
    Map<String, dynamic> fieldsTranslation = const <String, dynamic>{},
  }) {
    final dictLang = MSXGlobalTransferStrings.getCurrentLanguageCode(context);
    final category = classifyField(name, field);
    final localKey = titleKeyForCategory(category);

    final dynamic dynamicTrans = fieldsTranslation[name];
    String? serverTitle;
    if (dynamicTrans is String && dynamicTrans.trim().isNotEmpty) {
      serverTitle = dynamicTrans.trim();
    } else if (dynamicTrans is Map) {
      final candidate =
          (dynamicTrans['title'] ?? dynamicTrans['label'])?.toString().trim();
      if (candidate != null && candidate.isNotEmpty) {
        serverTitle = candidate;
      }
    }

    if (serverTitle != null &&
        _shouldAcceptServerText(
          serverTitle,
          dictLang: dictLang,
          hasLocalStandardFallback: localKey != null,
        )) {
      return serverTitle;
    }

    if (localKey != null) {
      return MSXGlobalTransferStrings.tr(context, localKey);
    }

    if (serverTitle != null && serverTitle.isNotEmpty) {
      return serverTitle;
    }

    if (field is Map) {
      final rawTitle = field['fieldTitle']?.toString().trim() ?? '';
      if (rawTitle.isNotEmpty) return rawTitle;
      final rawLabel = field['fieldLabel']?.toString().trim() ?? '';
      if (rawLabel.isNotEmpty) return rawLabel;
    }
    return name;
  }

  /// 解析步骤四动态字段下方辅助说明：优先服务端已本地化描述翻译，其次标准字段说明字典，最后对齐 Web 回退策略
  static String resolveFieldHelperText({
    required BuildContext? context,
    required String name,
    required dynamic field,
    Map<String, dynamic> fieldsTranslation = const <String, dynamic>{},
  }) {
    final dictLang = MSXGlobalTransferStrings.getCurrentLanguageCode(context);
    final category = classifyField(name, field);
    final localHelperKey = helperKeyForCategory(category);

    final dynamic dynamicTrans = fieldsTranslation[name];
    if (dynamicTrans is Map &&
        dynamicTrans['desc']?.toString().trim().isNotEmpty == true) {
      final mapDesc = dynamicTrans['desc'].toString().trim();
      if (_shouldAcceptServerText(
        mapDesc,
        dictLang: dictLang,
        hasLocalStandardFallback: localHelperKey != null,
      )) {
        return mapDesc;
      }
    }

    final rawDescKey =
        (field is Map ? field['fieldDescription'] : null)?.toString().trim() ??
            '';
    if (rawDescKey.isNotEmpty) {
      final dynamic descTrans = fieldsTranslation[rawDescKey];
      String? resolvedDescTrans;
      if (descTrans is String && descTrans.trim().isNotEmpty) {
        resolvedDescTrans = descTrans.trim();
      } else if (descTrans is Map) {
        final candidate =
            (descTrans['desc'] ?? descTrans['title'])?.toString().trim();
        if (candidate != null && candidate.isNotEmpty) {
          resolvedDescTrans = candidate;
        }
      }
      if (resolvedDescTrans != null &&
          _shouldAcceptServerText(
            resolvedDescTrans,
            dictLang: dictLang,
            hasLocalStandardFallback: localHelperKey != null,
          )) {
        return resolvedDescTrans;
      }
    }

    if (localHelperKey != null) {
      return MSXGlobalTransferStrings.tr(context, localHelperKey);
    }

    final bool rejectAsciiFallback =
        dictLang == 'zh' ||
        dictLang == 'zh_TW' ||
        dictLang == 'ja' ||
        dictLang == 'ko' ||
        dictLang == 'th';
    if (rawDescKey.isNotEmpty &&
        !(rejectAsciiFallback && isPureAsciiEnglishText(rawDescKey))) {
      return rawDescKey;
    }

    // 对齐 Web index.jsx `helperText = error || translation || field.fieldDescription`：
    // 当未知自定义字段的 fieldDescription 为未翻译英文而 fieldsTranslation[name] 已返回本地化字符串时，优先展示本地化翻译
    if (dynamicTrans is String &&
        dynamicTrans.trim().isNotEmpty &&
        !(rejectAsciiFallback && isPureAsciiEnglishText(dynamicTrans))) {
      return dynamicTrans.trim();
    }

    return rawDescKey;
  }

  /// 解析步骤四下拉选项显示文案：
  /// 1. 优先采纳服务端 `fieldsTranslation` 中的 `fieldContent[valueId]` 或文本键翻译；
  /// 2. 服务端已返回非 ASCII 本地化选项文案（如 `家庭开支`、`家庭`、`客户`）时原样保留，禁止按 `valueId` 错误改写；
  /// 3. 服务端返回英文枚举或仅含 `valueId` 时，按目的、关系、资金来源语义映射至当前多语言文案。
  static String resolveOptionLabel({
    required BuildContext? context,
    required String fieldName,
    required dynamic opt,
    dynamic field,
    Map<String, dynamic> fieldsTranslation = const <String, dynamic>{},
  }) {
    if (opt is! Map) return opt?.toString() ?? '';
    final dictLang = MSXGlobalTransferStrings.getCurrentLanguageCode(context);
    final category = classifyField(fieldName, field);
    final hasStandardCategory = category == MSXPurposeFieldCategory.purpose ||
        category == MSXPurposeFieldCategory.relationship ||
        category == MSXPurposeFieldCategory.sourceOfFund;

    final valId =
        (opt['valueId']?.toString() ?? opt['value']?.toString() ?? '').trim();
    final valStr =
        (opt['label']?.toString() ?? opt['value']?.toString() ?? '').trim();

    final dynamic rawFieldTrans = fieldsTranslation[fieldName];
    if (rawFieldTrans is Map &&
        rawFieldTrans['fieldContent'] is Map &&
        valId.isNotEmpty) {
      final translatedOpt =
          (rawFieldTrans['fieldContent'] as Map)[valId]?.toString().trim();
      if (translatedOpt != null &&
          _shouldAcceptServerText(
            translatedOpt,
            dictLang: dictLang,
            hasLocalStandardFallback: hasStandardCategory,
          )) {
        return translatedOpt;
      }
    }

    if (valStr.isNotEmpty) {
      final directOptTrans = fieldsTranslation[valStr];
      if (directOptTrans is String &&
          _shouldAcceptServerText(
            directOptTrans,
            dictLang: dictLang,
            hasLocalStandardFallback: hasStandardCategory,
          )) {
        return directOptTrans.trim();
      }
    }

    final lowerVal = valStr.toLowerCase();
    final bool isIdOnly = valStr.isEmpty || valStr == valId;

    // 按目的、关系、资金来源类别执行文本语义优先匹配（仅在无有效文本标签时才按 valueId 兜底，防止把 Family 误映射为本人）
    String? matchedKey;
    if (category == MSXPurposeFieldCategory.purpose) {
      matchedKey = _matchOptionKey(
        valStr: valStr,
        lowerVal: lowerVal,
        valId: valId,
        isIdOnly: isIdOnly,
        exactAliases: _purposeExactKeyAliases,
        keywordMap: _purposeKeywordMap,
        idFallbackKeys: _purposeIdFallbackKeys,
      );
    } else if (category == MSXPurposeFieldCategory.relationship) {
      matchedKey = _matchOptionKey(
        valStr: valStr,
        lowerVal: lowerVal,
        valId: valId,
        isIdOnly: isIdOnly,
        exactAliases: _relationshipExactKeyAliases,
        keywordMap: _relationshipKeywordMap,
        idFallbackKeys: _relationshipIdFallbackKeys,
      );
    } else if (category == MSXPurposeFieldCategory.sourceOfFund) {
      matchedKey = _matchOptionKey(
        valStr: valStr,
        lowerVal: lowerVal,
        valId: valId,
        isIdOnly: isIdOnly,
        exactAliases: _sourceExactKeyAliases,
        keywordMap: _sourceKeywordMap,
      );
    }
    if (matchedKey != null) {
      return MSXGlobalTransferStrings.tr(context, matchedKey);
    }

    return valStr.isNotEmpty ? valStr : valId;
  }

  /// 按精确词条 → 关键词子串 → 纯 ID 兜底三级优先级匹配枚举多语言 key
  static String? _matchOptionKey({
    required String valStr,
    required String lowerVal,
    required String valId,
    required bool isIdOnly,
    required Map<String, Set<String>> exactAliases,
    required Map<String, List<String>> keywordMap,
    Map<String, String> idFallbackKeys = const <String, String>{},
  }) {
    for (final entry in exactAliases.entries) {
      if (entry.value.contains(valStr) || entry.value.contains(lowerVal)) {
        return entry.key;
      }
    }
    if (lowerVal.isNotEmpty) {
      for (final entry in keywordMap.entries) {
        if (entry.value.any(lowerVal.contains)) {
          return entry.key;
        }
      }
    }
    if (isIdOnly) {
      return idFallbackKeys[valId];
    }
    return null;
  }
}
