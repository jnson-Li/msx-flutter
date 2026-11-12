/// XCard B2C 开卡全量 ISO 3166-1 二字国家/地区多语言名称与国际电话区号映射表
///
/// 对齐 Web 端 `src/view/xcard/open-card/index.jsx` 的 `Intl.DisplayNames` 地区名称解析
/// 以及 `src/view/global-transfer/data/tel-phone.js` 的默认顺序与区号配置。
class MSXXCardIsoRegionRecord {
  final String code;
  final String standardCode;
  final String nameZh;
  final String nameZhTw;
  final String nameEn;
  final String areaCode;
  final bool inWebTelPhoneTable;

  const MSXXCardIsoRegionRecord(
    this.code,
    this.standardCode,
    this.nameZh,
    this.nameZhTw,
    this.nameEn,
    this.areaCode,
    this.inWebTelPhoneTable,
  );
}

class MSXXCardIsoRegionsData {
  MSXXCardIsoRegionsData._();

  /// 对齐 Web 端 `tel-phone.js` 的默认地区顺序（当 `nationality-list` 返回空数组不限制时使用）
  static const List<String> webTelPhoneOrder = <String>[
    'AU',
    'BD',
    'KH',
    'CN',
    'HK',
    'IN',
    'ID',
    'JP',
    'MY',
    'PK',
    'PH',
    'SG',
    'KR',
    'TW',
    'TH',
    'VN',
    'GB',
    'US',
    'AE',
    'AR',
    'AZ',
    'BR',
    'BN',
    'CA',
    'CL',
    'DK',
    'IL',
    'MX',
    'MN',
    'MA',
    'PL',
    'SA',
    'SE',
    'CH',
    'TR',
    'FR',
    'CD',
    'AD',
    'LA',
    'MO',
    'MV',
    'PS',
    'NL',
    'DE',
    'IT',
    'ES',
    'AT',
    'BE',
    'GR',
    'KE',
    'GH',
    'MW',
    'MZ',
    'TZ',
    'UG',
    'XK',
    'HU',
    'SI',
    'AM',
    'AX',
    'AL',
    'DZ',
    'AO',
    'AQ',
    'AW',
    'BH',
    'BZ',
    'BJ',
    'BT',
    'BO',
    'BQ',
    'BA',
    'BW',
    'BV',
    'IO',
    'BG',
    'BF',
    'CV',
    'CM',
    'TD',
    'CX',
    'CC',
    'CO',
    'KM',
    'CG',
    'CK',
    'CR',
    'HR',
    'CW',
    'CY',
    'CZ',
    'DJ',
    'EC',
    'SV',
    'GQ',
    'ER',
    'EE',
    'SZ',
    'ET',
    'FK',
    'FO',
    'FJ',
    'FI',
    'GF',
    'PF',
    'TF',
    'GA',
    'GM',
    'GE',
    'GI',
    'GL',
    'GP',
    'GT',
    'GG',
    'GN',
    'GW',
    'GY',
    'HT',
    'HM',
    'HN',
    'IS',
    'IQ',
    'IE',
    'IM',
    'CI',
    'JE',
    'JO',
    'KZ',
    'KI',
    'KW',
    'KG',
    'LV',
    'LB',
    'LS',
    'LI',
    'LT',
    'LU',
    'MG',
    'ML',
    'MT',
    'MH',
    'MQ',
    'MR',
    'MU',
    'YT',
    'FM',
    'MC',
    'ME',
    'NA',
    'NR',
    'NP',
    'NC',
    'NZ',
    'NI',
    'NE',
    'NU',
    'NF',
    'MK',
    'NO',
    'OM',
    'PW',
    'PA',
    'PG',
    'PY',
    'PE',
    'PN',
    'PT',
    'PR',
    'QA',
    'MD',
    'RE',
    'RO',
    'RW',
    'BL',
    'MF',
    'PM',
    'WS',
    'SM',
    'ST',
    'SN',
    'SC',
    'SL',
    'SK',
    'SB',
    'GS',
    'LK',
    'SR',
    'SJ',
    'TJ',
    'TL',
    'TG',
    'TK',
    'TO',
    'TN',
    'TM',
    'TV',
    'UY',
    'UZ',
    'VU',
    'WF',
    'EH',
    'YE',
    'ZM'
  ];

