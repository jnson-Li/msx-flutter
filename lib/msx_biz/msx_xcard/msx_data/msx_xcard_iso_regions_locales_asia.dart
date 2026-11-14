/// XCard B2C 开卡全量 ISO 3166-1 国家/地区亚太语种（日语 ja、韩语 ko、印尼语 id、马来语 ms）名称映射表
///
/// 严格对齐 Web 端 `src/view/xcard/open-card/index.jsx` 的 `Intl.DisplayNames([locale], { type: 'region' })`。
class MSXXCardIsoRegionAsiaNames {
  final String ja;
  final String ko;
  final String id;
  final String ms;

  const MSXXCardIsoRegionAsiaNames(this.ja, this.ko, this.id, this.ms);

  /// 按归一化语言码返回对应国家/地区名称，未命中时返回 null
  String? byLanguage(String lang) {
    switch (lang) {
      case 'ja':
        return ja;
      case 'ko':
        return ko;
      case 'id':
        return id;
      case 'ms':
        return ms;
      default:
        return null;
    }
  }

  /// 判断当前分组任一语种名称是否匹配小写关键词
  bool matchesLowerKeyword(String lowerKeyword) {
    return ja.toLowerCase().contains(lowerKeyword) ||
        ko.toLowerCase().contains(lowerKeyword) ||
        id.toLowerCase().contains(lowerKeyword) ||
        ms.toLowerCase().contains(lowerKeyword);
  }
}

class MSXXCardIsoRegionsLocalesAsia {
  MSXXCardIsoRegionsLocalesAsia._();

