import 'package:flutter/widgets.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart';

/// XCard B2C 开卡认证、审核结果页及绑卡状态轮询多语言文案与状态图标配置
///
/// 严格对齐设计稿 `/Users/may/Downloads/MSXXcard` 与 Web 端 `translater.json`，
/// 审核未通过图标采用设计稿指定的 72x72 `error.svg`。
class MSXXCardOpenCardStrings {
  /// 审核中状态 72x72 SVG 图标（对齐设计稿 `审核中 · APP.png` 与 Web `Result.jsx` IconUnderReview）
  static const String reviewingSvg = '''
<svg width="72" height="72" viewBox="0 0 72 72" fill="none" xmlns="http://www.w3.org/2000/svg">
<rect width="72" height="72" rx="36" fill="#EEF8E3"/>
<circle cx="36" cy="36" r="27" fill="#FFFFFF"/>
<path fill-rule="evenodd" clip-rule="evenodd" d="M36 9C50.9117 9 63 21.0883 63 36C63 50.9117 50.9117 63 36 63C21.0883 63 9 50.9117 9 36C9 21.0883 21.0883 9 36 9ZM31.95 22.5V41.93L47.156 47.9602L49.144 42.9398L37.35 38.2623V22.5H31.95Z" fill="#82CB2A"/>
</svg>
''';

  /// 审核通过状态 72x72 SVG 图标（对齐设计稿 `审核通过 · APP.png` 与 Web `Result.jsx` IconApproved）
  static const String approvedSvg = '''
<svg width="72" height="72" viewBox="0 0 72 72" fill="none" xmlns="http://www.w3.org/2000/svg">
<rect width="72" height="72" rx="36" fill="#ECFDF3"/>
<rect x="9" y="9" width="54" height="54" rx="27" fill="#FFFFFF"/>
<path fill-rule="evenodd" clip-rule="evenodd" d="M36 9C50.9117 9 63 21.0883 63 36C63 50.9117 50.9117 63 36 63C21.0883 63 9 50.9117 9 36C9 21.0883 21.0883 9 36 9ZM48.4849 25.6562C47.9256 25.1647 47.0737 25.2189 46.5812 25.7774L33.1603 41.015L25.8117 33.7614C25.281 33.2376 24.4264 33.2437 23.9027 33.7746L22.0069 35.6968C21.4836 36.2275 21.4896 37.0822 22.0201 37.6058L32.2163 47.6701C32.8788 48.324 33.9557 48.2868 34.5709 47.5884L50.6338 29.3476C51.1261 28.7882 51.0715 27.9366 50.5125 27.4438L48.4849 25.6562Z" fill="#17B26A"/>
</svg>
''';

  /// 审核未通过状态 72x72 SVG 图标（使用设计规范指定的 `/Users/may/Downloads/error.svg`）
  static const String rejectedSvg = '''
<svg width="72" height="72" viewBox="0 0 72 72" fill="none" xmlns="http://www.w3.org/2000/svg">
<rect width="72" height="72" rx="36" fill="#FEF2F2"/>
<circle cx="36" cy="36" r="27" fill="white"/>
<path d="M36 63C50.9117 63 63 50.9117 63 36C63 21.0883 50.9117 9 36 9C21.0883 9 9 21.0883 9 36C9 50.9117 21.0883 63 36 63ZM24.5448 28.3633L32.1815 35.9999L24.5447 43.6367C24.0175 44.1639 24.0175 45.0187 24.5447 45.5459L26.4539 47.4551C26.9811 47.9823 27.8359 47.9823 28.3631 47.4551L35.9998 39.8183L43.6367 47.4552C44.1639 47.9824 45.0187 47.9824 45.5459 47.4552L47.4551 45.546C47.9823 45.0188 47.9823 44.164 47.4551 43.6368L39.8182 35.9999L47.455 28.3632C47.9822 27.836 47.9822 26.9812 47.455 26.454L45.5458 24.5448C45.0186 24.0176 44.1638 24.0176 43.6366 24.5448L35.9998 32.1816L28.3632 24.5449C27.836 24.0177 26.9812 24.0177 26.454 24.5449L24.5448 26.4541C24.0176 26.9813 24.0176 27.8361 24.5448 28.3633Z" fill-rule="evenodd" clip-rule="evenodd" fill="#EF4444"/>
</svg>
''';

