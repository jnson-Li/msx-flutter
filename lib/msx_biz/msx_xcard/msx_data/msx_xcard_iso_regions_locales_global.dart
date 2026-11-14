/// XCard B2C 开卡全量 ISO 3166-1 国家/地区全球语种（西班牙语 es、泰语 th、土耳其语 tr、越南语 vi）名称映射表
///
/// 严格对齐 Web 端 `src/view/xcard/open-card/index.jsx` 的 `Intl.DisplayNames([locale], { type: 'region' })`。
class MSXXCardIsoRegionGlobalNames {
  final String es;
  final String th;
  final String tr;
  final String vi;

  const MSXXCardIsoRegionGlobalNames(this.es, this.th, this.tr, this.vi);

  /// 按归一化语言码返回对应国家/地区名称，未命中时返回 null
  String? byLanguage(String lang) {
    switch (lang) {
      case 'es':
        return es;
      case 'th':
        return th;
      case 'tr':
        return tr;
      case 'vi':
        return vi;
      default:
        return null;
    }
  }

  /// 判断当前分组任一语种名称是否匹配小写关键词
  bool matchesLowerKeyword(String lowerKeyword) {
    return es.toLowerCase().contains(lowerKeyword) ||
        th.toLowerCase().contains(lowerKeyword) ||
        tr.toLowerCase().replaceAll('\u0307', '').contains(lowerKeyword) ||
        vi.toLowerCase().contains(lowerKeyword);
  }
}

class MSXXCardIsoRegionsLocalesGlobal {
  MSXXCardIsoRegionsLocalesGlobal._();