  /// 全量 ISO 二字码映射表（覆盖 `region-options`、`nationality-list` 及 `tel-phone.js` 所有国家/地区）
  static const Map<String, MSXXCardIsoRegionRecord> regionsByIso2 =
      <String, MSXXCardIsoRegionRecord>{
    'AC': MSXXCardIsoRegionRecord(
        'AC', 'AC', '阿森松岛', '阿森松島', 'Ascension Island', '247', false),
    'AD': MSXXCardIsoRegionRecord(
        'AD', 'AND', '安道尔', '安道爾', 'Andorra', '376', true),
    'AE': MSXXCardIsoRegionRecord('AE', 'ARE', '阿拉伯联合酋长国', '阿拉伯聯合大公國',
        'United Arab Emirates', '971', true),
    'AF': MSXXCardIsoRegionRecord(
        'AF', 'AF', '阿富汗', '阿富汗', 'Afghanistan', '93', false),
    'AG': MSXXCardIsoRegionRecord(
        'AG', 'AG', '安提瓜和巴布达', '安地卡及巴布達', 'Antigua & Barbuda', '1268', false),
    'AI': MSXXCardIsoRegionRecord(
        'AI', 'AI', '安圭拉', '安奎拉', 'Anguilla', '1264', false),
    'AL': MSXXCardIsoRegionRecord(
        'AL', 'ALB', '阿尔巴尼亚', '阿爾巴尼亞', 'Albania', '355', true),
    'AM': MSXXCardIsoRegionRecord(
        'AM', 'ARM', '亚美尼亚', '亞美尼亞', 'Armenia', '374', true),
    'AN':
        MSXXCardIsoRegionRecord('AN', 'AN', '库拉索', '庫拉索', 'Curaçao', '', false),
    'AO': MSXXCardIsoRegionRecord(
        'AO', 'AGO', '安哥拉', '安哥拉', 'Angola', '244', true),
    'AQ': MSXXCardIsoRegionRecord(
        'AQ', 'ATA', '南极洲', '南極洲', 'Antarctica', '672', true),
    'AR': MSXXCardIsoRegionRecord(
        'AR', 'ARG', '阿根廷', '阿根廷', 'Argentina', '54', true),
    'AS': MSXXCardIsoRegionRecord(
        'AS', 'AS', '美属萨摩亚', '美屬薩摩亞', 'American Samoa', '1684', false),
    'AT': MSXXCardIsoRegionRecord(
        'AT', 'AUT', '奥地利', '奧地利', 'Austria', '43', true),
    'AU': MSXXCardIsoRegionRecord(
        'AU', 'AUS', '澳大利亚', '澳洲', 'Australia', '61', true),
    'AW': MSXXCardIsoRegionRecord(
        'AW', 'ABW', '阿鲁巴', '荷屬阿魯巴', 'Aruba', '297', true),
    'AX': MSXXCardIsoRegionRecord(
        'AX', 'ALA', '奥兰群岛', '奧蘭群島', 'Åland Islands', '358', true),
    'AZ': MSXXCardIsoRegionRecord(
        'AZ', 'AZE', '阿塞拜疆', '亞塞拜然', 'Azerbaijan', '994', true),
    'BA': MSXXCardIsoRegionRecord('BA', 'BIH', '波斯尼亚和黑塞哥维那', '波士尼亞與赫塞哥維納',
        'Bosnia & Herzegovina', '387', true),
    'BB': MSXXCardIsoRegionRecord(
        'BB', 'BB', '巴巴多斯', '巴貝多', 'Barbados', '1246', false),
    'BD': MSXXCardIsoRegionRecord(
        'BD', 'BGD', '孟加拉国', '孟加拉', 'Bangladesh', '880', true),
    'BE': MSXXCardIsoRegionRecord(
        'BE', 'BEL', '比利时', '比利時', 'Belgium', '32', true),
    'BF': MSXXCardIsoRegionRecord(
        'BF', 'BFA', '布基纳法索', '布吉納法索', 'Burkina Faso', '226', true),
    'BG': MSXXCardIsoRegionRecord(
        'BG', 'BGR', '保加利亚', '保加利亞', 'Bulgaria', '359', true),
    'BH': MSXXCardIsoRegionRecord(
        'BH', 'BHR', '巴林', '巴林', 'Bahrain', '973', true),
    'BI': MSXXCardIsoRegionRecord(
        'BI', 'BI', '布隆迪', '蒲隆地', 'Burundi', '257', false),
    'BJ':
        MSXXCardIsoRegionRecord('BJ', 'BEN', '贝宁', '貝南', 'Benin', '229', true),
    'BL': MSXXCardIsoRegionRecord(
        'BL', 'BLM', '圣巴泰勒米', '聖巴瑟米', 'St. Barthélemy', '590', true),
    'BM': MSXXCardIsoRegionRecord(
        'BM', 'BM', '百慕大', '百慕達', 'Bermuda', '1441', false),
    'BN':
        MSXXCardIsoRegionRecord('BN', 'BRN', '文莱', '汶萊', 'Brunei', '673', true),
    'BO': MSXXCardIsoRegionRecord(
        'BO', 'BOL', '玻利维亚', '玻利維亞', 'Bolivia', '591', true),
    'BQ': MSXXCardIsoRegionRecord(
        'BQ', 'BES', '荷属加勒比区', '荷蘭加勒比區', 'Caribbean Netherlands', '599', true),
    'BR':
        MSXXCardIsoRegionRecord('BR', 'BRA', '巴西', '巴西', 'Brazil', '55', true),
    'BS': MSXXCardIsoRegionRecord(
        'BS', 'BS', '巴哈马', '巴哈馬', 'Bahamas', '1242', false),
    'BT':
        MSXXCardIsoRegionRecord('BT', 'BTN', '不丹', '不丹', 'Bhutan', '975', true),
    'BU': MSXXCardIsoRegionRecord(
        'BU', 'BU', '缅甸', '緬甸', 'Myanmar (Burma)', '', false),
    'BV': MSXXCardIsoRegionRecord(
        'BV', 'BVT', '布韦岛', '布威島', 'Bouvet Island', '47', true),
    'BW': MSXXCardIsoRegionRecord(
        'BW', 'BWA', '博茨瓦纳', '波札那', 'Botswana', '267', true),
    'BY': MSXXCardIsoRegionRecord(
        'BY', 'BLR', '白俄罗斯', '白俄羅斯', 'Belarus', '375', false),
    'BZ': MSXXCardIsoRegionRecord(
        'BZ', 'BLZ', '伯利兹', '貝里斯', 'Belize', '501', true),
    'CA':
        MSXXCardIsoRegionRecord('CA', 'CAN', '加拿大', '加拿大', 'Canada', '1', true),
    'CC': MSXXCardIsoRegionRecord('CC', 'CCK', '科科斯（基林）群岛', '科克斯（基靈）群島',
        'Cocos (Keeling) Islands', '61', true),
    'CD': MSXXCardIsoRegionRecord(
        'CD', 'COD', '刚果（金）', '剛果（金夏沙）', 'Congo - Kinshasa', '243', true),
    'CF': MSXXCardIsoRegionRecord(
        'CF', 'CF', '中非共和国', '中非共和國', 'Central African Republic', '236', false),
    'CG': MSXXCardIsoRegionRecord(
        'CG', 'COG', '刚果（布）', '剛果（布拉薩）', 'Congo - Brazzaville', '242', true),
    'CH': MSXXCardIsoRegionRecord(
        'CH', 'CHE', '瑞士', '瑞士', 'Switzerland', '41', true),
    'CI': MSXXCardIsoRegionRecord(
        'CI', 'CIV', '科特迪瓦', '象牙海岸', 'Côte d’Ivoire', '225', true),
    'CK': MSXXCardIsoRegionRecord(
        'CK', 'COK', '库克群岛', '庫克群島', 'Cook Islands', '682', true),
    'CL': MSXXCardIsoRegionRecord('CL', 'CHL', '智利', '智利', 'Chile', '56', true),
    'CM': MSXXCardIsoRegionRecord(
        'CM', 'CMR', '喀麦隆', '喀麥隆', 'Cameroon', '237', true),
    'CN': MSXXCardIsoRegionRecord('CN', 'CHN', '中国', '中國', 'China', '86', true),
    'CO': MSXXCardIsoRegionRecord(
        'CO', 'COL', '哥伦比亚', '哥倫比亞', 'Colombia', '57', true),
    'CP': MSXXCardIsoRegionRecord(
        'CP', 'CP', '克利珀顿岛', '克里派頓島', 'Clipperton Island', '', false),
    'CQ': MSXXCardIsoRegionRecord('CQ', 'CQ', '萨克岛', '薩克島', 'Sark', '', false),
    'CR': MSXXCardIsoRegionRecord(
        'CR', 'CRI', '哥斯达黎加', '哥斯大黎加', 'Costa Rica', '506', true),
    'CS': MSXXCardIsoRegionRecord(
        'CS', 'CS', '塞尔维亚', '塞爾維亞', 'Serbia', '', false),
    'CU': MSXXCardIsoRegionRecord('CU', 'CUB', '古巴', '古巴', 'Cuba', '53', false),
    'CV': MSXXCardIsoRegionRecord(
        'CV', 'CPV', '佛得角', '維德角', 'Cape Verde', '238', true),
    'CW': MSXXCardIsoRegionRecord(
        'CW', 'CUW', '库拉索', '庫拉索', 'Curaçao', '599', true),
    'CX': MSXXCardIsoRegionRecord(
        'CX', 'CXR', '圣诞岛', '聖誕島', 'Christmas Island', '61', true),
    'CY': MSXXCardIsoRegionRecord(
        'CY', 'CYP', '塞浦路斯', '賽普勒斯', 'Cyprus', '357', true),
    'CZ': MSXXCardIsoRegionRecord(
        'CZ', 'CZE', '捷克', '捷克', 'Czechia', '420', true),
    'DD': MSXXCardIsoRegionRecord('DD', 'DD', '德国', '德國', 'Germany', '', false),
    'DE':
        MSXXCardIsoRegionRecord('DE', 'DEU', '德国', '德國', 'Germany', '49', true),
    'DG': MSXXCardIsoRegionRecord(
        'DG', 'DG', '迪戈加西亚岛', '迪亞哥加西亞島', 'Diego Garcia', '', false),
    'DJ': MSXXCardIsoRegionRecord(
        'DJ', 'DJI', '吉布提', '吉布地', 'Djibouti', '253', true),
    'DK':
        MSXXCardIsoRegionRecord('DK', 'DNK', '丹麦', '丹麥', 'Denmark', '45', true),
    'DM': MSXXCardIsoRegionRecord(
        'DM', 'DM', '多米尼克', '多米尼克', 'Dominica', '1767', false),
    'DO': MSXXCardIsoRegionRecord(
        'DO', 'DO', '多米尼加共和国', '多明尼加共和國', 'Dominican Republic', '1809', false),
    'DY': MSXXCardIsoRegionRecord('DY', 'DY', '贝宁', '貝南', 'Benin', '', false),
    'DZ': MSXXCardIsoRegionRecord(
        'DZ', 'DZA', '阿尔及利亚', '阿爾及利亞', 'Algeria', '213', true),
    'EA': MSXXCardIsoRegionRecord(
        'EA', 'EA', '休达及梅利利亚', '休達與梅利利亞', 'Ceuta & Melilla', '', false),
    'EC': MSXXCardIsoRegionRecord(
        'EC', 'ECU', '厄瓜多尔', '厄瓜多', 'Ecuador', '593', true),
    'EE': MSXXCardIsoRegionRecord(
        'EE', 'EST', '爱沙尼亚', '愛沙尼亞', 'Estonia', '372', true),
    'EG':
        MSXXCardIsoRegionRecord('EG', 'EGY', '埃及', '埃及', 'Egypt', '20', false),
    'EH': MSXXCardIsoRegionRecord(
        'EH', 'ESH', '西撒哈拉', '西撒哈拉', 'Western Sahara', '212', true),
    'ER': MSXXCardIsoRegionRecord(
        'ER', 'ERI', '厄立特里亚', '厄利垂亞', 'Eritrea', '291', true),
    'ES':
        MSXXCardIsoRegionRecord('ES', 'ESP', '西班牙', '西班牙', 'Spain', '34', true),
    'ET': MSXXCardIsoRegionRecord(
        'ET', 'ETH', '埃塞俄比亚', '衣索比亞', 'Ethiopia', '251', true),
    'EU': MSXXCardIsoRegionRecord(
        'EU', 'EUR', '欧盟', '歐盟', 'European Union', '', false),
    'FI': MSXXCardIsoRegionRecord(
        'FI', 'FIN', '芬兰', '芬蘭', 'Finland', '358', true),
    'FJ': MSXXCardIsoRegionRecord('FJ', 'FJI', '斐济', '斐濟', 'Fiji', '679', true),
    'FK': MSXXCardIsoRegionRecord(
        'FK', 'FLK', '福克兰群岛', '福克蘭群島', 'Falkland Islands', '500', true),
    'FM': MSXXCardIsoRegionRecord(
        'FM', 'FSM', '密克罗尼西亚', '密克羅尼西亞', 'Micronesia', '691', true),
    'FO': MSXXCardIsoRegionRecord(
        'FO', 'FRO', '法罗群岛', '法羅群島', 'Faroe Islands', '298', true),
    'FR':
        MSXXCardIsoRegionRecord('FR', 'FRA', '法国', '法國', 'France', '33', true),
    'FX': MSXXCardIsoRegionRecord('FX', 'FX', '法国', '法國', 'France', '', false),
    'GA':
        MSXXCardIsoRegionRecord('GA', 'GAB', '加蓬', '加彭', 'Gabon', '241', true),
    'GB': MSXXCardIsoRegionRecord(
        'GB', 'GBR', '英国', '英國', 'United Kingdom', '44', true),
    'GD': MSXXCardIsoRegionRecord(
        'GD', 'GD', '格林纳达', '格瑞那達', 'Grenada', '1473', false),
    'GE': MSXXCardIsoRegionRecord(
        'GE', 'GEO', '格鲁吉亚', '喬治亞', 'Georgia', '995', true),
    'GF': MSXXCardIsoRegionRecord(
        'GF', 'GUF', '法属圭亚那', '法屬圭亞那', 'French Guiana', '594', true),
    'GG': MSXXCardIsoRegionRecord(
        'GG', 'GGY', '根西岛', '根息', 'Guernsey', '44', true),
    'GH':
        MSXXCardIsoRegionRecord('GH', 'GHA', '加纳', '迦納', 'Ghana', '233', true),
    'GI': MSXXCardIsoRegionRecord(
        'GI', 'GIB', '直布罗陀', '直布羅陀', 'Gibraltar', '350', true),
    'GL': MSXXCardIsoRegionRecord(
        'GL', 'GRL', '格陵兰', '格陵蘭', 'Greenland', '299', true),
    'GM': MSXXCardIsoRegionRecord(
        'GM', 'GMB', '冈比亚', '甘比亞', 'Gambia', '220', true),
    'GN': MSXXCardIsoRegionRecord(
        'GN', 'GIN', '几内亚', '幾內亞', 'Guinea', '224', true),
    'GP': MSXXCardIsoRegionRecord(
        'GP', 'GLP', '瓜德罗普', '瓜地洛普', 'Guadeloupe', '590', true),
    'GQ': MSXXCardIsoRegionRecord(
        'GQ', 'GNQ', '赤道几内亚', '赤道幾內亞', 'Equatorial Guinea', '240', true),
    'GR':
        MSXXCardIsoRegionRecord('GR', 'GRC', '希腊', '希臘', 'Greece', '30', true),
    'GS': MSXXCardIsoRegionRecord('GS', 'SGS', '南乔治亚和南桑威奇群岛', '南喬治亞與南三明治群島',
        'South Georgia & South Sandwich Islands', '500', true),
    'GT': MSXXCardIsoRegionRecord(
        'GT', 'GTM', '危地马拉', '瓜地馬拉', 'Guatemala', '502', true),
    'GU':
        MSXXCardIsoRegionRecord('GU', 'GU', '关岛', '關島', 'Guam', '1671', false),
    'GW': MSXXCardIsoRegionRecord(
        'GW', 'GNB', '几内亚比绍', '幾內亞比索', 'Guinea-Bissau', '245', true),
    'GY': MSXXCardIsoRegionRecord(
        'GY', 'GUY', '圭亚那', '蓋亞那', 'Guyana', '592', true),
    'HK': MSXXCardIsoRegionRecord(
        'HK', 'HKG', '中国香港', '中國香港', 'Hong Kong', '852', true),
    'HM': MSXXCardIsoRegionRecord('HM', 'HMD', '赫德岛和麦克唐纳群岛', '赫德島及麥唐納群島',
        'Heard & McDonald Islands', '672', true),
    'HN': MSXXCardIsoRegionRecord(
        'HN', 'HND', '洪都拉斯', '宏都拉斯', 'Honduras', '504', true),
    'HR': MSXXCardIsoRegionRecord(
        'HR', 'HRV', '克罗地亚', '克羅埃西亞', 'Croatia', '385', true),
    'HT':
        MSXXCardIsoRegionRecord('HT', 'HTI', '海地', '海地', 'Haiti', '509', true),
    'HU': MSXXCardIsoRegionRecord(
        'HU', 'HUN', '匈牙利', '匈牙利', 'Hungary', '36', true),
    'HV': MSXXCardIsoRegionRecord(
        'HV', 'HV', '布基纳法索', '布吉納法索', 'Burkina Faso', '', false),
    'IC': MSXXCardIsoRegionRecord(
        'IC', 'IC', '加纳利群岛', '加那利群島', 'Canary Islands', '', false),
    'ID': MSXXCardIsoRegionRecord(
        'ID', 'IDN', '印度尼西亚', '印尼', 'Indonesia', '62', true),
    'IE': MSXXCardIsoRegionRecord(
        'IE', 'IRL', '爱尔兰', '愛爾蘭', 'Ireland', '353', true),
    'IL': MSXXCardIsoRegionRecord(
        'IL', 'ISR', '以色列', '以色列', 'Israel', '972', true),
    'IM': MSXXCardIsoRegionRecord(
        'IM', 'IMN', '马恩岛', '曼島', 'Isle of Man', '44', true),
    'IN': MSXXCardIsoRegionRecord('IN', 'IND', '印度', '印度', 'India', '91', true),
    'IO': MSXXCardIsoRegionRecord('IO', 'IOT', '英属印度洋领地', '英屬印度洋領地',
        'British Indian Ocean Territory', '246', true),
    'IQ':
        MSXXCardIsoRegionRecord('IQ', 'IRQ', '伊拉克', '伊拉克', 'Iraq', '964', true),
    'IR': MSXXCardIsoRegionRecord('IR', 'IRN', '伊朗', '伊朗', 'Iran', '98', false),
    'IS': MSXXCardIsoRegionRecord(
        'IS', 'ISL', '冰岛', '冰島', 'Iceland', '354', true),
    'IT':
        MSXXCardIsoRegionRecord('IT', 'ITA', '意大利', '義大利', 'Italy', '39', true),
    'JE': MSXXCardIsoRegionRecord(
        'JE', 'JEY', '泽西岛', '澤西島', 'Jersey', '44', true),
    'JM': MSXXCardIsoRegionRecord(
        'JM', 'JM', '牙买加', '牙買加', 'Jamaica', '1876', false),
    'JO':
        MSXXCardIsoRegionRecord('JO', 'JOR', '约旦', '約旦', 'Jordan', '962', true),
    'JP': MSXXCardIsoRegionRecord('JP', 'JPN', '日本', '日本', 'Japan', '81', true),
    'KE':
        MSXXCardIsoRegionRecord('KE', 'KEN', '肯尼亚', '肯亞', 'Kenya', '254', true),
    'KG': MSXXCardIsoRegionRecord(
        'KG', 'KGZ', '吉尔吉斯斯坦', '吉爾吉斯', 'Kyrgyzstan', '996', true),
    'KH': MSXXCardIsoRegionRecord(
        'KH', 'KHM', '柬埔寨', '柬埔寨', 'Cambodia', '855', true),
    'KI': MSXXCardIsoRegionRecord(
        'KI', 'KIR', '基里巴斯', '吉里巴斯', 'Kiribati', '686', true),
    'KM': MSXXCardIsoRegionRecord(
        'KM', 'COM', '科摩罗', '葛摩', 'Comoros', '269', true),
    'KN': MSXXCardIsoRegionRecord('KN', 'KN', '圣基茨和尼维斯', '聖克里斯多福及尼維斯',
        'St. Kitts & Nevis', '1869', false),
    'KP': MSXXCardIsoRegionRecord(
        'KP', 'KP', '朝鲜', '北韓', 'North Korea', '850', false),
    'KR': MSXXCardIsoRegionRecord(
        'KR', 'KOR', '韩国', '南韓', 'South Korea', '82', true),
    'KW': MSXXCardIsoRegionRecord(
        'KW', 'KWT', '科威特', '科威特', 'Kuwait', '965', true),
    'KY': MSXXCardIsoRegionRecord(
        'KY', 'KY', '开曼群岛', '開曼群島', 'Cayman Islands', '1345', false),
    'KZ': MSXXCardIsoRegionRecord(
        'KZ', 'KAZ', '哈萨克斯坦', '哈薩克', 'Kazakhstan', '7', true),
    'LA': MSXXCardIsoRegionRecord('LA', 'LAO', '老挝', '寮國', 'Laos', '856', true),
    'LB': MSXXCardIsoRegionRecord(
        'LB', 'LBN', '黎巴嫩', '黎巴嫩', 'Lebanon', '961', true),
    'LC': MSXXCardIsoRegionRecord(
        'LC', 'LC', '圣卢西亚', '聖露西亞', 'St. Lucia', '1758', false),
    'LI': MSXXCardIsoRegionRecord(
        'LI', 'LIE', '列支敦士登', '列支敦斯登', 'Liechtenstein', '423', true),
    'LK': MSXXCardIsoRegionRecord(
        'LK', 'LKA', '斯里兰卡', '斯里蘭卡', 'Sri Lanka', '94', true),
    'LR': MSXXCardIsoRegionRecord(
        'LR', 'LR', '利比里亚', '賴比瑞亞', 'Liberia', '231', false),
    'LS': MSXXCardIsoRegionRecord(
        'LS', 'LSO', '莱索托', '賴索托', 'Lesotho', '266', true),
    'LT': MSXXCardIsoRegionRecord(
        'LT', 'LTU', '立陶宛', '立陶宛', 'Lithuania', '370', true),
    'LU': MSXXCardIsoRegionRecord(
        'LU', 'LUX', '卢森堡', '盧森堡', 'Luxembourg', '352', true),
    'LV': MSXXCardIsoRegionRecord(
        'LV', 'LVA', '拉脱维亚', '拉脫維亞', 'Latvia', '371', true),
    'LY': MSXXCardIsoRegionRecord(
        'LY', 'LY', '利比亚', '利比亞', 'Libya', '218', false),
    'MA': MSXXCardIsoRegionRecord(
        'MA', 'MAR', '摩洛哥', '摩洛哥', 'Morocco', '212', true),
    'MC': MSXXCardIsoRegionRecord(
        'MC', 'MCO', '摩纳哥', '摩納哥', 'Monaco', '377', true),
    'MD': MSXXCardIsoRegionRecord(
        'MD', 'MDA', '摩尔多瓦', '摩爾多瓦', 'Moldova', '373', true),
    'ME': MSXXCardIsoRegionRecord(
        'ME', 'MNE', '黑山', '蒙特內哥羅', 'Montenegro', '382', true),
    'MF': MSXXCardIsoRegionRecord(
        'MF', 'MAF', '法属圣马丁', '法屬聖馬丁', 'St. Martin', '590', true),
    'MG': MSXXCardIsoRegionRecord(
        'MG', 'MDG', '马达加斯加', '馬達加斯加', 'Madagascar', '261', true),
    'MH': MSXXCardIsoRegionRecord(
        'MH', 'MHL', '马绍尔群岛', '馬紹爾群島', 'Marshall Islands', '692', true),
    'MK': MSXXCardIsoRegionRecord(
        'MK', 'MKD', '北马其顿', '北馬其頓', 'North Macedonia', '389', true),
    'ML': MSXXCardIsoRegionRecord('ML', 'MLI', '马里', '馬利', 'Mali', '223', true),
    'MM': MSXXCardIsoRegionRecord(
        'MM', 'MMR', '缅甸', '緬甸', 'Myanmar (Burma)', '95', false),
    'MN': MSXXCardIsoRegionRecord(
        'MN', 'MNG', '蒙古', '蒙古', 'Mongolia', '976', true),
    'MO': MSXXCardIsoRegionRecord(
        'MO', 'MAC', '中国澳门', '中國澳門', 'Macao', '853', true),
    'MP': MSXXCardIsoRegionRecord('MP', 'MP', '北马里亚纳群岛', '北馬利安納群島',
        'Northern Mariana Islands', '1670', false),
    'MQ': MSXXCardIsoRegionRecord(
        'MQ', 'MTQ', '马提尼克', '馬丁尼克', 'Martinique', '596', true),
    'MR': MSXXCardIsoRegionRecord(
        'MR', 'MRT', '毛里塔尼亚', '茅利塔尼亞', 'Mauritania', '222', true),
    'MS': MSXXCardIsoRegionRecord(
        'MS', 'MS', '蒙特塞拉特', '蒙哲臘', 'Montserrat', '1664', false),
    'MT': MSXXCardIsoRegionRecord(
        'MT', 'MLT', '马耳他', '馬爾他', 'Malta', '356', true),
    'MU': MSXXCardIsoRegionRecord(
        'MU', 'MUS', '毛里求斯', '模里西斯', 'Mauritius', '230', true),
    'MV': MSXXCardIsoRegionRecord(
        'MV', 'MDV', '马尔代夫', '馬爾地夫', 'Maldives', '960', true),
    'MW': MSXXCardIsoRegionRecord(
        'MW', 'MWI', '马拉维', '馬拉威', 'Malawi', '265', true),
    'MX': MSXXCardIsoRegionRecord(
        'MX', 'MEX', '墨西哥', '墨西哥', 'Mexico', '52', true),
    'MY': MSXXCardIsoRegionRecord(
        'MY', 'MYS', '马来西亚', '馬來西亞', 'Malaysia', '60', true),
    'MZ': MSXXCardIsoRegionRecord(
        'MZ', 'MOZ', '莫桑比克', '莫三比克', 'Mozambique', '258', true),
    'NA': MSXXCardIsoRegionRecord(
        'NA', 'NAM', '纳米比亚', '納米比亞', 'Namibia', '264', true),
    'NC': MSXXCardIsoRegionRecord(
        'NC', 'NCL', '新喀里多尼亚', '新喀里多尼亞', 'New Caledonia', '687', true),
    'NE':
        MSXXCardIsoRegionRecord('NE', 'NER', '尼日尔', '尼日', 'Niger', '227', true),
    'NF': MSXXCardIsoRegionRecord(
        'NF', 'NFK', '诺福克岛', '諾福克島', 'Norfolk Island', '672', true),
    'NG': MSXXCardIsoRegionRecord(
        'NG', 'NGA', '尼日利亚', '奈及利亞', 'Nigeria', '234', false),
    'NH': MSXXCardIsoRegionRecord(
        'NH', 'NH', '瓦努阿图', '萬那杜', 'Vanuatu', '', false),
    'NI': MSXXCardIsoRegionRecord(
        'NI', 'NIC', '尼加拉瓜', '尼加拉瓜', 'Nicaragua', '505', true),
    'NL': MSXXCardIsoRegionRecord(
        'NL', 'NLD', '荷兰', '荷蘭', 'Netherlands', '31', true),
    'NO':
        MSXXCardIsoRegionRecord('NO', 'NOR', '挪威', '挪威', 'Norway', '47', true),
    'NP': MSXXCardIsoRegionRecord(
        'NP', 'NPL', '尼泊尔', '尼泊爾', 'Nepal', '977', true),
    'NR':
        MSXXCardIsoRegionRecord('NR', 'NRU', '瑙鲁', '諾魯', 'Nauru', '674', true),
    'NU':
        MSXXCardIsoRegionRecord('NU', 'NIU', '纽埃', '紐埃島', 'Niue', '683', true),
    'NZ': MSXXCardIsoRegionRecord(
        'NZ', 'NZL', '新西兰', '紐西蘭', 'New Zealand', '64', true),
    'OM': MSXXCardIsoRegionRecord('OM', 'OMN', '阿曼', '阿曼', 'Oman', '968', true),
    'PA': MSXXCardIsoRegionRecord(
        'PA', 'PAN', '巴拿马', '巴拿馬', 'Panama', '507', true),
    'PE': MSXXCardIsoRegionRecord('PE', 'PER', '秘鲁', '秘魯', 'Peru', '51', true),
    'PF': MSXXCardIsoRegionRecord(
        'PF', 'PYF', '法属波利尼西亚', '法屬玻里尼西亞', 'French Polynesia', '689', true),
    'PG': MSXXCardIsoRegionRecord(
        'PG', 'PNG', '巴布亚新几内亚', '巴布亞紐幾內亞', 'Papua New Guinea', '675', true),
    'PH': MSXXCardIsoRegionRecord(
        'PH', 'PHL', '菲律宾', '菲律賓', 'Philippines', '63', true),
    'PK': MSXXCardIsoRegionRecord(
        'PK', 'PAK', '巴基斯坦', '巴基斯坦', 'Pakistan', '92', true),
    'PL':
        MSXXCardIsoRegionRecord('PL', 'POL', '波兰', '波蘭', 'Poland', '48', true),
    'PM': MSXXCardIsoRegionRecord('PM', 'SPM', '圣皮埃尔和密克隆群岛', '聖皮埃與密克隆群島',
        'St. Pierre & Miquelon', '508', true),
    'PN': MSXXCardIsoRegionRecord(
        'PN', 'PCN', '皮特凯恩群岛', '皮特肯群島', 'Pitcairn Islands', '870', true),
    'PR': MSXXCardIsoRegionRecord(
        'PR', 'PRI', '波多黎各', '波多黎各', 'Puerto Rico', '1', true),
    'PS': MSXXCardIsoRegionRecord('PS', 'PSE', '巴勒斯坦领土', '巴勒斯坦自治區',
        'Palestinian Territories', '970', true),
    'PT': MSXXCardIsoRegionRecord(
        'PT', 'PRT', '葡萄牙', '葡萄牙', 'Portugal', '351', true),
    'PW':
        MSXXCardIsoRegionRecord('PW', 'PLW', '帕劳', '帛琉', 'Palau', '680', true),
    'PY': MSXXCardIsoRegionRecord(
        'PY', 'PRY', '巴拉圭', '巴拉圭', 'Paraguay', '595', true),
    'QA':
        MSXXCardIsoRegionRecord('QA', 'QAT', '卡塔尔', '卡達', 'Qatar', '974', true),
    'RE': MSXXCardIsoRegionRecord(
        'RE', 'REU', '留尼汪', '留尼旺', 'Réunion', '262', true),
    'RH': MSXXCardIsoRegionRecord(
        'RH', 'RH', '津巴布韦', '辛巴威', 'Zimbabwe', '', false),
    'RO': MSXXCardIsoRegionRecord(
        'RO', 'ROU', '罗马尼亚', '羅馬尼亞', 'Romania', '40', true),
    'RS': MSXXCardIsoRegionRecord(
        'RS', 'RS', '塞尔维亚', '塞爾維亞', 'Serbia', '381', false),
    'RU': MSXXCardIsoRegionRecord(
        'RU', 'RUS', '俄罗斯', '俄羅斯', 'Russia', '7', false),
    'RW': MSXXCardIsoRegionRecord(
        'RW', 'RWA', '卢旺达', '盧安達', 'Rwanda', '250', true),
    'SA': MSXXCardIsoRegionRecord(
        'SA', 'SAU', '沙特阿拉伯', '沙烏地阿拉伯', 'Saudi Arabia', '966', true),
    'SB': MSXXCardIsoRegionRecord(
        'SB', 'SLB', '所罗门群岛', '索羅門群島', 'Solomon Islands', '677', true),
    'SC': MSXXCardIsoRegionRecord(
        'SC', 'SYC', '塞舌尔', '塞席爾', 'Seychelles', '248', true),
    'SD':
        MSXXCardIsoRegionRecord('SD', 'SD', '苏丹', '蘇丹', 'Sudan', '249', false),
    'SE':
        MSXXCardIsoRegionRecord('SE', 'SWE', '瑞典', '瑞典', 'Sweden', '46', true),
    'SG': MSXXCardIsoRegionRecord(
        'SG', 'SGP', '新加坡', '新加坡', 'Singapore', '65', true),
    'SH': MSXXCardIsoRegionRecord(
        'SH', 'SH', '圣赫勒拿', '聖赫勒拿島', 'St. Helena', '290', false),
    'SI': MSXXCardIsoRegionRecord(
        'SI', 'SVN', '斯洛文尼亚', '斯洛維尼亞', 'Slovenia', '386', true),
    'SJ': MSXXCardIsoRegionRecord('SJ', 'SJM', '斯瓦尔巴和扬马延', '挪威屬斯瓦巴及尖棉',
        'Svalbard & Jan Mayen', '47', true),
    'SK': MSXXCardIsoRegionRecord(
        'SK', 'SVK', '斯洛伐克', '斯洛伐克', 'Slovakia', '421', true),
    'SL': MSXXCardIsoRegionRecord(
        'SL', 'SLE', '塞拉利昂', '獅子山', 'Sierra Leone', '232', true),
    'SM': MSXXCardIsoRegionRecord(
        'SM', 'SMR', '圣马力诺', '聖馬利諾', 'San Marino', '378', true),
    'SN': MSXXCardIsoRegionRecord(
        'SN', 'SEN', '塞内加尔', '塞內加爾', 'Senegal', '221', true),
    'SO': MSXXCardIsoRegionRecord(
        'SO', 'SO', '索马里', '索馬利亞', 'Somalia', '252', false),
    'SR': MSXXCardIsoRegionRecord(
        'SR', 'SUR', '苏里南', '蘇利南', 'Suriname', '597', true),
    'SS': MSXXCardIsoRegionRecord(
        'SS', 'SS', '南苏丹', '南蘇丹', 'South Sudan', '211', false),
    'ST': MSXXCardIsoRegionRecord(
        'ST', 'STP', '圣多美和普林西比', '聖多美普林西比', 'São Tomé & Príncipe', '239', true),
    'SU':
        MSXXCardIsoRegionRecord('SU', 'SU', '俄罗斯', '俄羅斯', 'Russia', '', false),
    'SV': MSXXCardIsoRegionRecord(
        'SV', 'SLV', '萨尔瓦多', '薩爾瓦多', 'El Salvador', '503', true),
    'SX': MSXXCardIsoRegionRecord(
        'SX', 'SX', '荷属圣马丁', '荷屬聖馬丁', 'Sint Maarten', '1721', false),
    'SY': MSXXCardIsoRegionRecord(
        'SY', 'SYR', '叙利亚', '敘利亞', 'Syria', '963', false),
    'SZ': MSXXCardIsoRegionRecord(
        'SZ', 'SWZ', '斯威士兰', '史瓦帝尼', 'Eswatini', '268', true),
    'TA': MSXXCardIsoRegionRecord('TA', 'TA', '特里斯坦-达库尼亚群岛', '特里斯坦達庫尼亞群島',
        'Tristan da Cunha', '290', false),
    'TC': MSXXCardIsoRegionRecord('TC', 'TC', '特克斯和凯科斯群岛', '土克斯及開科斯群島',
        'Turks & Caicos Islands', '1649', false),
    'TD': MSXXCardIsoRegionRecord('TD', 'TCD', '乍得', '查德', 'Chad', '235', true),
    'TF': MSXXCardIsoRegionRecord('TF', 'ATF', '法属南部领地', '法屬南部屬地',
        'French Southern Territories', '262', true),
    'TG': MSXXCardIsoRegionRecord('TG', 'TGO', '多哥', '多哥', 'Togo', '228', true),
    'TH': MSXXCardIsoRegionRecord(
        'TH', 'THA', '泰国', '泰國', 'Thailand', '66', true),
    'TJ': MSXXCardIsoRegionRecord(
        'TJ', 'TJK', '塔吉克斯坦', '塔吉克', 'Tajikistan', '992', true),
    'TK': MSXXCardIsoRegionRecord(
        'TK', 'TKL', '托克劳', '托克勞群島', 'Tokelau', '690', true),
    'TL': MSXXCardIsoRegionRecord(
        'TL', 'TLS', '东帝汶', '東帝汶', 'Timor-Leste', '670', true),
    'TM': MSXXCardIsoRegionRecord(
        'TM', 'TKM', '土库曼斯坦', '土庫曼', 'Turkmenistan', '993', true),
    'TN': MSXXCardIsoRegionRecord(
        'TN', 'TUN', '突尼斯', '突尼西亞', 'Tunisia', '216', true),
    'TO':
        MSXXCardIsoRegionRecord('TO', 'TON', '汤加', '東加', 'Tonga', '676', true),
    'TP': MSXXCardIsoRegionRecord(
        'TP', 'TP', '东帝汶', '東帝汶', 'Timor-Leste', '', false),
    'TR': MSXXCardIsoRegionRecord(
        'TR', 'TUR', '土耳其', '土耳其', 'Türkiye', '90', true),
    'TT': MSXXCardIsoRegionRecord(
        'TT', 'TT', '特立尼达和多巴哥', '千里達及托巴哥', 'Trinidad & Tobago', '1868', false),
    'TV': MSXXCardIsoRegionRecord(
        'TV', 'TUV', '图瓦卢', '吐瓦魯', 'Tuvalu', '688', true),
    'TW': MSXXCardIsoRegionRecord(
        'TW', 'TWN', '中国台湾', '中國台灣', 'Taiwan', '886', true),
    'TZ': MSXXCardIsoRegionRecord(
        'TZ', 'TZA', '坦桑尼亚', '坦尚尼亞', 'Tanzania', '255', true),
    'UA': MSXXCardIsoRegionRecord(
        'UA', 'UKR', '乌克兰', '烏克蘭', 'Ukraine', '380', false),
    'UG': MSXXCardIsoRegionRecord(
        'UG', 'UGA', '乌干达', '烏干達', 'Uganda', '256', true),
    'UK': MSXXCardIsoRegionRecord(
        'UK', 'UK', '英国', '英國', 'United Kingdom', '44', false),
    'UM': MSXXCardIsoRegionRecord(
        'UM', 'UM', '美国本土外小岛屿', '美國本土外小島嶼', 'U.S. Outlying Islands', '', false),
    'US': MSXXCardIsoRegionRecord(
        'US', 'USA', '美国', '美國', 'United States', '1', true),
    'UY': MSXXCardIsoRegionRecord(
        'UY', 'URY', '乌拉圭', '烏拉圭', 'Uruguay', '598', true),
    'UZ': MSXXCardIsoRegionRecord(
        'UZ', 'UZB', '乌兹别克斯坦', '烏茲別克', 'Uzbekistan', '998', true),
    'VA': MSXXCardIsoRegionRecord(
        'VA', 'VA', '梵蒂冈', '梵蒂岡', 'Vatican City', '379', false),
    'VC': MSXXCardIsoRegionRecord('VC', 'VC', '圣文森特和格林纳丁斯', '聖文森及格瑞那丁',
        'St. Vincent & Grenadines', '1784', false),
    'VD': MSXXCardIsoRegionRecord('VD', 'VD', '越南', '越南', 'Vietnam', '', false),
    'VE': MSXXCardIsoRegionRecord(
        'VE', 'VE', '委内瑞拉', '委內瑞拉', 'Venezuela', '58', false),
    'VG': MSXXCardIsoRegionRecord('VG', 'VG', '英属维尔京群岛', '英屬維京群島',
        'British Virgin Islands', '1284', false),
    'VI': MSXXCardIsoRegionRecord(
        'VI', 'VI', '美属维尔京群岛', '美屬維京群島', 'U.S. Virgin Islands', '1340', false),
    'VN':
        MSXXCardIsoRegionRecord('VN', 'VNM', '越南', '越南', 'Vietnam', '84', true),
    'VU': MSXXCardIsoRegionRecord(
        'VU', 'VUT', '瓦努阿图', '萬那杜', 'Vanuatu', '678', true),
    'WF': MSXXCardIsoRegionRecord(
        'WF', 'WLF', '瓦利斯和富图纳', '瓦利斯群島和富圖那群島', 'Wallis & Futuna', '681', true),
    'WS': MSXXCardIsoRegionRecord(
        'WS', 'WSM', '萨摩亚', '薩摩亞', 'Samoa', '685', true),
    'XK': MSXXCardIsoRegionRecord(
        'XK', 'XKX', '科索沃', '科索沃', 'Kosovo', '383', true),
    'YD': MSXXCardIsoRegionRecord('YD', 'YD', '也门', '葉門', 'Yemen', '', false),
    'YE':
        MSXXCardIsoRegionRecord('YE', 'YEM', '也门', '葉門', 'Yemen', '967', true),
    'YT': MSXXCardIsoRegionRecord(
        'YT', 'MYT', '马约特', '馬約特島', 'Mayotte', '262', true),
    'YU': MSXXCardIsoRegionRecord(
        'YU', 'YU', '塞尔维亚', '塞爾維亞', 'Serbia', '', false),
    'ZA': MSXXCardIsoRegionRecord(
        'ZA', 'ZAF', '南非', '南非', 'South Africa', '27', false),
    'ZM': MSXXCardIsoRegionRecord(
        'ZM', 'ZMB', '赞比亚', '尚比亞', 'Zambia', '260', true),
    'ZR': MSXXCardIsoRegionRecord(
        'ZR', 'ZR', '刚果（金）', '剛果（金夏沙）', 'Congo - Kinshasa', '', false),
    'ZW': MSXXCardIsoRegionRecord(
        'ZW', 'ZW', '津巴布韦', '辛巴威', 'Zimbabwe', '263', false),
  };
}