  static const Map<String, Map<String, String>> _localizedValues = {
    'zh': {
      'page_title': '开卡申请',
      'step1_title': '选择国家或地区',
      'step1_subtitle': '请根据您身份证明文件签发地选择，以便我们为您提供可用的开卡方案',
      'nationality': '国籍',
      'please_select_nationality': '请选择国籍',
      'title_eligibility': '开卡资格说明',
      'eligibility_1': '1. 受监管及发卡机构限制，中国大陆地区暂不支持开通账户。',
      'eligibility_2': '2. 若您持有下列任一有效境外身份证明，仍可提交绑卡申请：',
      'eligibility_hk_permanent': '- 香港特别行政区永久性居民身份证',
      'eligibility_hk_non_permanent': '- 香港特别行政区居民身份证（非永久性）',
      'eligibility_permit': '- 有效长期工作或留学准证（如新加坡 EP、SP、WP 等）',
      'eligibility_other': '- 其他受认可的境外合法身份证明',
      'eligibility_3': '3. 所有证件须在有效期内，且姓名、出生日期等信息与您填写的信息完全一致。',
      'next_step': '继续',
      'country_of_residence': '国家 / 地区',
      'country_placeholder': '选择国家',
      'document_type': '证件类型',
      'document_type_note': '签发国家或地区必须与您的国籍一致。',
      'please_select': '请选择',
      'privacy_protect_notice': '您的信息仅用于身份验证，并将受到隐私保护。',
      'step2_title': '提交身份证明材料',
      'step2_subtitle': '按要求上传以下材料，照片须清晰、完整、四角可见。',
      'section_basic': '基础信息',
      'section_address': '账单地址',
      'hint_address_english':
          '请用英文填写您水电费账单或信用卡账单上显示的地址，确保与账单一致。可使用水电燃气账单、银行对账单、信用卡账单、政府税单、租赁合同等。',
      'section_documents': '身份证明材料',
      'hint_documents': '按要求上传以下材料，照片须清晰、完整、四角可见。',
      'upload_passport_photo': '人脸',
      'upload_id_front_photo': '证件正面照片',
      'upload_id_back_photo': '证件背面照片',
      'upload_poa_photo': '地址证明POA',
      'upload_poa_hint': '请上传姓名与该地址一致的账单图片，支持 JPG/PNG，单个文件不超过 2MB。',
      'hint_face': '要求：本人正脸、双眼睁开、面部清晰无遮挡，画面中仅需包含本人面部，光线均匀、无明显阴影。',
      'click_to_upload': '上传照片',
      'btn_choose_photo': '选择照片',
      'reupload': '重新上传',
      'uploading': '正在上传',
      'first_name': '名字（英文）',
      'first_name_placeholder': '名字',
      'last_name': '姓氏（英文）',
      'last_name_placeholder': '姓氏',
      'gender_label': '性别',
      'gender_placeholder': '请选择性别',
      'gender_male': '男',
      'gender_female': '女',
      'birthday': '出生日期',
      'birthday_placeholder': '请选择出生日期',
      'certificate_number': '证件号',
      'certificate_number_placeholder': '证件号',
      'issue_date': '证件办理时间',
      'issue_date_placeholder': 'DD/MM/YYYY',
      'expiry_date': '证件到期时间',
      'expiry_date_placeholder': 'DD/MM/YYYY',
      'expiry_long_term': '长期',
      'mobile': '手机号',
      'area_code_placeholder': '区号',
      'mobile_placeholder': '请输入手机号',
      'select_area_code': '选择区号',
      'address_section_title': '账单地址',
      'state_province': '州 / 省',
      'state_province_placeholder': '州 / 省',
      'city': '城市',
      'city_placeholder': '城市',
      'street_address': '街道地址',
      'street_address_placeholder': '街道地址',
      'zip_code': '邮政编码',
      'zip_code_placeholder': '邮政编码',
      'poa_issue_date': '地址证明签发日期',
      'poa_issue_date_placeholder': 'DD/MM/YYYY',
      'submit_application': '确认提交',
      'submitting': '提交中',
      'select_nationality': '选择国籍',
      'select_country_of_residence': '选择国家',
      'select_document_type': '请选择证件类型',
      'search': '搜索国家或地区',
      'cancel': '取消',
      'confirm': '确定',
      'no_data': '未找到相关国家或地区',
      'passport': '护照',
      'id_card': '身份证',
      'hk_hkid': '香港永久居民身份证',
      'identity_verify_title': '开卡前需完成身份验证',
      'identity_verify_desc':
          '根据发卡机构合规要求，2026 年 10 月 27 日及之后新开的卡片需先完成身份验证，通过后即可激活。',
      'identity_verify_duration': '验证仅需一次，约需 3–5 分钟。',
      'identity_verify_privacy': '您提交的身份信息仅用于合规身份核验，并按相关法律法规加密存储。',
      'identity_verify_later_btn': '稍后再说',
      'identity_verify_btn': '去认证',
      'input_email_title': '输入新邮箱',
      'input_email_desc': '您当前账号绑定的邮箱已被占用或不可用，请输入新的邮箱地址以继续。',
      'email_label': '邮箱',
      'email_placeholder': '请输入邮箱地址',
      'email_invalid': '请输入有效的邮箱格式',
      'result_reviewing_title': '审核中',
      'result_reviewing_desc':
          '我们已收到您的身份验证材料，正在进行审核。审核期间请勿重复提交材料。如需补充材料，我们会通过站内通知与您联系。',
      'result_approved_title': '审核通过',
      'result_approved_desc': '您已通过身份验证审核，现在可以继续绑定银行卡',
      'result_rejected_title': '审核未通过',
      'result_rejected_desc': '很抱歉，您的身份验证材料未通过审核。请重新提交身份证件正反面及人脸照片。',
      'reject_reason_prefix': '失败原因：',
      'resubmit_btn': '重新上传材料',
      'result_bind_card_btn': '绑定银行卡',
      'back_to_card_home': '返回Xcard首页',
      'err_english_name_only': '仅支持英文字母与空格，长度 1-25 位',
      'err_ascii_only': '仅支持英文、数字及常用符号',
      'err_street_length': '详细地址长度需在 6-40 个字符之间',
      'err_mobile_invalid': '请输入 5-20 位数字手机号',
      'err_zip_invalid': '请输入有效的邮政编码（1-10 位字母或数字）',
      'err_cert_invalid': '请输入有效的证件号码（5-20 位字母或数字）',
      'err_age_range': '申请人年龄需在 18 至 65 周岁之间',
      'err_expiry_min_days': '证件有效期需大于当前日期至少 10 天',
      'err_poa_issue_required': '请选择地址证明签发日期',
      'err_poa_issue_future': '地址证明签发日期不能晚于今天',
      'err_poa_issue_range': '地址证明签发日期不能晚于今天',
      'err_issue_after_today': '签发日期不能晚于今天',
      'err_issue_before_expiry': '证件办理时间需早于证件到期时间',
      'err_please_complete_form': '请完善所有必填项并修正格式错误',
      'msg_image_only': '请上传 JPG 或 PNG 图片',
      'msg_image_exceed_2mb': '单个图片大小不能超过 2MB',
      'upload_failed_retry': '上传失败，请重试',
      'submit_failed_retry': '提交失败，请稍后重试',
      'home_b2c_reviewing_title': '信息审核中',
      'home_b2c_reviewing_banner': '预计3-20分钟，请稍后查看结果',
      'home_b2c_rejected_title': '信息审核失败',
      'home_b2c_rejected_banner': '可更换持卡人实名信息后重新提交',
      'home_b2c_resubmit_action': '去查看',
      'home_bind_status_processing': '卡片绑定处理中，请稍候...',
      'home_bind_status_failed': '卡片绑定失败，请核对信息后重试',
      'home_bind_status_change_email': '当前绑定邮箱不可用，请更换新邮箱以继续绑卡',
      'home_bind_change_email_action': '更换邮箱',
      'email_update_success': '邮箱更换成功',
    },
    'zh_TW': {
      'page_title': '開卡申請',
      'step1_title': '選擇國家或地區',
      'step1_subtitle': '請根據您身份證明文件簽發地選擇，以便我們為您提供可用的開卡方案',
      'nationality': '國籍',
      'please_select_nationality': '請選擇國籍',
      'title_eligibility': '開卡資格說明',
      'eligibility_1': '1. 受監管及發卡機構限制，中國大陸地區暫不支持開通賬戶。',
      'eligibility_2': '2. 若您持有下列任一有效境外身份證明，仍可提交綁卡申請：',
      'eligibility_hk_permanent': '- 香港特別行政區永久性居民身份證',
      'eligibility_hk_non_permanent': '- 香港特別行政區居民身份證（非永久性）',
      'eligibility_permit': '- 有效長期工作或留學准證（如新加坡 EP、SP、WP 等）',
      'eligibility_other': '- 其他受認可的境外合法身份證明',
      'eligibility_3': '3. 所有證件須在有效期內，且姓名、出生日期等資訊與您填寫的資訊完全一致。',
      'next_step': '繼續',
      'country_of_residence': '國家 / 地區',
      'country_placeholder': '選擇國家',
      'document_type': '證件類型',
      'document_type_note': '簽發國家或地區必須與您的國籍一致。',
      'please_select': '請選擇',
      'privacy_protect_notice': '您的資訊僅用於身份驗證，並將受到隱私保護。',
      'step2_title': '提交身份證明材料',
      'step2_subtitle': '按要求上傳以下材料，照片須清晰、完整、四角可見。',
      'section_basic': '基礎資訊',
      'section_address': '賬單地址',
      'hint_address_english':
          '請用英文填寫您水電費賬單或信用卡賬單上顯示的地址，確保與賬單一致。可使用水電燃氣賬單、銀行對賬單、信用卡賬單、政府稅單、租賃合同等。',
      'section_documents': '身份證明材料',
      'hint_documents': '按要求上傳以下材料，照片須清晰、完整、四角可見。',
      'upload_passport_photo': '人臉',
      'upload_id_front_photo': '證件正面照片',
      'upload_id_back_photo': '證件背面照片',
      'upload_poa_photo': '地址證明POA',
      'upload_poa_hint': '請上傳姓名與此地址一致的帳單圖片，支援 JPG/PNG，單個檔案不超過 2MB。',
      'hint_face': '要求：本人正臉、雙眼睜開、面部清晰無遮擋，畫面中僅需包含本人面部，光線均勻、無明顯陰影。',
      'click_to_upload': '上傳照片',
      'btn_choose_photo': '選擇照片',
      'reupload': '重新上傳',
      'uploading': '正在上傳',
      'first_name': '名字（英文）',
      'first_name_placeholder': '名字',
      'last_name': '姓氏（英文）',
      'last_name_placeholder': '姓氏',
      'gender_label': '性別',
      'gender_placeholder': '請選擇性別',
      'gender_male': '男',
      'gender_female': '女',
      'birthday': '出生日期',
      'birthday_placeholder': '請選擇出生日期',
      'certificate_number': '證件號',
      'certificate_number_placeholder': '證件號',
      'issue_date': '證件辦理時間',
      'issue_date_placeholder': 'DD/MM/YYYY',
      'expiry_date': '證件到期時間',
      'expiry_date_placeholder': 'DD/MM/YYYY',
      'expiry_long_term': '長期',
      'mobile': '手機號',
      'area_code_placeholder': '區號',
      'mobile_placeholder': '請輸入手機號',
      'select_area_code': '選擇區號',
      'address_section_title': '賬單地址',
      'state_province': '州 / 省',
      'state_province_placeholder': '州 / 省',
      'city': '城市',
      'city_placeholder': '城市',
      'street_address': '街道地址',
      'street_address_placeholder': '街道地址',
      'zip_code': '郵政編碼',
      'zip_code_placeholder': '郵政編碼',
      'poa_issue_date': '地址證明簽發日期',
      'poa_issue_date_placeholder': 'DD/MM/YYYY',
      'submit_application': '確認提交',
      'submitting': '提交中',
      'select_nationality': '選擇國籍',
      'select_country_of_residence': '選擇國家',
      'select_document_type': '請選擇證件類型',
      'search': '搜索國家或地區',
      'cancel': '取消',
      'confirm': '確定',
      'no_data': '未找到相關國家或地區',
      'passport': '護照',
      'id_card': '身份證',
      'hk_hkid': '香港永久居民身份證',
      'identity_verify_title': '開卡前需完成身份驗證',
      'identity_verify_desc':
          '根據發卡機構合規要求，2026 年 10 月 27 日及之後新開的卡片需先完成身份驗證，通過後即可激活。',
      'identity_verify_duration': '驗證僅需一次，約需 3–5 分鐘。',
      'identity_verify_privacy': '您提交的身份資訊僅用於合規身份核驗，並按相關法律法規加密存儲。',
      'identity_verify_later_btn': '稍後再說',
      'identity_verify_btn': '去認證',
      'input_email_title': '輸入新郵箱',
      'input_email_desc': '您目前帳號綁定的郵箱已被佔用或不可用，請輸入新的郵箱地址以繼續。',
      'email_label': '郵箱',
      'email_placeholder': '請輸入郵箱地址',
      'email_invalid': '請輸入有效的郵箱格式',
      'result_reviewing_title': '審核中',
      'result_reviewing_desc':
          '我們已收到您的身份驗證材料，正在進行審核。審核期間請勿重複提交材料。如需補充材料，我們會通過站內通知與您聯繫。',
      'result_approved_title': '審核通過',
      'result_approved_desc': '您已通過身份驗證審核，現在可以繼續綁定銀行卡',
      'result_rejected_title': '審核未通過',
      'result_rejected_desc': '很抱歉，您的身份驗證材料未通過審核。請重新提交身份證件正反面及人臉照片。',
      'reject_reason_prefix': '失敗原因：',
      'resubmit_btn': '重新上傳材料',
      'result_bind_card_btn': '綁定銀行卡',
      'back_to_card_home': '返回Xcard首頁',
      'err_english_name_only': '僅支援英文字母與空格，長度 1-25 位',
      'err_ascii_only': '僅支援英文、數字及常用符號',
      'err_street_length': '詳細地址長度需在 6-40 個字元之間',
      'err_mobile_invalid': '請輸入 5-20 位數字手機號',
      'err_zip_invalid': '請輸入有效的郵政編碼（1-10 位字母或數字）',
      'err_cert_invalid': '請輸入有效的證件號碼（5-20 位字母或數字）',
      'err_age_range': '申請人年齡需在 18 至 65 週歲之間',
      'err_expiry_min_days': '證件有效期需大於當前日期至少 10 天',
      'err_poa_issue_required': '請選擇地址證明簽發日期',
      'err_poa_issue_future': '地址證明簽發日期不能晚於今天',
      'err_poa_issue_range': '地址證明簽發日期不能晚於今天',
      'err_issue_after_today': '簽發日期不能晚於今天',
      'err_issue_before_expiry': '證件辦理時間需早於證件到期時間',
      'err_please_complete_form': '請完善所有必填項並修正格式錯誤',
      'msg_image_only': '請上傳 JPG 或 PNG 圖片',
      'msg_image_exceed_2mb': '單個圖片大小不能超過 2MB',
      'upload_failed_retry': '上傳失敗，請重試',
      'submit_failed_retry': '提交失敗，請稍後重試',
      'home_b2c_reviewing_title': '資訊審核中',
      'home_b2c_reviewing_banner': '預計3-20分鐘，請稍後查看結果',
      'home_b2c_rejected_title': '資訊審核失敗',
      'home_b2c_rejected_banner': '可更換持卡人實名資訊後重新提交',
      'home_b2c_resubmit_action': '去查看',
      'home_bind_status_processing': '卡片綁定處理中，請稍候...',
      'home_bind_status_failed': '卡片綁定失敗，請核對資訊後重試',
      'home_bind_status_change_email': '目前綁定郵箱不可用，請更換新郵箱以繼續綁卡',
      'home_bind_change_email_action': '更換郵箱',
      'email_update_success': '郵箱更換成功',
    },
    'en': {
      'page_title': 'Card Application',
      'step1_title': 'Select Country or Region',
      'step1_subtitle':
          'Select the place where your identity document was issued so we can offer an available card plan.',
      'nationality': 'Nationality',
      'please_select_nationality': 'Select nationality',
      'title_eligibility': 'Card Eligibility',
      'eligibility_1':
          '1. Due to regulatory and issuer restrictions, accounts are not available in mainland China.',
      'eligibility_2':
          '2. If you hold any of the following valid overseas identity documents, you can still apply to bind a card:',
      'eligibility_hk_permanent': '- Hong Kong Permanent Identity Card',
      'eligibility_hk_non_permanent':
          '- Hong Kong Identity Card (non-permanent)',
      'eligibility_permit':
          '- A valid long-term work or study pass (such as Singapore EP, SP, or WP)',
      'eligibility_other':
          '- Other recognized lawful overseas identity documents',
      'eligibility_3':
          '3. All documents must be within their validity period, and the name, date of birth, and other details must exactly match the information you provide.',
      'next_step': 'Continue',
      'country_of_residence': 'Country/Region',
      'country_placeholder': 'Select country',
      'document_type': 'Document Type',
      'document_type_note':
          'The issuing country or region must match your nationality.',
      'please_select': 'Please select',
      'privacy_protect_notice':
          'Your information is only used for identity verification and is protected.',
      'step2_title': 'Submit Identity Documents',
      'step2_subtitle':
          'Upload the following documents as required. Photos must be clear and complete, with all four corners visible.',
      'section_basic': 'Basic Information',
      'section_address': 'Billing Address',
      'hint_address_english':
          'Please enter in English the address shown on your utility or credit card bill, and make sure it matches the bill. You may use a utility bill, bank statement, credit card statement, government tax bill, or lease agreement.',
      'section_documents': 'Identity Documents',
      'hint_documents':
          'Upload the following documents as required. Photos must be clear and complete, with all four corners visible.',
      'upload_passport_photo': 'Face Photo',
      'upload_id_front_photo': 'Front of Document',
      'upload_id_back_photo': 'Back of Document',
      'upload_poa_photo': 'Proof of Address (POA)',
      'upload_poa_hint':
          'Please upload a bill image with the same name and this address. JPG/PNG only, within 2MB.',
      'hint_face':
          'Requirements: a front-facing photo of yourself with both eyes open and your face clear and unobstructed.',
      'click_to_upload': 'Upload Photo',
      'btn_choose_photo': 'Choose Photo',
      'reupload': 'Re-upload',
      'uploading': 'Uploading',
      'first_name': 'First Name (English)',
      'first_name_placeholder': 'First name',
      'last_name': 'Last Name (English)',
      'last_name_placeholder': 'Last name',
      'gender_label': 'Gender',
      'gender_placeholder': 'Select gender',
      'gender_male': 'Male',
      'gender_female': 'Female',
      'birthday': 'Date of Birth',
      'birthday_placeholder': 'Select date of birth',
      'certificate_number': 'Document Number',
      'certificate_number_placeholder': 'Document number',
      'issue_date': 'Document Issue Date',
      'issue_date_placeholder': 'DD/MM/YYYY',
      'expiry_date': 'Document Expiry Date',
      'expiry_date_placeholder': 'DD/MM/YYYY',
      'expiry_long_term': 'Long-term',
      'mobile': 'Mobile Number',
      'area_code_placeholder': 'Code',
      'mobile_placeholder': 'Enter mobile number',
      'select_area_code': 'Select Area Code',
      'address_section_title': 'Billing Address',
      'state_province': 'State/Province',
      'state_province_placeholder': 'State/Province',
      'city': 'City',
      'city_placeholder': 'City',
      'street_address': 'Street Address',
      'street_address_placeholder': 'Street address',
      'zip_code': 'Postal Code',
      'zip_code_placeholder': 'Postal code',
      'poa_issue_date': 'POA Issue Date',
      'poa_issue_date_placeholder': 'DD/MM/YYYY',
      'submit_application': 'Confirm and Submit',
      'submitting': 'Submitting',
      'select_nationality': 'Select Nationality',
      'select_country_of_residence': 'Select Country',
      'select_document_type': 'Select document type',
      'search': 'Search',
      'cancel': 'Cancel',
      'confirm': 'Confirm',
      'no_data': 'No matching country or region',
      'passport': 'Passport',
      'id_card': 'ID Card',
      'hk_hkid': 'Hong Kong Permanent Identity Card',
      'identity_verify_title':
          'Identity verification is required before opening a card',
      'identity_verify_desc':
          'Under the card issuer’s compliance requirements, cards opened on or after October 27, 2026 must complete identity verification before they can be activated.',
      'identity_verify_duration':
          'Verification is required only once and takes about 3–5 minutes.',
      'identity_verify_privacy':
          'The identity information you submit is used only for compliance verification and is stored encrypted in accordance with applicable laws and regulations.',
      'identity_verify_later_btn': 'Later',
      'identity_verify_btn': 'Verify now',
      'input_email_title': 'Enter New Email',
      'input_email_desc':
          'Your current email is unavailable or already in use. Please enter a new email address.',
      'email_label': 'Email',
      'email_placeholder': 'Enter email address',
      'email_invalid': 'Please enter a valid email address',
      'result_reviewing_title': 'Under Review',
      'result_reviewing_desc':
          'Your identity verification is under review. Please wait.',
      'result_approved_title': 'Approved',
      'result_approved_desc':
          'Your identity verification has been approved. You can now continue binding your bank card.',
      'result_rejected_title': 'Not Approved',
      'result_rejected_desc':
          'Sorry, your identity documents were not approved. Please resubmit the front and back of your identity document and a face photo.',
      'reject_reason_prefix': 'Reason: ',
      'resubmit_btn': 'Resubmit Documents',
      'result_bind_card_btn': 'Bind Bank Card',
      'back_to_card_home': 'Back to Xcard Home',
      'err_english_name_only': 'English letters and spaces only (1-25 chars)',
      'err_ascii_only': 'English letters, digits, and standard symbols only',
      'err_street_length': 'Street address must be 6-40 characters',
      'err_mobile_invalid': 'Please enter a 5-20 digit phone number',
      'err_zip_invalid': 'Please enter a valid postal code (1-10 alphanumeric)',
      'err_cert_invalid':
          'Please enter a valid document number (5-20 alphanumeric)',
      'err_age_range': 'Applicant age must be between 18 and 65 years old',
      'err_expiry_min_days':
          'Document expiry date must be at least 10 days in the future',
      'err_poa_issue_required': 'Please select the POA issue date',
      'err_poa_issue_future': 'POA issue date cannot be later than today',
      'err_poa_issue_range': 'POA issue date cannot be later than today',
      'err_issue_after_today': 'Issue date cannot be in the future',
      'err_issue_before_expiry':
          'Document issue date must be earlier than the document expiry date',
      'err_please_complete_form':
          'Please complete all required fields and fix errors',
      'msg_image_only': 'Please upload a JPG or PNG image',
      'msg_image_exceed_2mb': 'Image size cannot exceed 2MB',
      'upload_failed_retry': 'Upload failed, please retry',
      'submit_failed_retry': 'Submission failed, please try again later',
      'home_b2c_reviewing_title': 'Information under review',
      'home_b2c_reviewing_banner':
          'Estimated 3–20 minutes. Please check the result later',
      'home_b2c_rejected_title': 'Information review failed',
      'home_b2c_rejected_banner':
          'You can update the cardholder identity and submit again',
      'home_b2c_resubmit_action': 'View',
      'home_bind_status_processing': 'Card binding in progress, please wait...',
      'home_bind_status_failed':
          'Card binding failed, please check and try again',
      'home_bind_status_change_email':
          'Current email is unavailable. Please change email to continue binding',
      'home_bind_change_email_action': 'Change Email',
      'email_update_success': 'Email updated successfully',
    },
  };

  /// 按当前应用语言或显式传入语言码解析对应多语言文案
  static String tr(
    BuildContext? context,
    String key, {
    String? langOverride,
  }) {
    final lang = langOverride ??
        MSXGlobalTransferStrings.getCurrentLanguageCode(context);
    final dict = _localizedValues[lang] ?? _localizedValues['en']!;
    return dict[key] ??
        _localizedValues['en']?[key] ??
        _localizedValues['zh']?[key] ??
        key;
  }

  /// 解析开卡图片上传异常对应的多语言提示文案（优先匹配开卡专属 JPG/PNG 与 2MB 限制词条，其余委托全球速汇统一映射）
  static String resolveUploadErrorToast(
    BuildContext? context,
    Object error, {
    String? langOverride,
  }) {
    if (error is MSXXCardFileUploadException) {
      final key = error.trKey?.trim() ?? '';
      if (key.isNotEmpty &&
          (_localizedValues['en']?.containsKey(key) == true ||
              _localizedValues['zh']?.containsKey(key) == true)) {
        return tr(context, key, langOverride: langOverride);
      }
    }
    return MSXGlobalTransferStrings.resolveUploadErrorToast(context, error);
  }
}