  /// 274 个 ISO 3166-1 二字码到地区多语言名称的编译期常量映射表
  static const Map<String, MSXXCardIsoRegionGlobalNames> namesByIso2 =
      <String, MSXXCardIsoRegionGlobalNames>{
    'AC': MSXXCardIsoRegionGlobalNames('Isla de la Ascensión', 'เกาะแอสเซนชัน',
        'Ascension Adası', 'Đảo Ascension'),
    'AD': MSXXCardIsoRegionGlobalNames(
        'Andorra', 'อันดอร์รา', 'Andorra', 'Andorra'),
    'AE': MSXXCardIsoRegionGlobalNames(
        'Emiratos Árabes Unidos',
        'สหรัฐอาหรับเอมิเรตส์',
        'Birleşik Arap Emirlikleri',
        'Các Tiểu Vương quốc Ả Rập Thống nhất'),
    'AF': MSXXCardIsoRegionGlobalNames(
        'Afganistán', 'อัฟกานิสถาน', 'Afganistan', 'Afghanistan'),
    'AG': MSXXCardIsoRegionGlobalNames('Antigua y Barbuda',
        'แอนติกาและบาร์บูดา', 'Antigua ve Barbuda', 'Antigua và Barbuda'),
    'AI': MSXXCardIsoRegionGlobalNames(
        'Anguila', 'แองกวิลลา', 'Anguilla', 'Anguilla'),
    'AL': MSXXCardIsoRegionGlobalNames(
        'Albania', 'แอลเบเนีย', 'Arnavutluk', 'Albania'),
    'AM': MSXXCardIsoRegionGlobalNames(
        'Armenia', 'อาร์เมเนีย', 'Ermenistan', 'Armenia'),
    'AN': MSXXCardIsoRegionGlobalNames(
        'Curazao', 'คูราเซา', 'Curaçao', 'Curaçao'),
    'AO': MSXXCardIsoRegionGlobalNames('Angola', 'แองโกลา', 'Angola', 'Angola'),
    'AQ': MSXXCardIsoRegionGlobalNames(
        'Antártida', 'แอนตาร์กติกา', 'Antarktika', 'Nam Cực'),
    'AR': MSXXCardIsoRegionGlobalNames(
        'Argentina', 'อาร์เจนตินา', 'Arjantin', 'Argentina'),
    'AS': MSXXCardIsoRegionGlobalNames('Samoa Americana', 'อเมริกันซามัว',
        'Amerikan Samoası', 'Samoa thuộc Mỹ'),
    'AT':
        MSXXCardIsoRegionGlobalNames('Austria', 'ออสเตรีย', 'Avusturya', 'Áo'),
    'AU': MSXXCardIsoRegionGlobalNames(
        'Australia', 'ออสเตรเลีย', 'Avustralya', 'Úc'),
    'AW': MSXXCardIsoRegionGlobalNames('Aruba', 'อารูบา', 'Aruba', 'Aruba'),
    'AX': MSXXCardIsoRegionGlobalNames(
        'Islas Aland', 'หมู่เกาะโอลันด์', 'Åland Adaları', 'Quần đảo Åland'),
    'AZ': MSXXCardIsoRegionGlobalNames(
        'Azerbaiyán', 'อาเซอร์ไบจาน', 'Azerbaycan', 'Azerbaijan'),
    'BA': MSXXCardIsoRegionGlobalNames('Bosnia y Herzegovina',
        'บอสเนียและเฮอร์เซโกวีนา', 'Bosna-Hersek', 'Bosnia và Herzegovina'),
    'BB': MSXXCardIsoRegionGlobalNames(
        'Barbados', 'บาร์เบโดส', 'Barbados', 'Barbados'),
    'BD': MSXXCardIsoRegionGlobalNames(
        'Bangladés', 'บังกลาเทศ', 'Bangladeş', 'Bangladesh'),
    'BE': MSXXCardIsoRegionGlobalNames('Bélgica', 'เบลเยียม', 'Belçika', 'Bỉ'),
    'BF': MSXXCardIsoRegionGlobalNames(
        'Burkina Faso', 'บูร์กินาฟาโซ', 'Burkina Faso', 'Burkina Faso'),
    'BG': MSXXCardIsoRegionGlobalNames(
        'Bulgaria', 'บัลแกเรีย', 'Bulgaristan', 'Bulgaria'),
    'BH':
        MSXXCardIsoRegionGlobalNames('Baréin', 'บาห์เรน', 'Bahreyn', 'Bahrain'),
    'BI': MSXXCardIsoRegionGlobalNames(
        'Burundi', 'บุรุนดี', 'Burundi', 'Burundi'),
    'BJ': MSXXCardIsoRegionGlobalNames('Benín', 'เบนิน', 'Benin', 'Benin'),
    'BL': MSXXCardIsoRegionGlobalNames('San Bartolomé', 'เซนต์บาร์เธเลมี',
        'Saint Barthelemy', 'St. Barthélemy'),
    'BM': MSXXCardIsoRegionGlobalNames(
        'Bermudas', 'เบอร์มิวดา', 'Bermuda', 'Bermuda'),
    'BN': MSXXCardIsoRegionGlobalNames('Brunéi', 'บรูไน', 'Brunei', 'Brunei'),
    'BO': MSXXCardIsoRegionGlobalNames(
        'Bolivia', 'โบลิเวีย', 'Bolivya', 'Bolivia'),
    'BQ': MSXXCardIsoRegionGlobalNames('Caribe neerlandés',
        'เนเธอร์แลนด์แคริบเบียน', 'Karayip Hollandası', 'Ca-ri-bê Hà Lan'),
    'BR':
        MSXXCardIsoRegionGlobalNames('Brasil', 'บราซิล', 'Brezilya', 'Brazil'),
    'BS': MSXXCardIsoRegionGlobalNames(
        'Bahamas', 'บาฮามาส', 'Bahamalar', 'Bahamas'),
    'BT': MSXXCardIsoRegionGlobalNames('Bután', 'ภูฏาน', 'Butan', 'Bhutan'),
    'BU': MSXXCardIsoRegionGlobalNames('Myanmar (Birmania)', 'เมียนมา (พม่า)',
        'Myanmar (Burma)', 'Myanmar (Miến Điện)'),
    'BV': MSXXCardIsoRegionGlobalNames(
        'Isla Bouvet', 'เกาะบูเว', 'Bouvet Adası', 'Đảo Bouvet'),
    'BW': MSXXCardIsoRegionGlobalNames(
        'Botsuana', 'บอตสวานา', 'Botsvana', 'Botswana'),
    'BY': MSXXCardIsoRegionGlobalNames(
        'Bielorrusia', 'เบลารุส', 'Belarus', 'Belarus'),
    'BZ': MSXXCardIsoRegionGlobalNames('Belice', 'เบลีซ', 'Belize', 'Belize'),
    'CA': MSXXCardIsoRegionGlobalNames('Canadá', 'แคนาดา', 'Kanada', 'Canada'),
    'CC': MSXXCardIsoRegionGlobalNames('Islas Cocos', 'หมู่เกาะโคโคส (คีลิง)',
        'Cocos (Keeling) Adaları', 'Quần đảo Cocos (Keeling)'),
    'CD': MSXXCardIsoRegionGlobalNames('República Democrática del Congo',
        'คองโก - กินชาซา', 'Kongo - Kinşasa', 'Congo - Kinshasa'),
    'CF': MSXXCardIsoRegionGlobalNames(
        'República Centroafricana',
        'สาธารณรัฐแอฟริกากลาง',
        'Orta Afrika Cumhuriyeti',
        'Cộng hòa Trung Phi'),
    'CG': MSXXCardIsoRegionGlobalNames('Congo', 'คองโก - บราซซาวิล',
        'Kongo - Brazavil', 'Congo - Brazzaville'),
    'CH': MSXXCardIsoRegionGlobalNames(
        'Suiza', 'สวิตเซอร์แลนด์', 'İsviçre', 'Thụy Sĩ'),
    'CI': MSXXCardIsoRegionGlobalNames(
        'Côte d’Ivoire', 'โกตดิวัวร์', 'Côte d’Ivoire', 'Côte d’Ivoire'),
    'CK': MSXXCardIsoRegionGlobalNames(
        'Islas Cook', 'หมู่เกาะคุก', 'Cook Adaları', 'Quần đảo Cook'),
    'CL': MSXXCardIsoRegionGlobalNames('Chile', 'ชิลี', 'Şili', 'Chile'),
    'CM': MSXXCardIsoRegionGlobalNames(
        'Camerún', 'แคเมอรูน', 'Kamerun', 'Cameroon'),
    'CN': MSXXCardIsoRegionGlobalNames('China', 'จีน', 'Çin', 'Trung Quốc'),
    'CO': MSXXCardIsoRegionGlobalNames(
        'Colombia', 'โคลอมเบีย', 'Kolombiya', 'Colombia'),
    'CP': MSXXCardIsoRegionGlobalNames('Isla Clipperton', 'เกาะคลิปเปอร์ตัน',
        'Clipperton Adası', 'Đảo Clipperton'),
    'CQ': MSXXCardIsoRegionGlobalNames('Sark', 'ซาร์ก', 'Sark', 'Sark'),
    'CR': MSXXCardIsoRegionGlobalNames(
        'Costa Rica', 'คอสตาริกา', 'Kosta Rika', 'Costa Rica'),
    'CS': MSXXCardIsoRegionGlobalNames(
        'Serbia', 'เซอร์เบีย', 'Sırbistan', 'Serbia'),
    'CU': MSXXCardIsoRegionGlobalNames('Cuba', 'คิวบา', 'Küba', 'Cuba'),
    'CV': MSXXCardIsoRegionGlobalNames(
        'Cabo Verde', 'เคปเวิร์ด', 'Cabo Verde', 'Cape Verde'),
    'CW': MSXXCardIsoRegionGlobalNames(
        'Curazao', 'คูราเซา', 'Curaçao', 'Curaçao'),
    'CX': MSXXCardIsoRegionGlobalNames('Isla de Navidad', 'เกาะคริสต์มาส',
        'Christmas Adası', 'Đảo Giáng Sinh'),
    'CY': MSXXCardIsoRegionGlobalNames('Chipre', 'ไซปรัส', 'Kıbrıs', 'Síp'),
    'CZ': MSXXCardIsoRegionGlobalNames('Chequia', 'เช็ก', 'Çekya', 'Séc'),
    'DD': MSXXCardIsoRegionGlobalNames('Alemania', 'เยอรมนี', 'Almanya', 'Đức'),
    'DE': MSXXCardIsoRegionGlobalNames('Alemania', 'เยอรมนี', 'Almanya', 'Đức'),
    'DG': MSXXCardIsoRegionGlobalNames(
        'Diego García', 'ดิเอโกการ์เซีย', 'Diego Garcia', 'Diego Garcia'),
    'DJ':
        MSXXCardIsoRegionGlobalNames('Yibuti', 'จิบูตี', 'Cibuti', 'Djibouti'),
    'DK': MSXXCardIsoRegionGlobalNames(
        'Dinamarca', 'เดนมาร์ก', 'Danimarka', 'Đan Mạch'),
    'DM': MSXXCardIsoRegionGlobalNames(
        'Dominica', 'โดมินิกา', 'Dominika', 'Dominica'),
    'DO': MSXXCardIsoRegionGlobalNames('República Dominicana',
        'สาธารณรัฐโดมินิกัน', 'Dominik Cumhuriyeti', 'Cộng hòa Dominica'),
    'DY': MSXXCardIsoRegionGlobalNames('Benín', 'เบนิน', 'Benin', 'Benin'),
    'DZ': MSXXCardIsoRegionGlobalNames(
        'Argelia', 'แอลจีเรีย', 'Cezayir', 'Algeria'),
    'EA': MSXXCardIsoRegionGlobalNames('Ceuta y Melilla', 'เซวตาและเมลียา',
        'Ceuta ve Melilla', 'Ceuta và Melilla'),
    'EC': MSXXCardIsoRegionGlobalNames(
        'Ecuador', 'เอกวาดอร์', 'Ekvador', 'Ecuador'),
    'EE': MSXXCardIsoRegionGlobalNames(
        'Estonia', 'เอสโตเนีย', 'Estonya', 'Estonia'),
    'EG': MSXXCardIsoRegionGlobalNames('Egipto', 'อียิปต์', 'Mısır', 'Ai Cập'),
    'EH': MSXXCardIsoRegionGlobalNames(
        'Sáhara Occidental', 'ซาฮาราตะวันตก', 'Batı Sahra', 'Tây Sahara'),
    'ER': MSXXCardIsoRegionGlobalNames(
        'Eritrea', 'เอริเทรีย', 'Eritre', 'Eritrea'),
    'ES': MSXXCardIsoRegionGlobalNames(
        'España', 'สเปน', 'İspanya', 'Tây Ban Nha'),
    'ET': MSXXCardIsoRegionGlobalNames(
        'Etiopía', 'เอธิโอเปีย', 'Etiyopya', 'Ethiopia'),
    'EU': MSXXCardIsoRegionGlobalNames(
        'Unión Europea', 'สหภาพยุโรป', 'Avrupa Birliği', 'Liên Minh Châu Âu'),
    'FI': MSXXCardIsoRegionGlobalNames(
        'Finlandia', 'ฟินแลนด์', 'Finlandiya', 'Phần Lan'),
    'FJ': MSXXCardIsoRegionGlobalNames('Fiyi', 'ฟิจิ', 'Fiji', 'Fiji'),
    'FK': MSXXCardIsoRegionGlobalNames('Islas Malvinas', 'หมู่เกาะฟอล์กแลนด์',
        'Falkland Adaları', 'Quần đảo Falkland'),
    'FM': MSXXCardIsoRegionGlobalNames(
        'Micronesia', 'ไมโครนีเซีย', 'Mikronezya', 'Micronesia'),
    'FO': MSXXCardIsoRegionGlobalNames(
        'Islas Feroe', 'หมู่เกาะแฟโร', 'Faroe Adaları', 'Quần đảo Faroe'),
    'FR': MSXXCardIsoRegionGlobalNames('Francia', 'ฝรั่งเศส', 'Fransa', 'Pháp'),
    'FX': MSXXCardIsoRegionGlobalNames('Francia', 'ฝรั่งเศส', 'Fransa', 'Pháp'),
    'GA': MSXXCardIsoRegionGlobalNames('Gabón', 'กาบอง', 'Gabon', 'Gabon'),
    'GB': MSXXCardIsoRegionGlobalNames(
        'Reino Unido', 'สหราชอาณาจักร', 'Birleşik Krallık', 'Vương quốc Anh'),
    'GD': MSXXCardIsoRegionGlobalNames(
        'Granada', 'เกรเนดา', 'Grenada', 'Grenada'),
    'GE': MSXXCardIsoRegionGlobalNames(
        'Georgia', 'จอร์เจีย', 'Gürcistan', 'Georgia'),
    'GF': MSXXCardIsoRegionGlobalNames('Guayana Francesa', 'เฟรนช์เกียนา',
        'Fransız Guyanası', 'Guiana thuộc Pháp'),
    'GG': MSXXCardIsoRegionGlobalNames(
        'Guernesey', 'เกิร์นซีย์', 'Guernsey', 'Guernsey'),
    'GH': MSXXCardIsoRegionGlobalNames('Ghana', 'กานา', 'Gana', 'Ghana'),
    'GI': MSXXCardIsoRegionGlobalNames(
        'Gibraltar', 'ยิบรอลตาร์', 'Cebelitarık', 'Gibraltar'),
    'GL': MSXXCardIsoRegionGlobalNames(
        'Groenlandia', 'กรีนแลนด์', 'Grönland', 'Greenland'),
    'GM':
        MSXXCardIsoRegionGlobalNames('Gambia', 'แกมเบีย', 'Gambiya', 'Gambia'),
    'GN': MSXXCardIsoRegionGlobalNames('Guinea', 'กินี', 'Gine', 'Guinea'),
    'GP': MSXXCardIsoRegionGlobalNames(
        'Guadalupe', 'กวาเดอลูป', 'Guadeloupe', 'Guadeloupe'),
    'GQ': MSXXCardIsoRegionGlobalNames('Guinea Ecuatorial', 'อิเควทอเรียลกินี',
        'Ekvator Ginesi', 'Guinea Xích Đạo'),
    'GR':
        MSXXCardIsoRegionGlobalNames('Grecia', 'กรีซ', 'Yunanistan', 'Hy Lạp'),
    'GS': MSXXCardIsoRegionGlobalNames(
        'Islas Georgia del Sur y Sandwich del Sur',
        'เกาะเซาท์จอร์เจียและหมู่เกาะเซาท์แซนด์วิช',
        'Güney Georgia ve Güney Sandwich Adaları',
        'Nam Georgia & Quần đảo Nam Sandwich'),
    'GT': MSXXCardIsoRegionGlobalNames(
        'Guatemala', 'กัวเตมาลา', 'Guatemala', 'Guatemala'),
    'GU': MSXXCardIsoRegionGlobalNames('Guam', 'กวม', 'Guam', 'Guam'),
    'GW': MSXXCardIsoRegionGlobalNames(
        'Guinea-Bisáu', 'กินี-บิสเซา', 'Gine-Bissau', 'Guinea-Bissau'),
    'GY': MSXXCardIsoRegionGlobalNames('Guyana', 'กายอานา', 'Guyana', 'Guyana'),
    'HK': MSXXCardIsoRegionGlobalNames(
        'RAE de Hong Kong (China)',
        'เขตปกครองพิเศษฮ่องกงแห่งสาธารณรัฐประชาชนจีน',
        'Çin Hong Kong ÖİB',
        'Đặc khu Hành chính Hồng Kông, Trung Quốc'),
    'HM': MSXXCardIsoRegionGlobalNames(
        'Islas Heard y McDonald',
        'เกาะเฮิร์ดและหมู่เกาะแมกดอนัลด์',
        'Heard Adası ve McDonald Adaları',
        'Quần đảo Heard và McDonald'),
    'HN': MSXXCardIsoRegionGlobalNames(
        'Honduras', 'ฮอนดูรัส', 'Honduras', 'Honduras'),
    'HR': MSXXCardIsoRegionGlobalNames(
        'Croacia', 'โครเอเชีย', 'Hırvatistan', 'Croatia'),
    'HT': MSXXCardIsoRegionGlobalNames('Haití', 'เฮติ', 'Haiti', 'Haiti'),
    'HU': MSXXCardIsoRegionGlobalNames(
        'Hungría', 'ฮังการี', 'Macaristan', 'Hungary'),
    'HV': MSXXCardIsoRegionGlobalNames(
        'Burkina Faso', 'บูร์กินาฟาโซ', 'Burkina Faso', 'Burkina Faso'),
    'IC': MSXXCardIsoRegionGlobalNames(
        'Canarias', 'หมู่เกาะคานารี', 'Kanarya Adaları', 'Quần đảo Canary'),
    'ID': MSXXCardIsoRegionGlobalNames(
        'Indonesia', 'อินโดนีเซีย', 'Endonezya', 'Indonesia'),
    'IE': MSXXCardIsoRegionGlobalNames(
        'Irlanda', 'ไอร์แลนด์', 'İrlanda', 'Ireland'),
    'IL':
        MSXXCardIsoRegionGlobalNames('Israel', 'อิสราเอล', 'İsrail', 'Israel'),
    'IM': MSXXCardIsoRegionGlobalNames(
        'Isla de Man', 'เกาะแมน', 'Man Adası', 'Đảo Man'),
    'IN':
        MSXXCardIsoRegionGlobalNames('India', 'อินเดีย', 'Hindistan', 'Ấn Độ'),
    'IO': MSXXCardIsoRegionGlobalNames(
        'Territorio Británico del Océano Índico',
        'บริติชอินเดียนโอเชียนเทร์ริทอรี',
        'Britanya Hint Okyanusu Toprakları',
        'Lãnh thổ Ấn Độ Dương thuộc Anh'),
    'IQ': MSXXCardIsoRegionGlobalNames('Irak', 'อิรัก', 'Irak', 'Iraq'),
    'IR': MSXXCardIsoRegionGlobalNames('Irán', 'อิหร่าน', 'İran', 'Iran'),
    'IS': MSXXCardIsoRegionGlobalNames(
        'Islandia', 'ไอซ์แลนด์', 'İzlanda', 'Iceland'),
    'IT': MSXXCardIsoRegionGlobalNames('Italia', 'อิตาลี', 'İtalya', 'Italy'),
    'JE':
        MSXXCardIsoRegionGlobalNames('Jersey', 'เจอร์ซีย์', 'Jersey', 'Jersey'),
    'JM':
        MSXXCardIsoRegionGlobalNames('Jamaica', 'จาเมกา', 'Jamaika', 'Jamaica'),
    'JO':
        MSXXCardIsoRegionGlobalNames('Jordania', 'จอร์แดน', 'Ürdün', 'Jordan'),
    'JP':
        MSXXCardIsoRegionGlobalNames('Japón', 'ญี่ปุ่น', 'Japonya', 'Nhật Bản'),
    'KE': MSXXCardIsoRegionGlobalNames('Kenia', 'เคนยา', 'Kenya', 'Kenya'),
    'KG': MSXXCardIsoRegionGlobalNames(
        'Kirguistán', 'คีร์กีซสถาน', 'Kırgızistan', 'Kyrgyzstan'),
    'KH': MSXXCardIsoRegionGlobalNames(
        'Camboya', 'กัมพูชา', 'Kamboçya', 'Campuchia'),
    'KI': MSXXCardIsoRegionGlobalNames(
        'Kiribati', 'คิริบาส', 'Kiribati', 'Kiribati'),
    'KM': MSXXCardIsoRegionGlobalNames(
        'Comoras', 'คอโมโรส', 'Komorlar', 'Comoros'),
    'KN': MSXXCardIsoRegionGlobalNames('San Cristóbal y Nieves',
        'เซนต์คิตส์และเนวิส', 'Saint Kitts ve Nevis', 'St. Kitts và Nevis'),
    'KP': MSXXCardIsoRegionGlobalNames(
        'Corea del Norte', 'เกาหลีเหนือ', 'Kuzey Kore', 'Triều Tiên'),
    'KR': MSXXCardIsoRegionGlobalNames(
        'Corea del Sur', 'เกาหลีใต้', 'Güney Kore', 'Hàn Quốc'),
    'KW': MSXXCardIsoRegionGlobalNames('Kuwait', 'คูเวต', 'Kuveyt', 'Kuwait'),
    'KY': MSXXCardIsoRegionGlobalNames(
        'Islas Caimán', 'หมู่เกาะเคย์แมน', 'Cayman Adaları', 'Quần đảo Cayman'),
    'KZ': MSXXCardIsoRegionGlobalNames(
        'Kazajistán', 'คาซัคสถาน', 'Kazakistan', 'Kazakhstan'),
    'LA': MSXXCardIsoRegionGlobalNames('Laos', 'ลาว', 'Laos', 'Lào'),
    'LB':
        MSXXCardIsoRegionGlobalNames('Líbano', 'เลบานอน', 'Lübnan', 'Li-băng'),
    'LC': MSXXCardIsoRegionGlobalNames(
        'Santa Lucía', 'เซนต์ลูเซีย', 'Saint Lucia', 'St. Lucia'),
    'LI': MSXXCardIsoRegionGlobalNames(
        'Liechtenstein', 'ลิกเตนสไตน์', 'Liechtenstein', 'Liechtenstein'),
    'LK': MSXXCardIsoRegionGlobalNames(
        'Sri Lanka', 'ศรีลังกา', 'Sri Lanka', 'Sri Lanka'),
    'LR': MSXXCardIsoRegionGlobalNames(
        'Liberia', 'ไลบีเรีย', 'Liberya', 'Liberia'),
    'LS':
        MSXXCardIsoRegionGlobalNames('Lesoto', 'เลโซโท', 'Lesotho', 'Lesotho'),
    'LT': MSXXCardIsoRegionGlobalNames(
        'Lituania', 'ลิทัวเนีย', 'Litvanya', 'Litva'),
    'LU': MSXXCardIsoRegionGlobalNames(
        'Luxemburgo', 'ลักเซมเบิร์ก', 'Lüksemburg', 'Luxembourg'),
    'LV':
        MSXXCardIsoRegionGlobalNames('Letonia', 'ลัตเวีย', 'Letonya', 'Latvia'),
    'LY': MSXXCardIsoRegionGlobalNames('Libia', 'ลิเบีย', 'Libya', 'Libya'),
    'MA':
        MSXXCardIsoRegionGlobalNames('Marruecos', 'โมร็อกโก', 'Fas', 'Ma-rốc'),
    'MC': MSXXCardIsoRegionGlobalNames('Mónaco', 'โมนาโก', 'Monako', 'Monaco'),
    'MD': MSXXCardIsoRegionGlobalNames(
        'Moldavia', 'มอลโดวา', 'Moldova', 'Moldova'),
    'ME': MSXXCardIsoRegionGlobalNames(
        'Montenegro', 'มอนเตเนโกร', 'Karadağ', 'Montenegro'),
    'MF': MSXXCardIsoRegionGlobalNames(
        'San Martín', 'เซนต์มาร์ติน', 'Saint Martin', 'St. Martin'),
    'MG': MSXXCardIsoRegionGlobalNames(
        'Madagascar', 'มาดากัสการ์', 'Madagaskar', 'Madagascar'),
    'MH': MSXXCardIsoRegionGlobalNames('Islas Marshall', 'หมู่เกาะมาร์แชลล์',
        'Marshall Adaları', 'Quần đảo Marshall'),
    'MK': MSXXCardIsoRegionGlobalNames('Macedonia del Norte', 'มาซิโดเนียเหนือ',
        'Kuzey Makedonya', 'Bắc Macedonia'),
    'ML': MSXXCardIsoRegionGlobalNames('Mali', 'มาลี', 'Mali', 'Mali'),
    'MM': MSXXCardIsoRegionGlobalNames('Myanmar (Birmania)', 'เมียนมา (พม่า)',
        'Myanmar (Burma)', 'Myanmar (Miến Điện)'),
    'MN': MSXXCardIsoRegionGlobalNames(
        'Mongolia', 'มองโกเลีย', 'Moğolistan', 'Mông Cổ'),
    'MO': MSXXCardIsoRegionGlobalNames(
        'RAE de Macao (China)',
        'เขตปกครองพิเศษมาเก๊าแห่งสาธารณรัฐประชาชนจีน',
        'Çin Makao ÖİB',
        'Đặc khu Hành chính Macao, Trung Quốc'),
    'MP': MSXXCardIsoRegionGlobalNames(
        'Islas Marianas del Norte',
        'หมู่เกาะนอร์เทิร์นมาเรียนา',
        'Kuzey Mariana Adaları',
        'Quần đảo Bắc Mariana'),
    'MQ': MSXXCardIsoRegionGlobalNames(
        'Martinica', 'มาร์ตินีก', 'Martinik', 'Martinique'),
    'MR': MSXXCardIsoRegionGlobalNames(
        'Mauritania', 'มอริเตเนีย', 'Moritanya', 'Mauritania'),
    'MS': MSXXCardIsoRegionGlobalNames(
        'Montserrat', 'มอนต์เซอร์รัต', 'Montserrat', 'Montserrat'),
    'MT': MSXXCardIsoRegionGlobalNames('Malta', 'มอลตา', 'Malta', 'Malta'),
    'MU': MSXXCardIsoRegionGlobalNames(
        'Mauricio', 'มอริเชียส', 'Mauritius', 'Mauritius'),
    'MV': MSXXCardIsoRegionGlobalNames(
        'Maldivas', 'มัลดีฟส์', 'Maldivler', 'Maldives'),
    'MW': MSXXCardIsoRegionGlobalNames('Malaui', 'มาลาวี', 'Malavi', 'Malawi'),
    'MX':
        MSXXCardIsoRegionGlobalNames('México', 'เม็กซิโก', 'Meksika', 'Mexico'),
    'MY': MSXXCardIsoRegionGlobalNames(
        'Malasia', 'มาเลเซีย', 'Malezya', 'Malaysia'),
    'MZ': MSXXCardIsoRegionGlobalNames(
        'Mozambique', 'โมซัมบิก', 'Mozambik', 'Mozambique'),
    'NA': MSXXCardIsoRegionGlobalNames(
        'Namibia', 'นามิเบีย', 'Namibya', 'Namibia'),
    'NC': MSXXCardIsoRegionGlobalNames(
        'Nueva Caledonia', 'นิวแคลิโดเนีย', 'Yeni Kaledonya', 'New Caledonia'),
    'NE': MSXXCardIsoRegionGlobalNames('Níger', 'ไนเจอร์', 'Nijer', 'Niger'),
    'NF': MSXXCardIsoRegionGlobalNames(
        'Isla Norfolk', 'เกาะนอร์ฟอล์ก', 'Norfolk Adası', 'Đảo Norfolk'),
    'NG': MSXXCardIsoRegionGlobalNames(
        'Nigeria', 'ไนจีเรีย', 'Nijerya', 'Nigeria'),
    'NH': MSXXCardIsoRegionGlobalNames(
        'Vanuatu', 'วานูอาตู', 'Vanuatu', 'Vanuatu'),
    'NI': MSXXCardIsoRegionGlobalNames(
        'Nicaragua', 'นิการากัว', 'Nikaragua', 'Nicaragua'),
    'NL': MSXXCardIsoRegionGlobalNames(
        'Países Bajos', 'เนเธอร์แลนด์', 'Hollanda', 'Hà Lan'),
    'NO':
        MSXXCardIsoRegionGlobalNames('Noruega', 'นอร์เวย์', 'Norveç', 'Na Uy'),
    'NP': MSXXCardIsoRegionGlobalNames('Nepal', 'เนปาล', 'Nepal', 'Nepal'),
    'NR': MSXXCardIsoRegionGlobalNames('Nauru', 'นาอูรู', 'Nauru', 'Nauru'),
    'NU': MSXXCardIsoRegionGlobalNames('Niue', 'นีอูเอ', 'Niue', 'Niue'),
    'NZ': MSXXCardIsoRegionGlobalNames(
        'Nueva Zelanda', 'นิวซีแลนด์', 'Yeni Zelanda', 'New Zealand'),
    'OM': MSXXCardIsoRegionGlobalNames('Omán', 'โอมาน', 'Umman', 'Oman'),
    'PA': MSXXCardIsoRegionGlobalNames('Panamá', 'ปานามา', 'Panama', 'Panama'),
    'PE': MSXXCardIsoRegionGlobalNames('Perú', 'เปรู', 'Peru', 'Peru'),
    'PF': MSXXCardIsoRegionGlobalNames('Polinesia Francesa', 'เฟรนช์โปลินีเซีย',
        'Fransız Polinezyası', 'Polynesia thuộc Pháp'),
    'PG': MSXXCardIsoRegionGlobalNames('Papúa Nueva Guinea', 'ปาปัวนิวกินี',
        'Papua Yeni Gine', 'Papua New Guinea'),
    'PH': MSXXCardIsoRegionGlobalNames(
        'Filipinas', 'ฟิลิปปินส์', 'Filipinler', 'Philippines'),
    'PK': MSXXCardIsoRegionGlobalNames(
        'Pakistán', 'ปากีสถาน', 'Pakistan', 'Pakistan'),
    'PL':
        MSXXCardIsoRegionGlobalNames('Polonia', 'โปแลนด์', 'Polonya', 'Ba Lan'),
    'PM': MSXXCardIsoRegionGlobalNames(
        'San Pedro y Miquelón',
        'แซงปีแยร์และมีเกอลง',
        'Saint Pierre ve Miquelon',
        'Saint Pierre và Miquelon'),
    'PN': MSXXCardIsoRegionGlobalNames('Islas Pitcairn', 'หมู่เกาะพิตแคร์น',
        'Pitcairn Adaları', 'Quần đảo Pitcairn'),
    'PR': MSXXCardIsoRegionGlobalNames(
        'Puerto Rico', 'เปอร์โตริโก', 'Porto Riko', 'Puerto Rico'),
    'PS': MSXXCardIsoRegionGlobalNames('Territorios Palestinos',
        'ดินแดนปาเลสไตน์', 'Filistin Bölgeleri', 'Lãnh thổ Palestine'),
    'PT': MSXXCardIsoRegionGlobalNames(
        'Portugal', 'โปรตุเกส', 'Portekiz', 'Bồ Đào Nha'),
    'PW': MSXXCardIsoRegionGlobalNames('Palaos', 'ปาเลา', 'Palau', 'Palau'),
    'PY': MSXXCardIsoRegionGlobalNames(
        'Paraguay', 'ปารากวัย', 'Paraguay', 'Paraguay'),
    'QA': MSXXCardIsoRegionGlobalNames('Catar', 'กาตาร์', 'Katar', 'Qatar'),
    'RE': MSXXCardIsoRegionGlobalNames(
        'Reunión', 'เรอูนียง', 'Reunion', 'Réunion'),
    'RH': MSXXCardIsoRegionGlobalNames(
        'Zimbabue', 'ซิมบับเว', 'Zimbabve', 'Zimbabwe'),
    'RO': MSXXCardIsoRegionGlobalNames(
        'Rumanía', 'โรมาเนีย', 'Romanya', 'Romania'),
    'RS': MSXXCardIsoRegionGlobalNames(
        'Serbia', 'เซอร์เบีย', 'Sırbistan', 'Serbia'),
    'RU': MSXXCardIsoRegionGlobalNames('Rusia', 'รัสเซีย', 'Rusya', 'Nga'),
    'RW': MSXXCardIsoRegionGlobalNames('Ruanda', 'รวันดา', 'Ruanda', 'Rwanda'),
    'SA': MSXXCardIsoRegionGlobalNames(
        'Arabia Saudí', 'ซาอุดีอาระเบีย', 'Suudi Arabistan', 'Ả Rập Xê-út'),
    'SB': MSXXCardIsoRegionGlobalNames('Islas Salomón', 'หมู่เกาะโซโลมอน',
        'Solomon Adaları', 'Quần đảo Solomon'),
    'SC': MSXXCardIsoRegionGlobalNames(
        'Seychelles', 'เซเชลส์', 'Seyşeller', 'Seychelles'),
    'SD': MSXXCardIsoRegionGlobalNames('Sudán', 'ซูดาน', 'Sudan', 'Sudan'),
    'SE':
        MSXXCardIsoRegionGlobalNames('Suecia', 'สวีเดน', 'İsveç', 'Thụy Điển'),
    'SG': MSXXCardIsoRegionGlobalNames(
        'Singapur', 'สิงคโปร์', 'Singapur', 'Singapore'),
    'SH': MSXXCardIsoRegionGlobalNames(
        'Santa Elena', 'เซนต์เฮเลนา', 'Saint Helena', 'St. Helena'),
    'SI': MSXXCardIsoRegionGlobalNames(
        'Eslovenia', 'สโลวีเนีย', 'Slovenya', 'Slovenia'),
    'SJ': MSXXCardIsoRegionGlobalNames(
        'Svalbard y Jan Mayen',
        'สฟาลบาร์และยานไมเอน',
        'Svalbard ve Jan Mayen',
        'Svalbard và Jan Mayen'),
    'SK': MSXXCardIsoRegionGlobalNames(
        'Eslovaquia', 'สโลวะเกีย', 'Slovakya', 'Slovakia'),
    'SL': MSXXCardIsoRegionGlobalNames(
        'Sierra Leona', 'เซียร์ราลีโอน', 'Sierra Leone', 'Sierra Leone'),
    'SM': MSXXCardIsoRegionGlobalNames(
        'San Marino', 'ซานมาริโน', 'San Marino', 'San Marino'),
    'SN': MSXXCardIsoRegionGlobalNames(
        'Senegal', 'เซเนกัล', 'Senegal', 'Senegal'),
    'SO': MSXXCardIsoRegionGlobalNames(
        'Somalia', 'โซมาเลีย', 'Somali', 'Somalia'),
    'SR': MSXXCardIsoRegionGlobalNames(
        'Surinam', 'ซูรินาเม', 'Surinam', 'Suriname'),
    'SS': MSXXCardIsoRegionGlobalNames(
        'Sudán del Sur', 'ซูดานใต้', 'Güney Sudan', 'Nam Sudan'),
    'ST': MSXXCardIsoRegionGlobalNames('Santo Tomé y Príncipe',
        'เซาตูเมและปรินซิปี', 'Sao Tome ve Principe', 'São Tomé và Príncipe'),
    'SU': MSXXCardIsoRegionGlobalNames('Rusia', 'รัสเซีย', 'Rusya', 'Nga'),
    'SV': MSXXCardIsoRegionGlobalNames(
        'El Salvador', 'เอลซัลวาดอร์', 'El Salvador', 'El Salvador'),
    'SX': MSXXCardIsoRegionGlobalNames(
        'Sint Maarten', 'ซินต์มาร์เทน', 'Sint Maarten', 'Sint Maarten'),
    'SY': MSXXCardIsoRegionGlobalNames('Siria', 'ซีเรีย', 'Suriye', 'Syria'),
    'SZ': MSXXCardIsoRegionGlobalNames(
        'Esuatini', 'เอสวาตีนี', 'Esvatini', 'Eswatini'),
    'TA': MSXXCardIsoRegionGlobalNames('Tristán de Acuña', 'ทริสตันดาคูนา',
        'Tristan da Cunha', 'Tristan da Cunha'),
    'TC': MSXXCardIsoRegionGlobalNames(
        'Islas Turcas y Caicos',
        'หมู่เกาะเติกส์และหมู่เกาะเคคอส',
        'Turks ve Caicos Adaları',
        'Quần đảo Turks và Caicos'),
    'TD': MSXXCardIsoRegionGlobalNames('Chad', 'ชาด', 'Çad', 'Chad'),
    'TF': MSXXCardIsoRegionGlobalNames(
        'Territorios Australes Franceses',
        'เฟรนช์เซาเทิร์นเทร์ริทอรีส์',
        'Fransız Güney Toprakları',
        'Lãnh thổ phía Nam Thuộc Pháp'),
    'TG': MSXXCardIsoRegionGlobalNames('Togo', 'โตโก', 'Togo', 'Togo'),
    'TH':
        MSXXCardIsoRegionGlobalNames('Tailandia', 'ไทย', 'Tayland', 'Thái Lan'),
    'TJ': MSXXCardIsoRegionGlobalNames(
        'Tayikistán', 'ทาจิกิสถาน', 'Tacikistan', 'Tajikistan'),
    'TK': MSXXCardIsoRegionGlobalNames(
        'Tokelau', 'โตเกเลา', 'Tokelau', 'Tokelau'),
    'TL': MSXXCardIsoRegionGlobalNames(
        'Timor-Leste', 'ติมอร์-เลสเต', 'Timor-Leste', 'Timor-Leste'),
    'TM': MSXXCardIsoRegionGlobalNames(
        'Turkmenistán', 'เติร์กเมนิสถาน', 'Türkmenistan', 'Turkmenistan'),
    'TN': MSXXCardIsoRegionGlobalNames('Túnez', 'ตูนิเซีย', 'Tunus', 'Tunisia'),
    'TO': MSXXCardIsoRegionGlobalNames('Tonga', 'ตองกา', 'Tonga', 'Tonga'),
    'TP': MSXXCardIsoRegionGlobalNames(
        'Timor-Leste', 'ติมอร์-เลสเต', 'Timor-Leste', 'Timor-Leste'),
    'TR': MSXXCardIsoRegionGlobalNames(
        'Turquía', 'ตุรกี', 'Türkiye', 'Thổ Nhĩ Kỳ'),
    'TT': MSXXCardIsoRegionGlobalNames('Trinidad y Tobago', 'ตรินิแดดและโตเบโก',
        'Trinidad ve Tobago', 'Trinidad và Tobago'),
    'TV': MSXXCardIsoRegionGlobalNames('Tuvalu', 'ตูวาลู', 'Tuvalu', 'Tuvalu'),
    'TW':
        MSXXCardIsoRegionGlobalNames('Taiwán', 'ไต้หวัน', 'Tayvan', 'Đài Loan'),
    'TZ': MSXXCardIsoRegionGlobalNames(
        'Tanzania', 'แทนซาเนีย', 'Tanzanya', 'Tanzania'),
    'UA':
        MSXXCardIsoRegionGlobalNames('Ucrania', 'ยูเครน', 'Ukrayna', 'Ukraina'),
    'UG': MSXXCardIsoRegionGlobalNames('Uganda', 'ยูกันดา', 'Uganda', 'Uganda'),
    'UK': MSXXCardIsoRegionGlobalNames(
        'Reino Unido', 'สหราชอาณาจักร', 'Birleşik Krallık', 'Vương quốc Anh'),
    'UM': MSXXCardIsoRegionGlobalNames(
        'Islas menores alejadas de EE. UU.',
        'หมู่เกาะรอบนอกของสหรัฐอเมริกา',
        'ABD Küçük Harici Adaları',
        'Các tiểu đảo xa của Hoa Kỳ'),
    'US': MSXXCardIsoRegionGlobalNames('Estados Unidos', 'สหรัฐอเมริกา',
        'Amerika Birleşik Devletleri', 'Hoa Kỳ'),
    'UY': MSXXCardIsoRegionGlobalNames(
        'Uruguay', 'อุรุกวัย', 'Uruguay', 'Uruguay'),
    'UZ': MSXXCardIsoRegionGlobalNames(
        'Uzbekistán', 'อุซเบกิสถาน', 'Özbekistan', 'Uzbekistan'),
    'VA': MSXXCardIsoRegionGlobalNames(
        'Ciudad del Vaticano', 'นครวาติกัน', 'Vatikan', 'Thành Vatican'),
    'VC': MSXXCardIsoRegionGlobalNames(
        'San Vicente y las Granadinas',
        'เซนต์วินเซนต์และเกรนาดีนส์',
        'Saint Vincent ve Grenadinler',
        'St. Vincent và Grenadines'),
    'VD': MSXXCardIsoRegionGlobalNames(
        'Vietnam', 'เวียดนาม', 'Vietnam', 'Việt Nam'),
    'VE': MSXXCardIsoRegionGlobalNames(
        'Venezuela', 'เวเนซุเอลา', 'Venezuela', 'Venezuela'),
    'VG': MSXXCardIsoRegionGlobalNames(
        'Islas Vírgenes Británicas',
        'หมู่เกาะบริติชเวอร์จิน',
        'Britanya Virjin Adaları',
        'Quần đảo Virgin thuộc Anh'),
    'VI': MSXXCardIsoRegionGlobalNames(
        'Islas Vírgenes de EE. UU.',
        'หมู่เกาะเวอร์จินของสหรัฐอเมริกา',
        'ABD Virjin Adaları',
        'Quần đảo Virgin thuộc Hoa Kỳ'),
    'VN': MSXXCardIsoRegionGlobalNames(
        'Vietnam', 'เวียดนาม', 'Vietnam', 'Việt Nam'),
    'VU': MSXXCardIsoRegionGlobalNames(
        'Vanuatu', 'วานูอาตู', 'Vanuatu', 'Vanuatu'),
    'WF': MSXXCardIsoRegionGlobalNames('Wallis y Futuna', 'วาลลิสและฟุตูนา',
        'Wallis ve Futuna', 'Wallis và Futuna'),
    'WS': MSXXCardIsoRegionGlobalNames('Samoa', 'ซามัว', 'Samoa', 'Samoa'),
    'XK': MSXXCardIsoRegionGlobalNames('Kosovo', 'โคโซโว', 'Kosova', 'Kosovo'),
    'YD': MSXXCardIsoRegionGlobalNames('Yemen', 'เยเมน', 'Yemen', 'Yemen'),
    'YE': MSXXCardIsoRegionGlobalNames('Yemen', 'เยเมน', 'Yemen', 'Yemen'),
    'YT':
        MSXXCardIsoRegionGlobalNames('Mayotte', 'มายอต', 'Mayotte', 'Mayotte'),
    'YU': MSXXCardIsoRegionGlobalNames(
        'Serbia', 'เซอร์เบีย', 'Sırbistan', 'Serbia'),
    'ZA': MSXXCardIsoRegionGlobalNames(
        'Sudáfrica', 'แอฟริกาใต้', 'Güney Afrika', 'Nam Phi'),
    'ZM':
        MSXXCardIsoRegionGlobalNames('Zambia', 'แซมเบีย', 'Zambiya', 'Zambia'),
    'ZR': MSXXCardIsoRegionGlobalNames('República Democrática del Congo',
        'คองโก - กินชาซา', 'Kongo - Kinşasa', 'Congo - Kinshasa'),
    'ZW': MSXXCardIsoRegionGlobalNames(
        'Zimbabue', 'ซิมบับเว', 'Zimbabve', 'Zimbabwe'),
  };
}