  /// 274 个 ISO 3166-1 二字码到地区多语言名称的编译期常量映射表
  static const Map<String, MSXXCardIsoRegionAsiaNames> namesByIso2 =
      <String, MSXXCardIsoRegionAsiaNames>{
    'AC': MSXXCardIsoRegionAsiaNames(
        'アセンション島', '어센션섬', 'Pulau Ascension', 'Pulau Ascension'),
    'AD': MSXXCardIsoRegionAsiaNames('アンドラ', '안도라', 'Andorra', 'Andorra'),
    'AE': MSXXCardIsoRegionAsiaNames(
        'アラブ首長国連邦', '아랍에미리트', 'Uni Emirat Arab', 'Emiriah Arab Bersatu'),
    'AF': MSXXCardIsoRegionAsiaNames(
        'アフガニスタン', '아프가니스탄', 'Afganistan', 'Afghanistan'),
    'AG': MSXXCardIsoRegionAsiaNames('アンティグア・バーブーダ', '앤티가 바부다',
        'Antigua dan Barbuda', 'Antigua dan Barbuda'),
    'AI': MSXXCardIsoRegionAsiaNames('アンギラ', '앵귈라', 'Anguilla', 'Anguilla'),
    'AL': MSXXCardIsoRegionAsiaNames('アルバニア', '알바니아', 'Albania', 'Albania'),
    'AM': MSXXCardIsoRegionAsiaNames('アルメニア', '아르메니아', 'Armenia', 'Armenia'),
    'AN': MSXXCardIsoRegionAsiaNames('キュラソー', '퀴라소', 'Curaçao', 'Curacao'),
    'AO': MSXXCardIsoRegionAsiaNames('アンゴラ', '앙골라', 'Angola', 'Angola'),
    'AQ': MSXXCardIsoRegionAsiaNames('南極', '남극 대륙', 'Antarktika', 'Antartika'),
    'AR':
        MSXXCardIsoRegionAsiaNames('アルゼンチン', '아르헨티나', 'Argentina', 'Argentina'),
    'AS': MSXXCardIsoRegionAsiaNames(
        '米領サモア', '아메리칸 사모아', 'Samoa Amerika', 'Samoa Amerika'),
    'AT': MSXXCardIsoRegionAsiaNames('オーストリア', '오스트리아', 'Austria', 'Austria'),
    'AU': MSXXCardIsoRegionAsiaNames(
        'オーストラリア', '오스트레일리아', 'Australia', 'Australia'),
    'AW': MSXXCardIsoRegionAsiaNames('アルバ', '아루바', 'Aruba', 'Aruba'),
    'AX': MSXXCardIsoRegionAsiaNames(
        'オーランド諸島', '올란드 제도', 'Kepulauan Aland', 'Kepulauan Aland'),
    'AZ': MSXXCardIsoRegionAsiaNames(
        'アゼルバイジャン', '아제르바이잔', 'Azerbaijan', 'Azerbaijan'),
    'BA': MSXXCardIsoRegionAsiaNames('ボスニア・ヘルツェゴビナ', '보스니아 헤르체고비나',
        'Bosnia dan Herzegovina', 'Bosnia dan Herzegovina'),
    'BB': MSXXCardIsoRegionAsiaNames('バルバドス', '바베이도스', 'Barbados', 'Barbados'),
    'BD': MSXXCardIsoRegionAsiaNames(
        'バングラデシュ', '방글라데시', 'Bangladesh', 'Bangladesh'),
    'BE': MSXXCardIsoRegionAsiaNames('ベルギー', '벨기에', 'Belgia', 'Belgium'),
    'BF': MSXXCardIsoRegionAsiaNames(
        'ブルキナファソ', '부르키나파소', 'Burkina Faso', 'Burkina Faso'),
    'BG': MSXXCardIsoRegionAsiaNames('ブルガリア', '불가리아', 'Bulgaria', 'Bulgaria'),
    'BH': MSXXCardIsoRegionAsiaNames('バーレーン', '바레인', 'Bahrain', 'Bahrain'),
    'BI': MSXXCardIsoRegionAsiaNames('ブルンジ', '부룬디', 'Burundi', 'Burundi'),
    'BJ': MSXXCardIsoRegionAsiaNames('ベナン', '베냉', 'Benin', 'Benin'),
    'BL': MSXXCardIsoRegionAsiaNames(
        'サン・バルテルミー', '생바르텔레미', 'Saint Barthélemy', 'St. Barthelemy'),
    'BM': MSXXCardIsoRegionAsiaNames('バミューダ', '버뮤다', 'Bermuda', 'Bermuda'),
    'BN': MSXXCardIsoRegionAsiaNames('ブルネイ', '브루나이', 'Brunei', 'Brunei'),
    'BO': MSXXCardIsoRegionAsiaNames('ボリビア', '볼리비아', 'Bolivia', 'Bolivia'),
    'BQ': MSXXCardIsoRegionAsiaNames(
        'オランダ領カリブ', '네덜란드령 카리브', 'Belanda Karibia', 'Belanda Caribbean'),
    'BR': MSXXCardIsoRegionAsiaNames('ブラジル', '브라질', 'Brasil', 'Brazil'),
    'BS': MSXXCardIsoRegionAsiaNames('バハマ', '바하마', 'Bahama', 'Bahamas'),
    'BT': MSXXCardIsoRegionAsiaNames('ブータン', '부탄', 'Bhutan', 'Bhutan'),
    'BU': MSXXCardIsoRegionAsiaNames(
        'ミャンマー (ビルマ)', '미얀마', 'Myanmar (Burma)', 'Myanmar (Burma)'),
    'BV': MSXXCardIsoRegionAsiaNames(
        'ブーベ島', '부베섬', 'Pulau Bouvet', 'Pulau Bouvet'),
    'BW': MSXXCardIsoRegionAsiaNames('ボツワナ', '보츠와나', 'Botswana', 'Botswana'),
    'BY': MSXXCardIsoRegionAsiaNames('ベラルーシ', '벨라루스', 'Belarus', 'Belarus'),
    'BZ': MSXXCardIsoRegionAsiaNames('ベリーズ', '벨리즈', 'Belize', 'Belize'),
    'CA': MSXXCardIsoRegionAsiaNames('カナダ', '캐나다', 'Kanada', 'Kanada'),
    'CC': MSXXCardIsoRegionAsiaNames('ココス(キーリング)諸島', '코코스 제도',
        'Kepulauan Cocos (Keeling)', 'Kepulauan Cocos (Keeling)'),
    'CD': MSXXCardIsoRegionAsiaNames(
        'コンゴ民主共和国(キンシャサ)', '콩고-킨샤사', 'Kongo - Kinshasa', 'Congo - Kinshasa'),
    'CF': MSXXCardIsoRegionAsiaNames('中央アフリカ共和国', '중앙 아프리카 공화국',
        'Republik Afrika Tengah', 'Republik Afrika Tengah'),
    'CG': MSXXCardIsoRegionAsiaNames('コンゴ共和国(ブラザビル)', '콩고-브라자빌',
        'Kongo - Brazzaville', 'Congo - Brazzaville'),
    'CH': MSXXCardIsoRegionAsiaNames('スイス', '스위스', 'Swiss', 'Switzerland'),
    'CI': MSXXCardIsoRegionAsiaNames(
        'コートジボワール', '코트디부아르', 'Côte d’Ivoire', 'Cote d’Ivoire'),
    'CK': MSXXCardIsoRegionAsiaNames(
        'クック諸島', '쿡 제도', 'Kepulauan Cook', 'Kepulauan Cook'),
    'CL': MSXXCardIsoRegionAsiaNames('チリ', '칠레', 'Cile', 'Chile'),
    'CM': MSXXCardIsoRegionAsiaNames('カメルーン', '카메룬', 'Kamerun', 'Cameroon'),
    'CN': MSXXCardIsoRegionAsiaNames('中国', '중국', 'Tiongkok', 'China'),
    'CO': MSXXCardIsoRegionAsiaNames('コロンビア', '콜롬비아', 'Kolombia', 'Colombia'),
    'CP': MSXXCardIsoRegionAsiaNames(
        'クリッパートン島', '클리퍼턴섬', 'Pulau Clipperton', 'Pulau Clipperton'),
    'CQ': MSXXCardIsoRegionAsiaNames('サーク島', '사크', 'Sark', 'Sark'),
    'CR': MSXXCardIsoRegionAsiaNames(
        'コスタリカ', '코스타리카', 'Kosta Rika', 'Costa Rica'),
    'CS': MSXXCardIsoRegionAsiaNames('セルビア', '세르비아', 'Serbia', 'Serbia'),
    'CU': MSXXCardIsoRegionAsiaNames('キューバ', '쿠바', 'Kuba', 'Cuba'),
    'CV': MSXXCardIsoRegionAsiaNames(
        'カーボベルデ', '카보베르데', 'Tanjung Verde', 'Cape Verde'),
    'CW': MSXXCardIsoRegionAsiaNames('キュラソー', '퀴라소', 'Curaçao', 'Curacao'),
    'CX': MSXXCardIsoRegionAsiaNames(
        'クリスマス島', '크리스마스섬', 'Pulau Natal', 'Pulau Krismas'),
    'CY': MSXXCardIsoRegionAsiaNames('キプロス', '키프로스', 'Siprus', 'Cyprus'),
    'CZ': MSXXCardIsoRegionAsiaNames('チェコ', '체코', 'Ceko', 'Czechia'),
    'DD': MSXXCardIsoRegionAsiaNames('ドイツ', '독일', 'Jerman', 'Jerman'),
    'DE': MSXXCardIsoRegionAsiaNames('ドイツ', '독일', 'Jerman', 'Jerman'),
    'DG': MSXXCardIsoRegionAsiaNames(
        'ディエゴガルシア島', '디에고 가르시아', 'Diego Garcia', 'Diego Garcia'),
    'DJ': MSXXCardIsoRegionAsiaNames('ジブチ', '지부티', 'Jibuti', 'Djibouti'),
    'DK': MSXXCardIsoRegionAsiaNames('デンマーク', '덴마크', 'Denmark', 'Denmark'),
    'DM': MSXXCardIsoRegionAsiaNames('ドミニカ国', '도미니카', 'Dominika', 'Dominica'),
    'DO': MSXXCardIsoRegionAsiaNames(
        'ドミニカ共和国', '도미니카 공화국', 'Republik Dominika', 'Republik Dominica'),
    'DY': MSXXCardIsoRegionAsiaNames('ベナン', '베냉', 'Benin', 'Benin'),
    'DZ': MSXXCardIsoRegionAsiaNames('アルジェリア', '알제리', 'Aljazair', 'Algeria'),
    'EA': MSXXCardIsoRegionAsiaNames(
        'セウタ・メリリャ', '세우타 및 멜리야', 'Ceuta dan Melilla', 'Ceuta dan Melilla'),
    'EC': MSXXCardIsoRegionAsiaNames('エクアドル', '에콰도르', 'Ekuador', 'Ecuador'),
    'EE': MSXXCardIsoRegionAsiaNames('エストニア', '에스토니아', 'Estonia', 'Estonia'),
    'EG': MSXXCardIsoRegionAsiaNames('エジプト', '이집트', 'Mesir', 'Mesir'),
    'EH': MSXXCardIsoRegionAsiaNames(
        '西サハラ', '서사하라', 'Sahara Barat', 'Sahara Barat'),
    'ER': MSXXCardIsoRegionAsiaNames('エリトリア', '에리트리아', 'Eritrea', 'Eritrea'),
    'ES': MSXXCardIsoRegionAsiaNames('スペイン', '스페인', 'Spanyol', 'Sepanyol'),
    'ET': MSXXCardIsoRegionAsiaNames('エチオピア', '에티오피아', 'Etiopia', 'Ethiopia'),
    'EU': MSXXCardIsoRegionAsiaNames(
        '欧州連合', '유럽 연합', 'Uni Eropa', 'Kesatuan Eropah'),
    'FI': MSXXCardIsoRegionAsiaNames('フィンランド', '핀란드', 'Finlandia', 'Finland'),
    'FJ': MSXXCardIsoRegionAsiaNames('フィジー', '피지', 'Fiji', 'Fiji'),
    'FK': MSXXCardIsoRegionAsiaNames(
        'フォークランド諸島', '포클랜드 제도', 'Kepulauan Falkland', 'Kepulauan Falkland'),
    'FM': MSXXCardIsoRegionAsiaNames(
        'ミクロネシア連邦', '미크로네시아', 'Mikronesia', 'Micronesia'),
    'FO': MSXXCardIsoRegionAsiaNames(
        'フェロー諸島', '페로 제도', 'Kepulauan Faroe', 'Kepulauan Faroe'),
    'FR': MSXXCardIsoRegionAsiaNames('フランス', '프랑스', 'Prancis', 'Perancis'),
    'FX': MSXXCardIsoRegionAsiaNames('フランス', '프랑스', 'Prancis', 'Perancis'),
    'GA': MSXXCardIsoRegionAsiaNames('ガボン', '가봉', 'Gabon', 'Gabon'),
    'GB': MSXXCardIsoRegionAsiaNames(
        'イギリス', '영국', 'Inggris Raya', 'United Kingdom'),
    'GD': MSXXCardIsoRegionAsiaNames('グレナダ', '그레나다', 'Grenada', 'Grenada'),
    'GE': MSXXCardIsoRegionAsiaNames('ジョージア', '조지아', 'Georgia', 'Georgia'),
    'GF': MSXXCardIsoRegionAsiaNames(
        '仏領ギアナ', '프랑스령 기아나', 'Guyana Prancis', 'Guiana Perancis'),
    'GG': MSXXCardIsoRegionAsiaNames('ガーンジー', '건지', 'Guernsey', 'Guernsey'),
    'GH': MSXXCardIsoRegionAsiaNames('ガーナ', '가나', 'Ghana', 'Ghana'),
    'GI':
        MSXXCardIsoRegionAsiaNames('ジブラルタル', '지브롤터', 'Gibraltar', 'Gibraltar'),
    'GL':
        MSXXCardIsoRegionAsiaNames('グリーンランド', '그린란드', 'Greenland', 'Greenland'),
    'GM': MSXXCardIsoRegionAsiaNames('ガンビア', '감비아', 'Gambia', 'Gambia'),
    'GN': MSXXCardIsoRegionAsiaNames('ギニア', '기니', 'Guinea', 'Guinea'),
    'GP': MSXXCardIsoRegionAsiaNames(
        'グアドループ', '과들루프', 'Guadeloupe', 'Guadeloupe'),
    'GQ': MSXXCardIsoRegionAsiaNames(
        '赤道ギニア', '적도 기니', 'Guinea Ekuatorial', 'Guinea Khatulistiwa'),
    'GR': MSXXCardIsoRegionAsiaNames('ギリシャ', '그리스', 'Yunani', 'Greece'),
    'GS': MSXXCardIsoRegionAsiaNames(
        'サウスジョージア・サウスサンドウィッチ諸島',
        '사우스조지아 사우스샌드위치 제도',
        'Georgia Selatan & Kep. Sandwich Selatan',
        'Kepulauan Georgia Selatan & Sandwich Selatan'),
    'GT': MSXXCardIsoRegionAsiaNames('グアテマラ', '과테말라', 'Guatemala', 'Guatemala'),
    'GU': MSXXCardIsoRegionAsiaNames('グアム', '괌', 'Guam', 'Guam'),
    'GW': MSXXCardIsoRegionAsiaNames(
        'ギニアビサウ', '기니비사우', 'Guinea-Bissau', 'Guinea Bissau'),
    'GY': MSXXCardIsoRegionAsiaNames('ガイアナ', '가이아나', 'Guyana', 'Guyana'),
    'HK': MSXXCardIsoRegionAsiaNames('中華人民共和国香港特別行政区', '홍콩(중국 특별행정구)',
        'Hong Kong DAK Tiongkok', 'Hong Kong SAR China'),
    'HM': MSXXCardIsoRegionAsiaNames('ハード島・マクドナルド諸島', '허드 맥도널드 제도',
        'Pulau Heard dan Kepulauan McDonald', 'Kepulauan Heard & McDonald'),
    'HN': MSXXCardIsoRegionAsiaNames('ホンジュラス', '온두라스', 'Honduras', 'Honduras'),
    'HR': MSXXCardIsoRegionAsiaNames('クロアチア', '크로아티아', 'Kroasia', 'Croatia'),
    'HT': MSXXCardIsoRegionAsiaNames('ハイチ', '아이티', 'Haiti', 'Haiti'),
    'HU': MSXXCardIsoRegionAsiaNames('ハンガリー', '헝가리', 'Hungaria', 'Hungary'),
    'HV': MSXXCardIsoRegionAsiaNames(
        'ブルキナファソ', '부르키나파소', 'Burkina Faso', 'Burkina Faso'),
    'IC': MSXXCardIsoRegionAsiaNames(
        'カナリア諸島', '카나리아 제도', 'Kepulauan Canaria', 'Kepulauan Canary'),
    'ID':
        MSXXCardIsoRegionAsiaNames('インドネシア', '인도네시아', 'Indonesia', 'Indonesia'),
    'IE': MSXXCardIsoRegionAsiaNames('アイルランド', '아일랜드', 'Irlandia', 'Ireland'),
    'IL': MSXXCardIsoRegionAsiaNames('イスラエル', '이스라엘', 'Israel', 'Israel'),
    'IM': MSXXCardIsoRegionAsiaNames('マン島', '맨섬', 'Pulau Man', 'Isle of Man'),
    'IN': MSXXCardIsoRegionAsiaNames('インド', '인도', 'India', 'India'),
    'IO': MSXXCardIsoRegionAsiaNames('英領インド洋地域', '영국령 인도양 지역',
        'Wilayah Inggris di Samudra Hindia', 'Wilayah Lautan Hindi British'),
    'IQ': MSXXCardIsoRegionAsiaNames('イラク', '이라크', 'Irak', 'Iraq'),
    'IR': MSXXCardIsoRegionAsiaNames('イラン', '이란', 'Iran', 'Iran'),
    'IS': MSXXCardIsoRegionAsiaNames('アイスランド', '아이슬란드', 'Islandia', 'Iceland'),
    'IT': MSXXCardIsoRegionAsiaNames('イタリア', '이탈리아', 'Italia', 'Itali'),
    'JE': MSXXCardIsoRegionAsiaNames('ジャージー', '저지', 'Jersey', 'Jersey'),
    'JM': MSXXCardIsoRegionAsiaNames('ジャマイカ', '자메이카', 'Jamaika', 'Jamaica'),
    'JO': MSXXCardIsoRegionAsiaNames('ヨルダン', '요르단', 'Yordania', 'Jordan'),
    'JP': MSXXCardIsoRegionAsiaNames('日本', '일본', 'Jepang', 'Jepun'),
    'KE': MSXXCardIsoRegionAsiaNames('ケニア', '케냐', 'Kenya', 'Kenya'),
    'KG': MSXXCardIsoRegionAsiaNames(
        'キルギス', '키르기스스탄', 'Kirgizstan', 'Kyrgyzstan'),
    'KH': MSXXCardIsoRegionAsiaNames('カンボジア', '캄보디아', 'Kamboja', 'Kemboja'),
    'KI': MSXXCardIsoRegionAsiaNames('キリバス', '키리바시', 'Kiribati', 'Kiribati'),
    'KM': MSXXCardIsoRegionAsiaNames('コモロ', '코모로', 'Komoro', 'Comoros'),
    'KN': MSXXCardIsoRegionAsiaNames('セントクリストファー・ネーヴィス', '세인트키츠 네비스',
        'Saint Kitts dan Nevis', 'Saint Kitts dan Nevis'),
    'KP': MSXXCardIsoRegionAsiaNames('北朝鮮', '북한', 'Korea Utara', 'Korea Utara'),
    'KR': MSXXCardIsoRegionAsiaNames(
        '韓国', '대한민국', 'Korea Selatan', 'Korea Selatan'),
    'KW': MSXXCardIsoRegionAsiaNames('クウェート', '쿠웨이트', 'Kuwait', 'Kuwait'),
    'KY': MSXXCardIsoRegionAsiaNames(
        'ケイマン諸島', '케이맨 제도', 'Kepulauan Cayman', 'Kepulauan Cayman'),
    'KZ': MSXXCardIsoRegionAsiaNames(
        'カザフスタン', '카자흐스탄', 'Kazakhstan', 'Kazakhstan'),
    'LA': MSXXCardIsoRegionAsiaNames('ラオス', '라오스', 'Laos', 'Laos'),
    'LB': MSXXCardIsoRegionAsiaNames('レバノン', '레바논', 'Lebanon', 'Lubnan'),
    'LC': MSXXCardIsoRegionAsiaNames(
        'セントルシア', '세인트루시아', 'Saint Lucia', 'Saint Lucia'),
    'LI': MSXXCardIsoRegionAsiaNames(
        'リヒテンシュタイン', '리히텐슈타인', 'Liechtenstein', 'Liechtenstein'),
    'LK': MSXXCardIsoRegionAsiaNames('スリランカ', '스리랑카', 'Sri Lanka', 'Sri Lanka'),
    'LR': MSXXCardIsoRegionAsiaNames('リベリア', '라이베리아', 'Liberia', 'Liberia'),
    'LS': MSXXCardIsoRegionAsiaNames('レソト', '레소토', 'Lesotho', 'Lesotho'),
    'LT': MSXXCardIsoRegionAsiaNames('リトアニア', '리투아니아', 'Lituania', 'Lithuania'),
    'LU': MSXXCardIsoRegionAsiaNames(
        'ルクセンブルク', '룩셈부르크', 'Luksemburg', 'Luxembourg'),
    'LV': MSXXCardIsoRegionAsiaNames('ラトビア', '라트비아', 'Latvia', 'Latvia'),
    'LY': MSXXCardIsoRegionAsiaNames('リビア', '리비아', 'Libya', 'Libya'),
    'MA': MSXXCardIsoRegionAsiaNames('モロッコ', '모로코', 'Maroko', 'Maghribi'),
    'MC': MSXXCardIsoRegionAsiaNames('モナコ', '모나코', 'Monako', 'Monaco'),
    'MD': MSXXCardIsoRegionAsiaNames('モルドバ', '몰도바', 'Moldova', 'Moldova'),
    'ME': MSXXCardIsoRegionAsiaNames(
        'モンテネグロ', '몬테네그로', 'Montenegro', 'Montenegro'),
    'MF': MSXXCardIsoRegionAsiaNames(
        'サン・マルタン', '생마르탱', 'Saint Martin', 'Saint Martin'),
    'MG': MSXXCardIsoRegionAsiaNames(
        'マダガスカル', '마다가스카르', 'Madagaskar', 'Madagaskar'),
    'MH': MSXXCardIsoRegionAsiaNames(
        'マーシャル諸島', '마셜 제도', 'Kepulauan Marshall', 'Kepulauan Marshall'),
    'MK': MSXXCardIsoRegionAsiaNames(
        '北マケドニア', '북마케도니아', 'Makedonia Utara', 'Macedonia Utara'),
    'ML': MSXXCardIsoRegionAsiaNames('マリ', '말리', 'Mali', 'Mali'),
    'MM': MSXXCardIsoRegionAsiaNames(
        'ミャンマー (ビルマ)', '미얀마', 'Myanmar (Burma)', 'Myanmar (Burma)'),
    'MN': MSXXCardIsoRegionAsiaNames('モンゴル', '몽골', 'Mongolia', 'Mongolia'),
    'MO': MSXXCardIsoRegionAsiaNames('中華人民共和国マカオ特別行政区', '마카오(중국 특별행정구)',
        'Makau DAK Tiongkok', 'Macau SAR China'),
    'MP': MSXXCardIsoRegionAsiaNames('北マリアナ諸島', '북마리아나제도',
        'Kepulauan Mariana Utara', 'Kepulauan Mariana Utara'),
    'MQ': MSXXCardIsoRegionAsiaNames(
        'マルティニーク', '마르티니크', 'Martinik', 'Martinique'),
    'MR': MSXXCardIsoRegionAsiaNames(
        'モーリタニア', '모리타니', 'Mauritania', 'Mauritania'),
    'MS': MSXXCardIsoRegionAsiaNames(
        'モントセラト', '몬트세라트', 'Montserrat', 'Montserrat'),
    'MT': MSXXCardIsoRegionAsiaNames('マルタ', '몰타', 'Malta', 'Malta'),
    'MU':
        MSXXCardIsoRegionAsiaNames('モーリシャス', '모리셔스', 'Mauritius', 'Mauritius'),
    'MV': MSXXCardIsoRegionAsiaNames('モルディブ', '몰디브', 'Maladewa', 'Maldives'),
    'MW': MSXXCardIsoRegionAsiaNames('マラウイ', '말라위', 'Malawi', 'Malawi'),
    'MX': MSXXCardIsoRegionAsiaNames('メキシコ', '멕시코', 'Meksiko', 'Mexico'),
    'MY': MSXXCardIsoRegionAsiaNames('マレーシア', '말레이시아', 'Malaysia', 'Malaysia'),
    'MZ':
        MSXXCardIsoRegionAsiaNames('モザンビーク', '모잠비크', 'Mozambik', 'Mozambique'),
    'NA': MSXXCardIsoRegionAsiaNames('ナミビア', '나미비아', 'Namibia', 'Namibia'),
    'NC': MSXXCardIsoRegionAsiaNames(
        'ニューカレドニア', '뉴칼레도니아', 'Kaledonia Baru', 'New Caledonia'),
    'NE': MSXXCardIsoRegionAsiaNames('ニジェール', '니제르', 'Niger', 'Niger'),
    'NF': MSXXCardIsoRegionAsiaNames(
        'ノーフォーク島', '노퍽섬', 'Kepulauan Norfolk', 'Pulau Norfolk'),
    'NG': MSXXCardIsoRegionAsiaNames('ナイジェリア', '나이지리아', 'Nigeria', 'Nigeria'),
    'NH': MSXXCardIsoRegionAsiaNames('バヌアツ', '바누아투', 'Vanuatu', 'Vanuatu'),
    'NI': MSXXCardIsoRegionAsiaNames('ニカラグア', '니카라과', 'Nikaragua', 'Nicaragua'),
    'NL': MSXXCardIsoRegionAsiaNames('オランダ', '네덜란드', 'Belanda', 'Belanda'),
    'NO': MSXXCardIsoRegionAsiaNames('ノルウェー', '노르웨이', 'Norwegia', 'Norway'),
    'NP': MSXXCardIsoRegionAsiaNames('ネパール', '네팔', 'Nepal', 'Nepal'),
    'NR': MSXXCardIsoRegionAsiaNames('ナウル', '나우루', 'Nauru', 'Nauru'),
    'NU': MSXXCardIsoRegionAsiaNames('ニウエ', '니우에', 'Niue', 'Niue'),
    'NZ': MSXXCardIsoRegionAsiaNames(
        'ニュージーランド', '뉴질랜드', 'Selandia Baru', 'New Zealand'),
    'OM': MSXXCardIsoRegionAsiaNames('オマーン', '오만', 'Oman', 'Oman'),
    'PA': MSXXCardIsoRegionAsiaNames('パナマ', '파나마', 'Panama', 'Panama'),
    'PE': MSXXCardIsoRegionAsiaNames('ペルー', '페루', 'Peru', 'Peru'),
    'PF': MSXXCardIsoRegionAsiaNames(
        '仏領ポリネシア', '프랑스령 폴리네시아', 'Polinesia Prancis', 'Polinesia Perancis'),
    'PG': MSXXCardIsoRegionAsiaNames(
        'パプアニューギニア', '파푸아뉴기니', 'Papua Nugini', 'Papua New Guinea'),
    'PH': MSXXCardIsoRegionAsiaNames('フィリピン', '필리핀', 'Filipina', 'Filipina'),
    'PK': MSXXCardIsoRegionAsiaNames('パキスタン', '파키스탄', 'Pakistan', 'Pakistan'),
    'PL': MSXXCardIsoRegionAsiaNames('ポーランド', '폴란드', 'Polandia', 'Poland'),
    'PM': MSXXCardIsoRegionAsiaNames('サンピエール島・ミクロン島', '생피에르 미클롱',
        'Saint Pierre dan Miquelon', 'Saint Pierre dan Miquelon'),
    'PN': MSXXCardIsoRegionAsiaNames(
        'ピトケアン諸島', '핏케언 제도', 'Kepulauan Pitcairn', 'Kepulauan Pitcairn'),
    'PR': MSXXCardIsoRegionAsiaNames(
        'プエルトリコ', '푸에르토리코', 'Puerto Riko', 'Puerto Rico'),
    'PS': MSXXCardIsoRegionAsiaNames(
        'パレスチナ自治区', '팔레스타인 지구', 'Wilayah Palestina', 'Wilayah Palestin'),
    'PT': MSXXCardIsoRegionAsiaNames('ポルトガル', '포르투갈', 'Portugal', 'Portugal'),
    'PW': MSXXCardIsoRegionAsiaNames('パラオ', '팔라우', 'Palau', 'Palau'),
    'PY': MSXXCardIsoRegionAsiaNames('パラグアイ', '파라과이', 'Paraguay', 'Paraguay'),
    'QA': MSXXCardIsoRegionAsiaNames('カタール', '카타르', 'Qatar', 'Qatar'),
    'RE': MSXXCardIsoRegionAsiaNames('レユニオン', '레위니옹', 'Réunion', 'Reunion'),
    'RH': MSXXCardIsoRegionAsiaNames('ジンバブエ', '짐바브웨', 'Zimbabwe', 'Zimbabwe'),
    'RO': MSXXCardIsoRegionAsiaNames('ルーマニア', '루마니아', 'Rumania', 'Romania'),
    'RS': MSXXCardIsoRegionAsiaNames('セルビア', '세르비아', 'Serbia', 'Serbia'),
    'RU': MSXXCardIsoRegionAsiaNames('ロシア', '러시아', 'Rusia', 'Rusia'),
    'RW': MSXXCardIsoRegionAsiaNames('ルワンダ', '르완다', 'Rwanda', 'Rwanda'),
    'SA': MSXXCardIsoRegionAsiaNames(
        'サウジアラビア', '사우디아라비아', 'Arab Saudi', 'Arab Saudi'),
    'SB': MSXXCardIsoRegionAsiaNames(
        'ソロモン諸島', '솔로몬 제도', 'Kepulauan Solomon', 'Kepulauan Solomon'),
    'SC':
        MSXXCardIsoRegionAsiaNames('セーシェル', '세이셸', 'Seychelles', 'Seychelles'),
    'SD': MSXXCardIsoRegionAsiaNames('スーダン', '수단', 'Sudan', 'Sudan'),
    'SE': MSXXCardIsoRegionAsiaNames('スウェーデン', '스웨덴', 'Swedia', 'Sweden'),
    'SG':
        MSXXCardIsoRegionAsiaNames('シンガポール', '싱가포르', 'Singapura', 'Singapura'),
    'SH': MSXXCardIsoRegionAsiaNames(
        'セントヘレナ', '세인트헬레나', 'Saint Helena', 'Saint Helena'),
    'SI': MSXXCardIsoRegionAsiaNames('スロベニア', '슬로베니아', 'Slovenia', 'Slovenia'),
    'SJ': MSXXCardIsoRegionAsiaNames('スバールバル諸島・ヤンマイエン島', '스발바르제도-얀마웬섬',
        'Kepulauan Svalbard dan Jan Mayen', 'Svalbard dan Jan Mayen'),
    'SK': MSXXCardIsoRegionAsiaNames('スロバキア', '슬로바키아', 'Slovakia', 'Slovakia'),
    'SL': MSXXCardIsoRegionAsiaNames(
        'シエラレオネ', '시에라리온', 'Sierra Leone', 'Sierra Leone'),
    'SM':
        MSXXCardIsoRegionAsiaNames('サンマリノ', '산마리노', 'San Marino', 'San Marino'),
    'SN': MSXXCardIsoRegionAsiaNames('セネガル', '세네갈', 'Senegal', 'Senegal'),
    'SO': MSXXCardIsoRegionAsiaNames('ソマリア', '소말리아', 'Somalia', 'Somalia'),
    'SR': MSXXCardIsoRegionAsiaNames('スリナム', '수리남', 'Suriname', 'Surinam'),
    'SS': MSXXCardIsoRegionAsiaNames(
        '南スーダン', '남수단', 'Sudan Selatan', 'Sudan Selatan'),
    'ST': MSXXCardIsoRegionAsiaNames('サントメ・プリンシペ', '상투메 프린시페',
        'Sao Tome dan Principe', 'Sao Tome dan Principe'),
    'SU': MSXXCardIsoRegionAsiaNames('ロシア', '러시아', 'Rusia', 'Rusia'),
    'SV': MSXXCardIsoRegionAsiaNames(
        'エルサルバドル', '엘살바도르', 'El Salvador', 'El Salvador'),
    'SX': MSXXCardIsoRegionAsiaNames(
        'シント・マールテン', '신트마르턴', 'Sint Maarten', 'Sint Maarten'),
    'SY': MSXXCardIsoRegionAsiaNames('シリア', '시리아', 'Suriah', 'Syria'),
    'SZ': MSXXCardIsoRegionAsiaNames('エスワティニ', '에스와티니', 'eSwatini', 'Eswatini'),
    'TA': MSXXCardIsoRegionAsiaNames(
        'トリスタン・ダ・クーニャ', '트리스탄다쿠나', 'Tristan da Cunha', 'Tristan da Cunha'),
    'TC': MSXXCardIsoRegionAsiaNames('タークス・カイコス諸島', '터크스 케이커스 제도',
        'Kepulauan Turks dan Caicos', 'Kepulauan Turks dan Caicos'),
    'TD': MSXXCardIsoRegionAsiaNames('チャド', '차드', 'Chad', 'Chad'),
    'TF': MSXXCardIsoRegionAsiaNames('仏領極南諸島', '프랑스령 남방 지역',
        'Wilayah Selatan Prancis', 'Wilayah Selatan Perancis'),
    'TG': MSXXCardIsoRegionAsiaNames('トーゴ', '토고', 'Togo', 'Togo'),
    'TH': MSXXCardIsoRegionAsiaNames('タイ', '태국', 'Thailand', 'Thailand'),
    'TJ': MSXXCardIsoRegionAsiaNames(
        'タジキスタン', '타지키스탄', 'Tajikistan', 'Tajikistan'),
    'TK': MSXXCardIsoRegionAsiaNames('トケラウ', '토켈라우', 'Tokelau', 'Tokelau'),
    'TL': MSXXCardIsoRegionAsiaNames(
        '東ティモール', '동티모르', 'Timor Leste', 'Timor-Leste'),
    'TM': MSXXCardIsoRegionAsiaNames(
        'トルクメニスタン', '투르크메니스탄', 'Turkmenistan', 'Turkmenistan'),
    'TN': MSXXCardIsoRegionAsiaNames('チュニジア', '튀니지', 'Tunisia', 'Tunisia'),
    'TO': MSXXCardIsoRegionAsiaNames('トンガ', '통가', 'Tonga', 'Tonga'),
    'TP': MSXXCardIsoRegionAsiaNames(
        '東ティモール', '동티모르', 'Timor Leste', 'Timor-Leste'),
    'TR': MSXXCardIsoRegionAsiaNames('トルコ', '튀르키예', 'Turki', 'Turkiye'),
    'TT': MSXXCardIsoRegionAsiaNames('トリニダード・トバゴ', '트리니다드 토바고',
        'Trinidad dan Tobago', 'Trinidad dan Tobago'),
    'TV': MSXXCardIsoRegionAsiaNames('ツバル', '투발루', 'Tuvalu', 'Tuvalu'),
    'TW': MSXXCardIsoRegionAsiaNames('台湾', '대만', 'Taiwan', 'Taiwan'),
    'TZ': MSXXCardIsoRegionAsiaNames('タンザニア', '탄자니아', 'Tanzania', 'Tanzania'),
    'UA': MSXXCardIsoRegionAsiaNames('ウクライナ', '우크라이나', 'Ukraina', 'Ukraine'),
    'UG': MSXXCardIsoRegionAsiaNames('ウガンダ', '우간다', 'Uganda', 'Uganda'),
    'UK': MSXXCardIsoRegionAsiaNames(
        'イギリス', '영국', 'Inggris Raya', 'United Kingdom'),
    'UM': MSXXCardIsoRegionAsiaNames('合衆国領有小離島', '미국령 해외 제도',
        'Kepulauan Terluar AS', 'Kepulauan Terpencil A.S.'),
    'US': MSXXCardIsoRegionAsiaNames(
        'アメリカ合衆国', '미국', 'Amerika Serikat', 'Amerika Syarikat'),
    'UY': MSXXCardIsoRegionAsiaNames('ウルグアイ', '우루과이', 'Uruguay', 'Uruguay'),
    'UZ': MSXXCardIsoRegionAsiaNames(
        'ウズベキスタン', '우즈베키스탄', 'Uzbekistan', 'Uzbekistan'),
    'VA': MSXXCardIsoRegionAsiaNames(
        'バチカン市国', '바티칸 시국', 'Vatikan', 'Kota Vatican'),
    'VC': MSXXCardIsoRegionAsiaNames('セントビンセント及びグレナディーン諸島', '세인트빈센트그레나딘',
        'Saint Vincent dan Grenadine', 'Saint Vincent dan Grenadines'),
    'VD': MSXXCardIsoRegionAsiaNames('ベトナム', '베트남', 'Vietnam', 'Vietnam'),
    'VE':
        MSXXCardIsoRegionAsiaNames('ベネズエラ', '베네수엘라', 'Venezuela', 'Venezuela'),
    'VG': MSXXCardIsoRegionAsiaNames('英領ヴァージン諸島', '영국령 버진아일랜드',
        'Kepulauan Virgin Britania Raya', 'Kepulauan Virgin British'),
    'VI': MSXXCardIsoRegionAsiaNames('米領ヴァージン諸島', '미국령 버진아일랜드',
        'Kepulauan Virgin Amerika Serikat', 'Kepulauan Virgin A.S.'),
    'VN': MSXXCardIsoRegionAsiaNames('ベトナム', '베트남', 'Vietnam', 'Vietnam'),
    'VU': MSXXCardIsoRegionAsiaNames('バヌアツ', '바누아투', 'Vanuatu', 'Vanuatu'),
    'WF': MSXXCardIsoRegionAsiaNames('ウォリス・フツナ', '왈리스-푸투나 제도',
        'Kepulauan Wallis dan Futuna', 'Wallis dan Futuna'),
    'WS': MSXXCardIsoRegionAsiaNames('サモア', '사모아', 'Samoa', 'Samoa'),
    'XK': MSXXCardIsoRegionAsiaNames('コソボ', '코소보', 'Kosovo', 'Kosovo'),
    'YD': MSXXCardIsoRegionAsiaNames('イエメン', '예멘', 'Yaman', 'Yaman'),
    'YE': MSXXCardIsoRegionAsiaNames('イエメン', '예멘', 'Yaman', 'Yaman'),
    'YT': MSXXCardIsoRegionAsiaNames('マヨット', '마요트', 'Mayotte', 'Mayotte'),
    'YU': MSXXCardIsoRegionAsiaNames('セルビア', '세르비아', 'Serbia', 'Serbia'),
    'ZA': MSXXCardIsoRegionAsiaNames(
        '南アフリカ', '남아프리카', 'Afrika Selatan', 'Afrika Selatan'),
    'ZM': MSXXCardIsoRegionAsiaNames('ザンビア', '잠비아', 'Zambia', 'Zambia'),
    'ZR': MSXXCardIsoRegionAsiaNames(
        'コンゴ民主共和国(キンシャサ)', '콩고-킨샤사', 'Kongo - Kinshasa', 'Congo - Kinshasa'),
    'ZW': MSXXCardIsoRegionAsiaNames('ジンバブエ', '짐바브웨', 'Zimbabwe', 'Zimbabwe'),
  };
}
