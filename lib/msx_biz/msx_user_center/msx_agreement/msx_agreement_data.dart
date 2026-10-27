/// 用户协议与隐私条款多语言数据
///
/// 内容迁移自 RN 项目（mystks_react_native）：
/// - 用户协议：src/views/login/components/TermService.jsx
/// - 隐私条款：src/views/login/components/PrivacyProtection.jsx
///
/// 支持语言与 RN 一致：zh / zh_TW / en / ja / ko / ru / es / pt。
/// 本文件由脚本生成，如需调整协议内容请同步修改 RN 源文件后重新生成。
library;

import 'msx_agreement_model.dart';

export 'msx_agreement_model.dart';

/// 用户协议（服务条款）各语言内容
const Map<String, List<MSXAgreementSection>> msxUserAgreementData =
    <String, List<MSXAgreementSection>>{
  'zh': <MSXAgreementSection>[
    MSXAgreementSection(
      isMainTitle: true,
      mainTitle: 'MSX 服务条款',
      updateTime: '最近更新时间 2026年10月27日',
    ),
    MSXAgreementSection(
      title: '1. 接受条款与主体说明',
      content: <String>[
        '1.1 协议达成： 通过访问或使用 MSX 协议（以下简称“本平台”），您确认已阅读、理解并同意受本服务条款（以下简称“条款”）约束。 ',
        '1.2 本平台 MSX Fintech Holding limited(MSX) 为实际服务提供者，负责本平台的开发、运营、维护、用户支持及所有相关服务。',
      ],
    ),
    MSXAgreementSection(
      title: '2. 服务描述',
      content: <String>[
        'MSX 提供基于账户的数字资产服务，包括账户登录、身份认证、钱包余额、交易和提现。您理解并同意：',
        '• 账户服务：订单、余额、充值和提现作为账户服务处理。这与您使用自托管钱包自行发起的链上转账是分开的；',
        '• 身份认证：服务需要时，您提交身份证件，以便 MSX 完成认证；',
        '• 技术风险：如果提供链上功能，该功能仍可能存在未被发现的漏洞。使用该功能即表示您自行承担相关风险。',
      ],
    ),
    MSXAgreementSection(
      title: '3. 用户资格与受限司法管辖区',
      content: <String>[
        '您在访问或使用本平台时，必须满足以下条件并作出合规声明：',
        '3.1 法定年龄： 您已达到所在地法律规定的法定成年年龄（通常为 18 周岁以上）。',
        '3.2 禁入区域声明： 本平台明确不对以下国家或地区的居民、公民或在该地设立的法律实体提供服务：',
        '美国 (United States)；',
        '加拿大 (Canada)；',
        '中国香港 (Hong Kong, China)；',
        '受制裁地区： 任何被联合国、美国财政部海外资产控制办公室（OFAC）、或相关国际组织列入制裁名单的国家或地区（包括但不限于朝鲜、伊朗、叙利亚、古巴、克里米亚地区等）。 ',
        '3.3 合规义务： 您不是代表上述受限地区的人员使用本平台。您承诺不通过使用 VPN、代理服务器等技术手段绕过本平台的地理位置限制。',
      ],
    ),
    MSXAgreementSection(
      title: '4. 用户责任',
      content: <String>[
        '4.1 资产安全：您需自行负责钱包私钥、助记词及其他身份验证信息的保密，MSX 对因私钥泄露、丢失或被盗导致的资产损失不承担责任。',
        '4.2 合规义务：您需确保交易行为符合所在国家/地区的法律法规，包括但不限于申报税务、遵守资本管制政策等。',
        '4.3 禁止行为：您不得通过本平台从事以下活动：',
        '• 干扰协议智能合约的正常运行；',
        '• 利用漏洞进行套利、攻击或欺诈；',
        '• 传播恶意代码或实施网络犯罪。',
      ],
    ),
    MSXAgreementSection(
      title: '5. 免责声明',
      content: <String>[
        '5.1 “按现状”提供：MSX 协议及相关服务均以“现状”提供，不提供任何形式的明示或默示保证（包括但不限于适用性、安全性或连续性）。',
        '5.2 责任限制：因以下原因导致的损失，MSX 及其开发者、贡献者不承担责任：',
        '• 智能合约漏洞或区块链网络故障；',
        '• 市场价格波动或交易决策失误；',
        '• 政府监管行动或法律法规变更。',
        '5.3 第三方风险：本平台可能集成第三方服务（如预言机、跨链桥），此类服务的风险由用户自行承担。',
      ],
    ),
    MSXAgreementSection(
      title: '6. 知识产权',
      content: <String>[
        '6.1 MSX 的智能合约代码、品牌标识及文档内容均受版权和商标法保护，未经书面许可不得用于商业目的。',
        '6.2 用户可自由访问、分叉或修改开源代码，但需遵守相关开源许可证条款（如 MIT、GPL）。',
      ],
    ),
    MSXAgreementSection(
      title: '7. 协议修改与终止',
      content: <String>[
        '7.1 MSX 保留随时修改本条款的权利，更新后的条款将通过平台公告或GitHub仓库发布，继续使用服务视为接受修订内容。',
        '7.2 用户可随时停止使用本平台，但已执行的链上交易不可撤销。',
      ],
    ),
    MSXAgreementSection(
      title: '8. 管辖法律与争议解决',
      content: <String>[
        '8.1 本条款受英属维京群岛法律管辖，排除其冲突法规则。',
        '8.2 任何争议应优先通过友好协商解决；协商不成时，双方同意提交至英属维京群岛仲裁机构或法院解决。',
      ],
    ),
    MSXAgreementSection(
      title: '9. 其他',
      content: <String>[
        '9.1 本条款中无效条款不影响其余条款效力。',
        '9.2 本条款未明示的权利由 MSX 保留。',
      ],
    ),
  ],
  'zh_TW': <MSXAgreementSection>[
    MSXAgreementSection(
      isMainTitle: true,
      mainTitle: 'MSX 服務條款',
      updateTime: '最後更新於 2026 年 10 月 27 日',
    ),
    MSXAgreementSection(
      title: '1. 條款接受與主體揭露',
      content: <String>[
        '1.1 條款接受：當您存取或使用 MSX 協議（以下稱「平台」）時，即表示您已閱讀、理解並同意受本服務條款（以下稱「條款」）之約束。',
        '1.2 本平台 MSX Fintech Holding limited(MSX) 為實際服務提供者，負責本平台之開發、營運、維護、用戶支援及所有相關服務。',
      ],
    ),
    MSXAgreementSection(
      title: '2. 服務說明',
      content: <String>[
        'MSX 提供以帳戶為基礎的數位資產服務，包括帳戶登入、身分認證、錢包餘額、交易和提現。您理解並同意：',
        '• 帳戶服務：訂單、餘額、充值和提現作為帳戶服務處理。這與您使用自我託管錢包自行發起的鏈上轉賬是分開的；',
        '• 身分認證：服務需要時，您提交身分證件，以便 MSX 完成認證；',
        '• 技術風險：如果提供鏈上功能，該功能仍可能存在未被發現的漏洞。使用該功能即表示您自行承擔相關風險。',
      ],
    ),
    MSXAgreementSection(
      title: '3. 使用者資格與限制司法轄區',
      content: <String>[
        '存取或使用本平台時，您必須符合以下條件並作出合規聲明：',
        '3.1 法定年齡：您已達居住司法轄區所規定之法定成年年齡（通常為年滿 18 歲）。',
        '3.2 限制司法轄區：本平台不向以下國家或地區之居民、公民或於該等地區設立之法人提供服務：',
        '• 美國；',
        '• 加拿大；',
        '• 中國香港；',
        '• 受制裁地區：任何列入聯合國、美國財政部外國資產管制辦公室（OFAC）或其他相關國際組織制裁名單之國家或地區（包括但不限於北韓、伊朗、敘利亞、古巴及克里米亞地區）。',
        '3.3 合規義務：您聲明並保證，未代表上述限制地區之任何個人或實體使用本平台，並承諾不透過 VPN、代理伺服器或其他技術手段規避平台之地理限制。',
      ],
    ),
    MSXAgreementSection(
      title: '4. 使用者責任',
      content: <String>[
        '4.1 資產安全：錢包私鑰、助記詞及其他驗證資訊之保管完全由您自行負責。因私鑰洩露、遺失或遭竊所致之資產損失，MSX 概不負責。',
        '4.2 合規義務：您應確保自身交易行為符合您所在國家或地區之相關法律法規，包括但不限於稅務申報及資本管制規定。',
        '4.3 禁止行為：您不得於平台上從事以下行為：',
        '• 干擾協議智慧合約之正常運作；',
        '• 利用漏洞進行套利、攻擊或詐欺行為；',
        '• 散布惡意程式碼或從事網路犯罪行為。',
      ],
    ),
    MSXAgreementSection(
      title: '5. 免責聲明',
      content: <String>[
        '5.1 「現狀提供」：MSX 協議及相關服務係按「現狀」提供，不提供任何明示或默示之保證（包括但不限於適用性、安全性或持續性）。',
        '5.2 責任限制：因下列原因所致之損失，MSX 及其開發者／貢獻者不承擔任何責任：',
        '• 智慧合約漏洞或區塊鏈網路故障；',
        '• 市場價格波動或交易決策錯誤；',
        '• 政府監管行為或法律法規之變更。',
        '5.3 第三方風險：平台可能整合第三方服務（如預言機、跨鏈橋），相關風險由使用者自行承擔。',
      ],
    ),
    MSXAgreementSection(
      title: '6. 智慧財產權',
      content: <String>[
        '6.1 MSX 之智慧合約程式碼、品牌標誌及相關文件受著作權及商標法保護，未經書面許可不得作商業用途。',
        '6.2 使用者得自由存取、分叉或修改開源程式碼，但須遵守相關開源授權條款（如 MIT、GPL）。',
      ],
    ),
    MSXAgreementSection(
      title: '7. 條款修改與終止',
      content: <String>[
        '7.1 MSX 保留隨時修改本條款之權利。更新後之條款將透過平台公告或 GitHub 儲存庫發布，持續使用即視為接受修訂後之條款。',
        '7.2 使用者得隨時停止使用平台，但已於鏈上執行之交易不可撤銷。',
      ],
    ),
    MSXAgreementSection(
      title: '8. 準據法與爭議解決',
      content: <String>[
        '8.1 本條款受英屬維京群島法律管轄，並排除其法律衝突規則。',
        '8.2 任何爭議應優先透過協商解決；協商不成時，雙方同意將爭議提交英屬維京群島之仲裁機構或法院。',
      ],
    ),
    MSXAgreementSection(
      title: '9. 其他',
      content: <String>[
        '9.1 本條款任何條款之無效，不影響其餘條款之效力。',
        '9.2 本條款未明示授予之權利，均由 MSX 保留。',
      ],
    ),
  ],
  'en': <MSXAgreementSection>[
    MSXAgreementSection(
      isMainTitle: true,
      mainTitle: 'MSX Terms of Service',
      updateTime: 'Last updated on October 27, 2026',
    ),
    MSXAgreementSection(
      title: '1. Terms Acceptance and Entity Disclosure',
      content: <String>[
        '1.1 Acceptance of Terms: By accessing or using the MSX Protocol (hereinafter referred to as "the Platform"), you acknowledge that you have read, understood, and agreed to be bound by these Terms of Service (hereinafter referred to as "the Terms").',
        '1.2 Entity Disclosure: MSX Fintech Holding limited (MSX) is the actual service provider of the Platform, responsible for the development, operation, maintenance, user support, and all related services of the Platform.',
      ],
    ),
    MSXAgreementSection(
      title: '2. Service Description',
      content: <String>[
        'MSX provides account-based digital asset services, including account access, identity verification, wallet balances, trading, and withdrawals. You understand and agree that:',
        '• Account services: Orders, balances, deposits, and withdrawals are processed as part of your account. This is separate from a transfer you start yourself with a self-custody wallet;',
        '• Identity verification: Where the service requires it, you submit identity documents so MSX can complete verification;',
        '• Technical risks: Where an on-chain feature is offered, that feature may still contain undiscovered vulnerabilities. By using that feature, you accept the associated risks.',
      ],
    ),
    MSXAgreementSection(
      title: '3. User Eligibility and Restricted Jurisdictions',
      content: <String>[
        'When accessing or using the Platform, you must satisfy the following conditions and provide a compliance declaration:',
        '3.1 Legal Age: You have reached the legal age of majority required by your jurisdiction (typically 18 years of age or older).',
        '3.2 Restricted Jurisdictions: The Platform explicitly does not provide services to residents, citizens, or legal entities incorporated in the following countries or regions:',
        '• The United States;',
        '• Canada;',
        '• Hong Kong, China;',
        '• Sanctioned Regions: Any country or region listed on sanctions lists maintained by the United Nations, the U.S. Department of the Treasury’s Office of Foreign Assets Control (OFAC), or other relevant international organizations (including but not limited to North Korea, Iran, Syria, Cuba, and the Crimea region).',
        '3.3 Compliance Obligations: You represent and warrant that you are not using the Platform on behalf of any person or entity from the aforementioned restricted regions. You commit not to bypass the Platform\'s geographical restrictions through the use of VPNs, proxy servers, or other technical means.',
      ],
    ),
    MSXAgreementSection(
      title: '4. User Responsibilities',
      content: <String>[
        '4.1 Asset security: You are solely responsible for keeping your wallet private keys, mnemonic phrases, and other authentication information confidential. MSX is not liable for any asset loss caused by the leakage, loss, or theft of private keys.',
        '4.2 Compliance obligations: You must ensure that your trading activities comply with the laws and regulations of your country/region, including but not limited to tax reporting and capital control policies.',
        '4.3 Prohibited activities: You must not engage in the following activities on the Platform:',
        '• Disrupting the normal operation of the protocol\'s smart contracts;',
        '• Exploiting vulnerabilities for arbitrage, attacks, or fraud;',
        '• Spreading malicious code or committing cybercrimes.',
      ],
    ),
    MSXAgreementSection(
      title: '5. Disclaimer',
      content: <String>[
        '5.1 "As-is" provision: The MSX protocol and related services are provided "as-is" without any express or implied warranties (including but not limited to suitability, security, or continuity).',
        '5.2 Limitation of liability: MSX and its developers/contributors are not liable for losses caused by:',
        '• Smart contract vulnerabilities or blockchain network failures;',
        '• Market price fluctuations or trading decision errors;',
        '• Government regulatory actions or changes in laws and regulations.',
        '5.3 Third-party risks: The Platform may integrate third-party services (e.g., oracles, cross-chain bridges). The risks associated with such services are borne by the user.',
      ],
    ),
    MSXAgreementSection(
      title: '6. Intellectual Property',
      content: <String>[
        '6.1 The smart contract code, brand logos, and documentation of MSX are protected by copyright and trademark laws and may not be used for commercial purposes without written permission.',
        '6.2 Users are free to access, fork, or modify the open-source code, but must comply with the terms of the relevant open-source licenses (e.g., MIT, GPL).',
      ],
    ),
    MSXAgreementSection(
      title: '7. Modification and Termination',
      content: <String>[
        '7.1 MSX reserves the right to modify these Terms at any time. Updated Terms will be published through platform announcements or the GitHub repository. Continued use of the services constitutes acceptance of the revised Terms.',
        '7.2 Users may stop using the Platform at any time, but executed on-chain transactions are irreversible.',
      ],
    ),
    MSXAgreementSection(
      title: '8. Governing Law and Dispute Resolution',
      content: <String>[
        '8.1 These terms are governed by the laws of the British Virgin Islands, excluding its conflict of laws rules.',
        '8.2 Any disputes shall be resolved amicably through negotiation as a priority; if negotiation fails, both parties agree to submit the dispute to arbitration institutions or courts in the British Virgin Islands.',
      ],
    ),
    MSXAgreementSection(
      title: '9. Miscellaneous',
      content: <String>[
        '9.1 The invalidity of any clause in these Terms does not affect the validity of the remaining clauses.',
        '9.2 Rights not expressly granted in these Terms are reserved by MSX.',
      ],
    ),
  ],
  'ja': <MSXAgreementSection>[
    MSXAgreementSection(
      isMainTitle: true,
      mainTitle: 'MSX 利用規約',
      updateTime: '最終更新日：2026年10月27日',
    ),
    MSXAgreementSection(
      title: '1. 規約への同意および事業体の開示',
      content: <String>[
        '1.1 規約への同意：MSX プロトコル（以下「本プラットフォーム」）にアクセスまたは利用することにより、利用者は本利用規約（以下「本規約」）を読み、理解し、これに拘束されることに同意したものとみなされます。',
        '1.2 事業体の開示：本プラットフォームの実際のサービス提供者は MSX Fintech Holding limited(MSX) であり、本プラットフォームの開発、運営、保守、ユーザーサポートおよび関連するすべてのサービスを担当します。',
      ],
    ),
    MSXAgreementSection(
      title: '2. サービス内容',
      content: <String>[
        'MSX は、口座ログイン、本人確認、ウォレット残高、取引、出金を含む、口座に基づくデジタル資産サービスを提供します。利用者は以下を理解し、同意するものとします：',
        '• 口座サービス：注文、残高、入金、出金は口座サービスとして処理されます。これは、利用者が自己管理ウォレットで自ら開始するチェーン上の送金とは別です；',
        '• 本人確認：サービスに必要な場合、利用者は証明書を提出し、MSX が確認を完了します；',
        '• 技術的リスク：チェーン上の機能が提供される場合、その機能には未発見の脆弱性が残る可能性があります。その機能を利用することにより、利用者は関連するリスクを自ら負います。',
      ],
    ),
    MSXAgreementSection(
      title: '3. 利用資格および制限地域',
      content: <String>[
        '本プラットフォームを利用するにあたり、利用者は以下の条件を満たし、コンプライアンスに関する表明を行う必要があります：',
        '3.1 法定年齢：利用者は、居住する法域における法定成年年齢（通常は18歳以上）に達している必要があります。',
        '3.2 制限地域：本プラットフォームは、以下の国または地域の居住者、市民、または当該地域で設立された法人に対してサービスを提供しません：',
        '• アメリカ合衆国；',
        '• カナダ；',
        '• 中国香港；',
        '• 制裁対象地域：国連、米国財務省外国資産管理局（OFAC）またはその他の国際機関の制裁リストに掲載されている国または地域（北朝鮮、イラン、シリア、キューバ、クリミア地域を含みますがこれらに限定されません）。',
        '3.3 コンプライアンス義務：利用者は、上記制限地域の個人または法人を代表して本プラットフォームを利用していないことを表明・保証し、VPN、プロキシサーバー等の技術的手段を用いて地理的制限を回避しないことを約束します。',
      ],
    ),
    MSXAgreementSection(
      title: '4. 利用者の責任',
      content: <String>[
        '4.1 資産の安全管理：ウォレットの秘密鍵、リカバリーフレーズおよびその他の認証情報の管理は、すべて利用者自身の責任となります。秘密鍵の漏洩、紛失、盗難による資産損失について、MSX は一切責任を負いません。',
        '4.2 法令遵守：利用者は、自身の取引行為が居住国・地域の法令（税務申告や資本規制を含みますがこれらに限定されません）に準拠していることを保証するものとします。',
        '4.3 禁止行為：利用者は、本プラットフォームにおいて以下の行為を行ってはなりません：',
        '• プロトコルのスマートコントラクトの正常な動作を妨害する行為；',
        '• 脆弱性を利用した裁定取引、攻撃、詐欺行為；',
        '• 悪意あるコードの拡散またはサイバー犯罪行為。',
      ],
    ),
    MSXAgreementSection(
      title: '5. 免責事項',
      content: <String>[
        '5.1 現状有姿：MSX プロトコルおよび関連サービスは「現状有姿」で提供され、適合性、安全性、継続性を含むいかなる明示または黙示の保証も行いません。',
        '5.2 責任の制限：以下の事由により生じた損失について、MSX およびその開発者・貢献者は一切責任を負いません：',
        '• スマートコントラクトの脆弱性またはブロックチェーンネットワークの障害；',
        '• 市場価格の変動または取引判断の誤り；',
        '• 政府の規制措置または法令の変更。',
        '5.3 第三者サービスのリスク：本プラットフォームは、オラクルやクロスチェーンブリッジ等の第三者サービスを統合する場合があり、それに伴うリスクは利用者が負担します。',
      ],
    ),
    MSXAgreementSection(
      title: '6. 知的財産権',
      content: <String>[
        '6.1 MSX のスマートコントラクトコード、ブランドロゴおよび関連ドキュメントは、著作権法および商標法により保護されており、書面による許可なく商業目的で使用することはできません。',
        '6.2 利用者は、オープンソースコードに自由にアクセス、フォーク、改変することができますが、関連するオープンソースライセンス（MIT、GPL 等）の条件を遵守する必要があります。',
      ],
    ),
    MSXAgreementSection(
      title: '7. 規約の変更および利用終了',
      content: <String>[
        '7.1 MSX は、本規約をいつでも変更する権利を留保します。変更後の規約は、プラットフォーム上の告知または GitHub リポジトリを通じて公開され、継続利用は改定後の規約への同意とみなされます。',
        '7.2 利用者はいつでも本プラットフォームの利用を中止できますが、ブロックチェーン上で実行済みの取引は取り消すことができません。',
      ],
    ),
    MSXAgreementSection(
      title: '8. 準拠法および紛争解決',
      content: <String>[
        '8.1 本規約は、英領ヴァージン諸島の法律に準拠し、抵触法の規定は適用されません。',
        '8.2 紛争が生じた場合、まず誠意をもって協議により解決を図るものとし、協議が不調に終わった場合は、英領ヴァージン諸島の仲裁機関または裁判所に付託することに双方が同意します。',
      ],
    ),
    MSXAgreementSection(
      title: '9. その他',
      content: <String>[
        '9.1 本規約のいずれかの条項が無効と判断された場合でも、他の条項の有効性には影響しません。',
        '9.2 本規約に明示的に付与されていない権利は、すべて MSX に留保されます。',
      ],
    ),
  ],
  'ko': <MSXAgreementSection>[
    MSXAgreementSection(
      isMainTitle: true,
      mainTitle: 'MSX 서비스 이용약관',
      updateTime: '최종 업데이트: 2026년 10월 27일',
    ),
    MSXAgreementSection(
      title: '1. 약관 동의 및 법인 정보 공개',
      content: <String>[
        '1.1 약관 동의: MSX 프로토콜(이하 “플랫폼”)에 접근하거나 이를 이용함으로써, 귀하는 본 서비스 이용약관(이하 “약관”)을 읽고 이해하였으며 이에 구속되는 것에 동의함을 인정합니다.',
        '1.2 법인 정보 공개: 본 플랫폼의 실제 서비스 제공자는 MSX Fintech Holding limited(MSX)이며, 플랫폼의 개발, 운영, 유지보수, 사용자 지원 및 모든 관련 서비스를 담당합니다.',
      ],
    ),
    MSXAgreementSection(
      title: '2. 서비스 설명',
      content: <String>[
        'MSX는 계정 로그인, 신원 확인, 지갑 잔액, 거래 및 출금을 포함한 계정 기반 디지털 자산 서비스를 제공합니다. 귀하는 다음 사항을 이해하고 이에 동의합니다:',
        '• 계정 서비스: 주문, 잔액, 입금 및 출금은 계정 서비스로 처리됩니다. 이는 사용자가 자체 보관 지갑으로 직접 시작하는 온체인 전송과 별개입니다;',
        '• 신원 확인: 서비스에 필요할 때 서류를 제출하면 MSX가 확인을 완료합니다;',
        '• 기술 위험: 온체인 기능이 제공되는 경우 해당 기능에는 아직 발견되지 않은 취약점이 있을 수 있습니다. 그 기능을 사용하면 관련 위험을 스스로 부담합니다.',
      ],
    ),
    MSXAgreementSection(
      title: '3. 사용자 자격 및 제한 지역',
      content: <String>[
        '플랫폼에 접근하거나 이용함에 있어, 귀하는 다음 조건을 충족하고 준법 선언을 제공해야 합니다:',
        '3.1 법정 연령: 귀하는 거주 관할 지역에서 요구되는 법적 성년 연령(일반적으로 만 18세 이상)에 도달해야 합니다.',
        '3.2 제한 지역: 본 플랫폼은 다음 국가 또는 지역의 거주자, 시민 또는 해당 지역에서 설립된 법인에 서비스를 제공하지 않습니다:',
        '• 미국;',
        '• 캐나다;',
        '• 중국 홍콩;',
        '• 제재 대상 지역: 유엔, 미국 재무부 해외자산통제국(OFAC) 또는 기타 관련 국제기구의 제재 목록에 포함된 모든 국가 또는 지역(북한, 이란, 시리아, 쿠바 및 크림반도를 포함하되 이에 한정되지 않음).',
        '3.3 준법 의무: 귀하는 상기 제한 지역의 개인 또는 법인을 대리하여 플랫폼을 이용하지 않음을 진술 및 보증하며, VPN, 프록시 서버 또는 기타 기술적 수단을 통해 지역 제한을 우회하지 않을 것을 약속합니다.',
      ],
    ),
    MSXAgreementSection(
      title: '4. 사용자 책임',
      content: <String>[
        '4.1 자산 보안: 지갑 개인 키, 니모닉 문구 및 기타 인증 정보의 보안 유지는 전적으로 사용자 본인의 책임입니다. 개인 키의 유출, 분실 또는 도난으로 인한 자산 손실에 대해 MSX는 책임을 지지 않습니다.',
        '4.2 준법 의무: 귀하는 세무 신고 및 자본 통제 정책을 포함하되 이에 국한되지 않는, 귀하의 국가 또는 지역의 관련 법률 및 규정을 준수해야 합니다.',
        '4.3 금지 행위: 귀하는 플랫폼에서 다음 행위를 해서는 안 됩니다:',
        '• 프로토콜 스마트 컨트랙트의 정상적인 작동을 방해하는 행위;',
        '• 취약점을 악용한 차익 거래, 공격 또는 사기 행위;',
        '• 악성 코드 유포 또는 사이버 범죄 행위.',
      ],
    ),
    MSXAgreementSection(
      title: '5. 면책 조항',
      content: <String>[
        '5.1 “현 상태 제공”: MSX 프로토콜 및 관련 서비스는 “있는 그대로” 제공되며, 적합성, 보안성 또는 지속성을 포함한 어떠한 명시적 또는 묵시적 보증도 제공되지 않습니다.',
        '5.2 책임 제한: 다음 사유로 발생한 손실에 대해 MSX 및 그 개발자/기여자는 책임을 지지 않습니다:',
        '• 스마트 컨트랙트 취약점 또는 블록체인 네트워크 장애;',
        '• 시장 가격 변동 또는 거래 판단 오류;',
        '• 정부 규제 조치 또는 법률 및 규정의 변경.',
        '5.3 제3자 위험: 플랫폼은 오라클, 크로스체인 브리지 등 제3자 서비스를 통합할 수 있으며, 해당 서비스와 관련된 위험은 사용자에게 귀속됩니다.',
      ],
    ),
    MSXAgreementSection(
      title: '6. 지식재산권',
      content: <String>[
        '6.1 MSX의 스마트 컨트랙트 코드, 브랜드 로고 및 문서는 저작권 및 상표법의 보호를 받으며, 서면 허가 없이 상업적 목적으로 사용할 수 없습니다.',
        '6.2 사용자는 오픈소스 코드에 자유롭게 접근, 포크 또는 수정할 수 있으나, 관련 오픈소스 라이선스(MIT, GPL 등)의 조건을 준수해야 합니다.',
      ],
    ),
    MSXAgreementSection(
      title: '7. 약관 변경 및 종료',
      content: <String>[
        '7.1 MSX는 언제든지 본 약관을 수정할 권리를 보유합니다. 수정된 약관은 플랫폼 공지 또는 GitHub 저장소를 통해 게시되며, 서비스의 계속적인 이용은 수정된 약관에 대한 동의로 간주됩니다.',
        '7.2 사용자는 언제든지 플랫폼 이용을 중단할 수 있으나, 이미 온체인에서 실행된 거래는 취소할 수 없습니다.',
      ],
    ),
    MSXAgreementSection(
      title: '8. 준거법 및 분쟁 해결',
      content: <String>[
        '8.1 본 약관은 법률 충돌 규정을 제외하고 영국령 버진아일랜드(BVI) 법률의 적용을 받습니다.',
        '8.2 분쟁이 발생할 경우, 우선적으로 협의를 통해 원만히 해결하며, 협의가 실패할 경우 양 당사자는 영국령 버진아일랜드의 중재 기관 또는 법원에 분쟁을 제출하는 데 동의합니다.',
      ],
    ),
    MSXAgreementSection(
      title: '9. 기타',
      content: <String>[
        '9.1 본 약관의 일부 조항이 무효로 판단되더라도, 나머지 조항의 유효성에는 영향을 미치지 않습니다.',
        '9.2 본 약관에 명시적으로 부여되지 않은 권리는 모두 MSX에 유보됩니다.',
      ],
    ),
  ],
  'ru': <MSXAgreementSection>[
    MSXAgreementSection(
      isMainTitle: true,
      mainTitle: 'Условия обслуживания MSX',
      updateTime: 'Последнее обновление: 27 октября 2026 г.',
    ),
    MSXAgreementSection(
      title: '1. Принятие условий и раскрытие информации о юридическом лице',
      content: <String>[
        '1.1 Принятие условий: Получая доступ к протоколу MSX (далее — «Платформа») или используя его, вы подтверждаете, что прочитали, поняли и согласились соблюдать настоящие Условия обслуживания (далее — «Условия»).',
        '1.2 Раскрытие информации о юридическом лице: Фактическим поставщиком услуг Платформы является MSX Fintech Holding limited (MSX), которая отвечает за разработку, эксплуатацию, обслуживание, поддержку пользователей и все связанные услуги Платформы.',
      ],
    ),
    MSXAgreementSection(
      title: '2. Описание сервиса',
      content: <String>[
        'MSX предоставляет услуги цифровых активов на основе аккаунта, включая вход, проверку личности, баланс кошелька, торговлю и вывод. Вы понимаете и соглашаетесь, что:',
        '• Услуги аккаунта: заявки, баланс, пополнение и вывод обрабатываются как услуги аккаунта. Это отдельно от перевода, который вы сами начинаете из кошелька самохранения;',
        '• Проверка личности: когда услуга этого требует, вы отправляете документы, чтобы MSX завершила проверку;',
        '• Технические риски: если предлагается функция в блокчейне, в ней могут оставаться необнаруженные уязвимости. Используя эту функцию, вы принимаете связанные риски.',
      ],
    ),
    MSXAgreementSection(
      title: '3. Требования к пользователям и ограниченные юрисдикции',
      content: <String>[
        'Получая доступ к Платформе или используя ее, вы должны соответствовать следующим требованиям и предоставить заявление о соблюдении норм:',
        '3.1 Совершеннолетие: Вы достигли возраста совершеннолетия, установленного в вашей юрисдикции (как правило, 18 лет или старше).',
        '3.2 Ограниченные юрисдикции: Платформа не предоставляет услуги резидентам, гражданам или юридическим лицам, зарегистрированным в следующих странах или регионах:',
        '• Соединенные Штаты Америки;',
        '• Канада;',
        '• Гонконг, Китай;',
        '• Санкционированные регионы: Любые страны или регионы, включенные в санкционные списки ООН, Управления по контролю за иностранными активами Минфина США (OFAC) или других международных организаций (включая, но не ограничиваясь, Северной Кореей, Ираном, Сирией, Кубой и Крымским регионом).',
        '3.3 Обязательства по соблюдению норм: Вы заявляете и гарантируете, что не используете Платформу от имени лиц или организаций из указанных ограниченных регионов и обязуетесь не обходить географические ограничения Платформы с помощью VPN, прокси-серверов или иных технических средств.',
      ],
    ),
    MSXAgreementSection(
      title: '4. Обязанности пользователя',
      content: <String>[
        '4.1 Безопасность активов: Вы несете полную ответственность за сохранность своих закрытых ключей, сид-фраз и другой аутентификационной информации. MSX не несет ответственности за утрату активов в результате утечки, потери или кражи закрытых ключей.',
        '4.2 Соблюдение законодательства: Вы обязаны обеспечивать соответствие своей торговой деятельности законодательству вашей страны или региона, включая, но не ограничиваясь, налоговыми обязательствами и валютным контролем.',
        '4.3 Запрещенные действия: Вы не должны осуществлять на Платформе следующие действия:',
        '• Нарушение нормальной работы смарт-контрактов протокола;',
        '• Эксплуатация уязвимостей для арбитража, атак или мошенничества;',
        '• Распространение вредоносного кода или совершение киберпреступлений.',
      ],
    ),
    MSXAgreementSection(
      title: '5. Отказ от ответственности',
      content: <String>[
        '5.1 Предоставление «как есть»: Протокол MSX и связанные с ним услуги предоставляются «как есть» без каких-либо явных или подразумеваемых гарантий, включая, но не ограничиваясь, пригодностью, безопасностью или непрерывностью.',
        '5.2 Ограничение ответственности: MSX и его разработчики/участники не несут ответственности за убытки, возникшие вследствие:',
        '• Уязвимостей смарт-контрактов или сбоев блокчейн-сети;',
        '• Колебаний рыночных цен или ошибок торговых решений;',
        '• Регуляторных действий государственных органов или изменений законодательства.',
        '5.3 Риски третьих сторон: Платформа может интегрировать сторонние сервисы (например, оракулы, кроссчейн-мосты), риски которых несет пользователь.',
      ],
    ),
    MSXAgreementSection(
      title: '6. Интеллектуальная собственность',
      content: <String>[
        '6.1 Код смарт-контрактов, логотипы бренда и документация MSX защищены авторским правом и законодательством о товарных знаках и не могут использоваться в коммерческих целях без письменного разрешения.',
        '6.2 Пользователи вправе свободно получать доступ, форкать или модифицировать открытый исходный код при условии соблюдения соответствующих лицензий с открытым исходным кодом (например, MIT, GPL).',
      ],
    ),
    MSXAgreementSection(
      title: '7. Изменение условий и прекращение использования',
      content: <String>[
        '7.1 MSX оставляет за собой право в любое время изменять настоящие Условия. Обновленные Условия публикуются через объявления Платформы или репозиторий GitHub. Продолжение использования сервиса означает принятие обновленных Условий.',
        '7.2 Пользователи могут прекратить использование Платформы в любое время, однако все транзакции, выполненные в блокчейне, являются необратимыми.',
      ],
    ),
    MSXAgreementSection(
      title: '8. Применимое право и разрешение споров',
      content: <String>[
        '8.1 Настоящие Условия регулируются законодательством Британских Виргинских островов, за исключением норм коллизионного права.',
        '8.2 Все споры подлежат приоритетному урегулированию путем переговоров; в случае неудачи стороны соглашаются передать спор в арбитражные органы или суды Британских Виргинских островов.',
      ],
    ),
    MSXAgreementSection(
      title: '9. Прочие положения',
      content: <String>[
        '9.1 Признание недействительным любого положения настоящих Условий не влияет на действительность остальных положений.',
        '9.2 Права, прямо не предоставленные настоящими Условиями, сохраняются за MSX.',
      ],
    ),
  ],
  'es': <MSXAgreementSection>[
    MSXAgreementSection(
      isMainTitle: true,
      mainTitle: 'Términos de Servicio de MSX',
      updateTime: 'Última actualización: 27 de octubre de 2026',
    ),
    MSXAgreementSection(
      title: '1. Aceptación de los Términos y Divulgación de la Entidad',
      content: <String>[
        '1.1 Aceptación de los Términos: Al acceder o utilizar el Protocolo MSX (en adelante, la “Plataforma”), usted reconoce que ha leído, comprendido y aceptado quedar sujeto a estos Términos de Servicio (en adelante, los “Términos”).',
        '1.2 Divulgación de la entidad: MSX Fintech Holding limited (MSX) es el proveedor de servicios real de la Plataforma y es responsable del desarrollo, operación, mantenimiento, soporte al usuario y todos los servicios relacionados de la Plataforma.',
      ],
    ),
    MSXAgreementSection(
      title: '2. Descripción del Servicio',
      content: <String>[
        'MSX presta servicios de activos digitales basados en una cuenta, incluido el acceso, la verificación de identidad, los saldos, el trading y los retiros. Usted comprende y acepta que:',
        '• Servicios de cuenta: las órdenes, los saldos, los depósitos y los retiros se procesan como parte de la cuenta. Esto es distinto de una transferencia que usted inicie por su cuenta con una billetera de autocustodia;',
        '• Verificación de identidad: cuando el servicio lo exige, usted envía documentos de identidad para que MSX complete la verificación;',
        '• Riesgos técnicos: si se ofrece una función on-chain, esa función aún puede contener vulnerabilidades no descubiertas. Al usarla, usted acepta los riesgos asociados.',
      ],
    ),
    MSXAgreementSection(
      title: '3. Elegibilidad del Usuario y Jurisdicciones Restringidas',
      content: <String>[
        'Al acceder o utilizar la Plataforma, debe cumplir con las siguientes condiciones y proporcionar una declaración de cumplimiento:',
        '3.1 Edad legal: Usted ha alcanzado la mayoría de edad legal exigida por su jurisdicción (normalmente 18 años o más).',
        '3.2 Jurisdicciones restringidas: La Plataforma no presta servicios a residentes, ciudadanos ni entidades legales constituidas en los siguientes países o regiones:',
        '• Estados Unidos;',
        '• Canadá;',
        '• Hong Kong, China;',
        '• Regiones sancionadas: Cualquier país o región incluida en listas de sanciones mantenidas por las Naciones Unidas, la Oficina de Control de Activos Extranjeros del Departamento del Tesoro de EE. UU. (OFAC) u otras organizaciones internacionales relevantes (incluyendo, entre otros, Corea del Norte, Irán, Siria, Cuba y la región de Crimea).',
        '3.3 Obligaciones de cumplimiento: Usted declara y garantiza que no utiliza la Plataforma en nombre de ninguna persona o entidad de las regiones restringidas mencionadas y se compromete a no eludir las restricciones geográficas de la Plataforma mediante el uso de VPN, servidores proxy u otros medios técnicos.',
      ],
    ),
    MSXAgreementSection(
      title: '4. Responsabilidades del Usuario',
      content: <String>[
        '4.1 Seguridad de los activos: Usted es el único responsable de mantener la confidencialidad de las claves privadas de su billetera, frases mnemotécnicas y otra información de autenticación. MSX no será responsable de ninguna pérdida de activos causada por la divulgación, pérdida o robo de claves privadas.',
        '4.2 Obligaciones de cumplimiento: Debe asegurarse de que sus actividades comerciales cumplan con las leyes y regulaciones de su país o región, incluidas, entre otras, las obligaciones fiscales y las políticas de control de capital.',
        '4.3 Actividades prohibidas: Usted no debe realizar las siguientes actividades en la Plataforma:',
        '• Interferir con el funcionamiento normal de los contratos inteligentes del protocolo;',
        '• Explotar vulnerabilidades para arbitraje, ataques o fraude;',
        '• Difundir código malicioso o cometer delitos cibernéticos.',
      ],
    ),
    MSXAgreementSection(
      title: '5. Exención de Responsabilidad',
      content: <String>[
        '5.1 Prestación “tal cual”: El protocolo MSX y los servicios relacionados se proporcionan “tal cual”, sin garantías expresas o implícitas de ningún tipo (incluidas, entre otras, garantías de idoneidad, seguridad o continuidad).',
        '5.2 Limitación de responsabilidad: MSX y sus desarrolladores/colaboradores no serán responsables de pérdidas causadas por:',
        '• Vulnerabilidades de contratos inteligentes o fallos de la red blockchain;',
        '• Fluctuaciones de precios del mercado o errores en las decisiones de negociación;',
        '• Acciones regulatorias gubernamentales o cambios en las leyes y regulaciones.',
        '5.3 Riesgos de terceros: La Plataforma puede integrar servicios de terceros (por ejemplo, oráculos, puentes entre cadenas). Los riesgos asociados a dichos servicios recaen en el usuario.',
      ],
    ),
    MSXAgreementSection(
      title: '6. Propiedad Intelectual',
      content: <String>[
        '6.1 El código de los contratos inteligentes, los logotipos de marca y la documentación de MSX están protegidos por leyes de derechos de autor y marcas registradas y no pueden utilizarse con fines comerciales sin autorización escrita.',
        '6.2 Los usuarios pueden acceder, bifurcar o modificar libremente el código de código abierto, siempre que cumplan con los términos de las licencias de código abierto correspondientes (por ejemplo, MIT, GPL).',
      ],
    ),
    MSXAgreementSection(
      title: '7. Modificación y Terminación',
      content: <String>[
        '7.1 MSX se reserva el derecho de modificar estos Términos en cualquier momento. Los Términos actualizados se publicarán a través de anuncios de la Plataforma o del repositorio de GitHub. El uso continuado del servicio constituye la aceptación de los Términos revisados.',
        '7.2 Los usuarios pueden dejar de utilizar la Plataforma en cualquier momento; sin embargo, las transacciones ejecutadas en la cadena son irreversibles.',
      ],
    ),
    MSXAgreementSection(
      title: '8. Ley Aplicable y Resolución de Disputas',
      content: <String>[
        '8.1 Estos Términos se rigen por las leyes de las Islas Vírgenes Británicas, excluyendo sus normas sobre conflicto de leyes.',
        '8.2 Cualquier disputa se resolverá prioritariamente mediante negociación amistosa; si esta fracasa, ambas partes acuerdan someter la disputa a instituciones arbitrales o tribunales de las Islas Vírgenes Británicas.',
      ],
    ),
    MSXAgreementSection(
      title: '9. Disposiciones Misceláneas',
      content: <String>[
        '9.1 La invalidez de cualquier disposición de estos Términos no afectará la validez de las disposiciones restantes.',
        '9.2 Los derechos no otorgados expresamente en estos Términos quedan reservados por MSX.',
      ],
    ),
  ],
  'pt': <MSXAgreementSection>[
    MSXAgreementSection(
      isMainTitle: true,
      mainTitle: 'Termos de Serviço da MSX',
      updateTime: 'Última atualização: 27 de outubro de 2026',
    ),
    MSXAgreementSection(
      title: '1. Aceitação dos Termos e Divulgação da Entidade',
      content: <String>[
        '1.1 Aceitação dos Termos: Ao acessar ou utilizar o Protocolo MSX (doravante denominado “Plataforma”), você reconhece que leu, compreendeu e concordou em ficar vinculado a estes Termos de Serviço (doravante denominados “Termos”).',
        '1.2 Divulgação da entidade: A MSX Fintech Holding limited (MSX) é a prestadora de serviços real da Plataforma, responsável pelo desenvolvimento, operação, manutenção, suporte ao usuário e todos os serviços relacionados da Plataforma.',
      ],
    ),
    MSXAgreementSection(
      title: '2. Descrição do Serviço',
      content: <String>[
        'A MSX fornece serviços de ativos digitais baseados em conta, incluindo acesso, verificação de identidade, saldos, negociação e saques. Você compreende e concorda que:',
        '• Serviços de conta: ordens, saldos, depósitos e saques são processados como parte da conta. Isso é separado de uma transferência que você inicie por conta própria com uma carteira de autocustódia;',
        '• Verificação de identidade: quando o serviço exigir, você envia documentos de identidade para que a MSX conclua a verificação;',
        '• Riscos técnicos: se um recurso on-chain for oferecido, ele ainda pode conter vulnerabilidades não descobertas. Ao usar esse recurso, você aceita os riscos associados.',
      ],
    ),
    MSXAgreementSection(
      title: '3. Elegibilidade do Usuário e Jurisdições Restritas',
      content: <String>[
        'Ao acessar ou utilizar a Plataforma, você deve atender às seguintes condições e fornecer uma declaração de conformidade:',
        '3.1 Idade legal: Você atingiu a idade legal exigida pela sua jurisdição (normalmente 18 anos ou mais).',
        '3.2 Jurisdições restritas: A Plataforma não fornece serviços a residentes, cidadãos ou entidades legais constituídas nos seguintes países ou regiões:',
        '• Estados Unidos;',
        '• Canadá;',
        '• Hong Kong, China;',
        '• Regiões sancionadas: Qualquer país ou região listada em listas de sanções mantidas pelas Nações Unidas, pelo Escritório de Controle de Ativos Estrangeiros do Departamento do Tesouro dos EUA (OFAC) ou por outras organizações internacionais relevantes (incluindo, mas não se limitando a, Coreia do Norte, Irã, Síria, Cuba e a região da Crimeia).',
        '3.3 Obrigações de conformidade: Você declara e garante que não está utilizando a Plataforma em nome de qualquer pessoa ou entidade das regiões restritas mencionadas e se compromete a não contornar as restrições geográficas da Plataforma por meio do uso de VPNs, servidores proxy ou outros meios técnicos.',
      ],
    ),
    MSXAgreementSection(
      title: '4. Responsabilidades do Usuário',
      content: <String>[
        '4.1 Segurança dos ativos: Você é o único responsável por manter a confidencialidade das chaves privadas da sua carteira, frases mnemônicas e outras informações de autenticação. A MSX não se responsabiliza por qualquer perda de ativos causada pela divulgação, perda ou roubo de chaves privadas.',
        '4.2 Obrigações de conformidade: Você deve garantir que suas atividades de negociação estejam em conformidade com as leis e regulamentos do seu país ou região, incluindo, entre outros, requisitos de declaração fiscal e políticas de controle de capital.',
        '4.3 Atividades proibidas: Você não deve se envolver nas seguintes atividades na Plataforma:',
        '• Interferir no funcionamento normal dos contratos inteligentes do protocolo;',
        '• Explorar vulnerabilidades para arbitragem, ataques ou fraude;',
        '• Disseminar código malicioso ou cometer crimes cibernéticos.',
      ],
    ),
    MSXAgreementSection(
      title: '5. Isenção de Responsabilidade',
      content: <String>[
        '5.1 Prestação “no estado em que se encontra”: O protocolo MSX e os serviços relacionados são fornecidos “no estado em que se encontram”, sem quaisquer garantias expressas ou implícitas (incluindo, entre outras, garantias de adequação, segurança ou continuidade).',
        '5.2 Limitação de responsabilidade: A MSX e seus desenvolvedores/colaboradores não se responsabilizam por perdas causadas por:',
        '• Vulnerabilidades de contratos inteligentes ou falhas da rede blockchain;',
        '• Flutuações de preços de mercado ou erros de decisão de negociação;',
        '• Ações regulatórias governamentais ou alterações nas leis e regulamentos.',
        '5.3 Riscos de terceiros: A Plataforma pode integrar serviços de terceiros (por exemplo, oráculos e pontes entre cadeias). Os riscos associados a tais serviços são de responsabilidade do usuário.',
      ],
    ),
    MSXAgreementSection(
      title: '6. Propriedade Intelectual',
      content: <String>[
        '6.1 O código dos contratos inteligentes, logotipos da marca e documentação da MSX são protegidos por leis de direitos autorais e marcas registradas e não podem ser utilizados para fins comerciais sem autorização por escrito.',
        '6.2 Os usuários são livres para acessar, bifurcar ou modificar o código de código aberto, desde que cumpram os termos das licenças de código aberto aplicáveis (por exemplo, MIT, GPL).',
      ],
    ),
    MSXAgreementSection(
      title: '7. Modificação e Rescisão',
      content: <String>[
        '7.1 A MSX reserva-se o direito de modificar estes Termos a qualquer momento. Os Termos atualizados serão publicados por meio de anúncios da Plataforma ou do repositório GitHub. O uso contínuo dos serviços constitui aceitação dos Termos revisados.',
        '7.2 Os usuários podem deixar de utilizar a Plataforma a qualquer momento; no entanto, as transações executadas na blockchain são irreversíveis.',
      ],
    ),
    MSXAgreementSection(
      title: '8. Lei Aplicável e Resolução de Conflitos',
      content: <String>[
        '8.1 Estes Termos são regidos pelas leis das Ilhas Virgens Britânicas, excluindo suas normas de conflito de leis.',
        '8.2 Quaisquer disputas deverão ser resolvidas prioritariamente por meio de negociação amigável; caso a negociação falhe, ambas as partes concordam em submeter a disputa a instituições arbitrais ou tribunais das Ilhas Virgens Britânicas.',
      ],
    ),
    MSXAgreementSection(
      title: '9. Disposições Gerais',
      content: <String>[
        '9.1 A invalidade de qualquer cláusula destes Termos não afeta a validade das demais cláusulas.',
        '9.2 Os direitos não expressamente concedidos nestes Termos são reservados pela MSX.',
      ],
    ),
  ],
};

/// 隐私条款各语言内容
const Map<String, List<MSXAgreementSection>> msxPrivacyProtectionData =
    <String, List<MSXAgreementSection>>{
  'zh': <MSXAgreementSection>[
    MSXAgreementSection(
      isMainTitle: true,
      mainTitle: 'MSX 隐私保护协议',
      updateTime: '最近更新时间 2026年10月27日',
      subTitle:
          'MSX 提供数字资产账户服务（以下简称“本协议”）。我们致力于保护用户隐私，并明确说明数据的处理方式。请仔细阅读以下内容。',
    ),
    MSXAgreementSection(
      title: '1. 接受条款与主体说明',
      content: <String>[
        '1.1 协议达成： 通过访问或使用 MSX 协议（以下简称“本平台”），您确认已阅读、理解并同意受本隐私协议及其关联的服务条款约束。 ',
        '1.2 本平台 MSX Fintech Holding limited(MSX) 为实际服务提供者，负责本平台的开发、运营、维护、用户支持及所有相关服务。',
      ],
    ),
    MSXAgreementSection(
      title: '2. 用户资格与受限司法管辖区',
      content: <String>[
        '鉴于不同司法管辖区对隐私保护及去中心化协议的监管要求存在差异，本平台实施以下访问限制：',
        '2.1 法定年龄： 您必须已达到所在地法律规定的法定成年年龄（通常为 18 周岁以上）。',
        '2.2 禁入区域声明： 本平台明确不对以下国家或地区的居民、公民或在该地设立的法律实体提供服务：',
        '美国 (United States)；',
        '加拿大 (Canada)；',
        '中国香港 (Hong Kong, China)；',
        '受制裁地区： 任何被联合国、美国财政部海外资产控制办公室（OFAC）、或相关国际组织列入制裁名单的国家或地区。',
        '2.3 合规义务： 您承诺不是代表上述受限地区的人员使用本平台，且不使用 VPN 等手段规避地理限制。',
      ],
    ),
    MSXAgreementSection(
      title: '3. 数据收集范围',
      content: <String>[
        '3.1 为提供账户服务而处理的信息',
        '为提供账户、安全、身份认证、钱包和客户支持服务，MSX 会处理：',
        '• 电子邮箱，用于识别账户并完成验证；',
        '• IP 地址和设备信息（包括设备标识）。这些信息用于保护账户，并在异常 IP 或新设备登录时通知您；',
        '• 您为完成身份认证而提交的证件，例如身份证、护照或驾照；',
        '• 用于钱包、交易和提现服务的账户余额与交易记录；',
        '• 诊断日志，仅在您于应用内确认后发送。账户和密钥字段会被打码，API 响应正文不会包含在内。其他日志内容仍可能包含敏感信息。日志会发送至 MSX，用于排查问题。',
        '3.2 链上公开数据',
        '区块链网络的固有特性导致以下数据默认公开且不可篡改：',
        '• 用户钱包地址及其链上交易哈希；',
        '• 通过智能合约执行的交易详情（如代币类型、数量、时间戳）；',
        '• 用户与 MSX 协议交互的链上操作记录。',
        '请注意：上述数据可被第三方区块链浏览器公开查询。',
      ],
    ),
    MSXAgreementSection(
      title: '4. 数据使用与共享',
      content: <String>[
        '4.1 数据使用目的',
        '第 3.1 节所述的账户、登录、身份认证、钱包和诊断日志信息，会用于提供相应服务并保护账户。我们也可能通过匿名化数据分析：',
        '• 优化协议性能与用户体验；',
        '• 监控智能合约安全性；',
        '• 生成全局统计信息（如总交易量、流动性池规模）。',
        '4.2 数据共享原则',
        '• 无第三方共享：MSX 不会向任何第三方出售、出租或共享用户数据；',
        '• 执法配合：若收到合法司法管辖机构的正式要求，我们可能在技术可行范围内协助解析链上公开数据。',
      ],
    ),
    MSXAgreementSection(
      title: '5. 用户权利与选择',
      content: <String>[
        '5.1 匿名性保护',
        '用户可通过以下方式增强隐私：',
        '• 使用匿名钱包地址（如新生成的地址）；',
        '• 借助隐私工具（如 VPN、Tor 浏览器）访问协议前端；',
        '• 避免在链上交易中关联个人身份信息。',
        '5.2 数据控制权',
        '第 3.1 节所列的账户信息会为提供服务而保存。链上记录无法由 MSX 删除或修改。账户信息的查阅或更正，请联系客户支持。',
        '• 数据访问、更正或删除请求；',
        '• 数据可携带权；',
        '• 限制或反对数据处理。',
      ],
    ),
    MSXAgreementSection(
      title: '6. 数据安全措施',
      content: <String>[
        '6.1 技术防护',
        '• 智能合约代码开源并经过第三方安全审计；',
        '• 前端界面部署 HTTPS 加密通信；',
        '• 定期更新依赖库以修复潜在漏洞。',
        '6.2 用户自主责任',
        '• 妥善保管私钥与助记词，避免通过社交工程或钓鱼攻击泄露；',
        '• 警惕伪装成 MSX 的恶意网站或应用程序。',
      ],
    ),
    MSXAgreementSection(
      title: '7. 用户责任',
      content: <String>[
        '7.1 资产安全：您需自行负责钱包私钥、助记词及其他身份验证信息的保密，MSX 对因私钥泄露、丢失或被盗导致的资产损失不承担责任。',
        '7.2 合规义务：您需确保交易行为符合所在国家/地区的法律法规，包括但不限于申报税务、遵守资本管制政策等。',
        '7.3 禁止行为：您不得通过本平台从事以下活动：',
        '• 干扰协议智能合约的正常运行；',
        '• 利用漏洞进行套利、攻击或欺诈；',
        '• 传播恶意代码或实施网络犯罪。',
      ],
    ),
    MSXAgreementSection(
      title: '8. 免责声明',
      content: <String>[
        '基于去中心化特性，MSX 无法：',
        '• 删除或修改已上链的交易数据；',
        '• 阻止第三方通过公开数据推断用户行为；',
        '• 控制用户通过集成服务（如钱包、跨链桥）泄露的个人信息。',
      ],
    ),
    MSXAgreementSection(
      title: '9. 儿童隐私保护',
      content: <String>[
        'MSX 不面向未满法定成年年龄（通常为18周岁）的用户提供服务。若发现未成年人使用本协议，请联系我们以移除相关链上数据（技术上可能不可行）。',
      ],
    ),
    MSXAgreementSection(
      title: '10. 国际数据传输',
      content: <String>[
        '区块链网络的全球性意味着链上数据可能存储于任何司法管辖区的节点中。MSX 不控制数据的物理存储位置。',
      ],
    ),
    MSXAgreementSection(
      title: '11. 协议更新',
      content: <String>[
        '我们可能修订本隐私协议以反映技术或法律变化，更新内容将通过以下方式通知：',
        '• 在网站发布；',
        '• 更新 GitHub 仓库的协议文档。',
        '继续使用本协议即视为接受修订条款。',
      ],
    ),
    MSXAgreementSection(
      title: '12. 其他',
      content: <String>[
        '• 本协议不构成法律建议，用户应自行评估隐私风险；',
        '• 建议咨询专业律师以确保符合适用司法管辖区的隐私法规（如 GDPR、CCPA 等）。',
      ],
    ),
  ],
  'zh_TW': <MSXAgreementSection>[
    MSXAgreementSection(
      isMainTitle: true,
      mainTitle: 'MSX 隱私保護協議',
      updateTime: '最後更新於 2026 年 10 月 27 日',
      subTitle:
          'MSX 提供數位資產帳戶服務（以下簡稱「本協議」）。我們致力於保護使用者隱私並明確說明數據處理方式。請仔細閱讀以下內容。',
    ),
    MSXAgreementSection(
      title: '1. 條款接受與實體披露',
      content: <String>[
        '1.1 條款接受：透過訪問或使用 MSX 協議（以下簡稱「本平台」），即表示您確認已閱讀、理解並同意受本隱私政策及其相關服務條款的約束。',
        '1.2 本平台 MSX Fintech Holding limited(MSX) 為實際服務提供者，負責本平台之開發、營運、維護、用戶支援及所有相關服務。',
      ],
    ),
    MSXAgreementSection(
      title: '2. 用戶資格與受限司法管轄區',
      content: <String>[
        '鑑於不同司法管轄區對隱私保護和去中心化協議的監管要求不同，本平台實施以下訪問限制：',
        '2.1 法定年齡：您必須達到您所屬司法管轄區要求的法定成年年齡（通常為 18 歲或以上）。',
        '2.2 受限司法管轄區：本平台明確不向以下國家或地區的居民、公民或在該地註冊的法人實體提供服務：',
        '• 美國；',
        '• 加拿大；',
        '• 中國香港；',
        '制裁地區：聯合國、美國財政部外國資產控制辦公室 (OFAC) 或其他相關國際組織維護的制裁名單上的任何國家或地區。',
        '2.3 合規義務：您聲明並保證您並非代表上述受限地區的任何個人或實體使用本平台，並承諾不透過使用 VPN 或其他技術手段規避地理限制。',
      ],
    ),
    MSXAgreementSection(
      title: '3. 數據收集範圍',
      content: <String>[
        '3.1 為提供帳戶服務而處理的資訊',
        '為提供帳戶、安全、身分認證、錢包和客戶支援服務，MSX 會處理：',
        '• 電子郵箱，用於識別帳戶並完成驗證；',
        '• IP 位址和裝置資訊（包括裝置識別碼）。這些資訊用於保護帳戶，並在異常 IP 或新裝置登入時通知您；',
        '• 您為完成身分認證而提交的證件，例如身分證、護照或駕照；',
        '• 用於錢包、交易和提現服務的帳戶餘額與交易紀錄；',
        '• 診斷日誌，僅在您於應用程式內確認後傳送。帳戶和金鑰欄位會被遮罩，API 回應正文不會包含在內。其他日誌內容仍可能包含敏感資訊。日誌會傳送至 MSX，用於排查問題。',
        '3.2 鏈上公共數據',
        '區塊鏈網絡的固有性質意味著以下數據在默認情況下是公開且不可篡改的：',
        '• 用戶錢包地址及其鏈上交易哈希；',
        '• 透過智能合約執行的交易詳情（如代幣類型、金額、時間戳）；',
        '• 用戶與 MSX 協議交互的鏈上操作記錄。',
        '註：上述數據可由第三方區塊鏈瀏覽器公開查詢。',
      ],
    ),
    MSXAgreementSection(
      title: '4. 數據使用與共享',
      content: <String>[
        '4.1 數據使用目的',
        '第 3.1 節所述的帳戶、登入、身分認證、錢包和診斷日誌資訊，會用於提供相應服務並保護帳戶。我們也可能分析匿名數據以：',
        '• 優化協議性能和用戶體驗；',
        '• 監控智能合約安全；',
        '• 生成全局統計數據（如總交易量、流動性池規模）。',
        '4.2 數據共享原則',
        '• 無第三方共享：MSX 不會向任何第三方出售、出租或共享用戶數據；',
        '• 執法配合：如果法律認可的司法機關提出正式請求，我們可能會在技術可行範圍內協助解析鏈上公共數據。',
      ],
    ),
    MSXAgreementSection(
      title: '5. 用戶權利與選擇',
      content: <String>[
        '5.1 匿名保護',
        '用戶可以透過以下方法增強隱私：',
        '• 使用匿名錢包地址（如新生成的地址）；',
        '• 使用隱私工具（如 VPN、Tor 瀏覽器）訪問協議前端；',
        '• 避免將個人身份信息與鏈上交易關聯。',
        '5.2 數據控制權',
        '第 3.1 節所列的帳戶資訊會為提供服務而保存。鏈上記錄無法由 MSX 刪除或修改。帳戶資訊的查閱或更正，請聯絡客戶支援。',
        '• 數據訪問、更正或刪除請求；',
        '• 數據可攜帶性；',
        '• 限制或反對數據處理。',
      ],
    ),
    MSXAgreementSection(
      title: '6. 數據安全措施',
      content: <String>[
        '6.1 技術保障',
        '• 智能合約代碼已開源並經過第三方安全審計；',
        '• 前端界面部署 HTTPS 加密通訊；',
        '• 定期更新依賴庫以修復潛在漏洞。',
        '6.2 用戶責任',
        '• 妥善保管私鑰和助記詞，防止透過社會工程學或網路釣魚攻擊洩露；',
        '• 警惕冒充 MSX 的惡意網站或應用程式。',
      ],
    ),
    MSXAgreementSection(
      title: '7. 用戶責任',
      content: <String>[
        '7.1 資產安全：您全權負責保持您的錢包私鑰、助記詞和其他身分驗證資訊的機密性。MSX 對因私鑰洩漏、丟失或被盜而導致的資產損失不承擔任何責任。',
        '7.2 合規義務：您必須確保您的交易活動符合您所在國家/地區的法律法規，包括但不限於稅務報告和資本管制政策。',
        '7.3 禁止行為：您不得在本平台上從事以下活動：',
        '• 干擾協議智能合約的正常運行；',
        '• 利用漏洞進行套利、攻擊或欺詐；',
        '• 傳播惡意代碼或實施網絡犯罪。',
      ],
    ),
    MSXAgreementSection(
      title: '8. 免責聲明',
      content: <String>[
        '由於 MSX 的去中心化性質，無法保證以下事項：',
        '• 刪除或修改鏈上交易數據；',
        '• 防止第三方透過公開數據推斷用戶行為；',
        '• 對透過集成服務（如錢包、跨鏈橋）洩露的個人信息進行控制。',
      ],
    ),
    MSXAgreementSection(
      title: '9. 未成年人隱私保護',
      content: <String>[
        'MSX 不向未達法定成年年齡（通常為 18 歲）的用戶提供服務。如果發現未成年人使用本協議，請聯繫我們以移除相關的鏈上數據（技術上可能無法實現）。',
      ],
    ),
    MSXAgreementSection(
      title: '10. 國際數據傳輸',
      content: <String>[
        '區塊鏈網絡的全球性質意味著鏈上數據可能存儲在任何司法管轄區的節點上。MSX 不控制數據的物理存儲位置。',
      ],
    ),
    MSXAgreementSection(
      title: '11. 協議更新',
      content: <String>[
        '我們可能會修訂本隱私協議以反映技術或法律變化。更新將透過以下方式通知：',
        '• 在網站上發布；',
        '• 更新 GitHub 倉庫中的協議文檔。',
        '繼續使用本協議即表示接受修訂後的條款。',
      ],
    ),
    MSXAgreementSection(
      title: '12. 其他',
      content: <String>[
        '• 本協議不構成法律建議，用戶應獨立評估隱私風險；',
        '• 建議諮詢專業律師以確保符合適用的隱私法規（如 GDPR、CCPA）。',
      ],
    ),
  ],
  'en': <MSXAgreementSection>[
    MSXAgreementSection(
      isMainTitle: true,
      mainTitle: 'MSX Privacy Protection Agreement',
      updateTime: 'Last updated on October 27, 2026',
      subTitle:
          'MSX provides digital-asset account services (hereinafter referred to as \'this agreement\'). We are committed to protecting user privacy and clearly stating how data is processed. Please carefully read the following content.',
    ),
    MSXAgreementSection(
      title: '1. Acceptance of Terms and Entity Disclosure',
      content: <String>[
        '1.1 Acceptance of Terms: By accessing or using the MSX Protocol (hereinafter referred to as "the Platform"), you acknowledge that you have read, understood, and agreed to be bound by this Privacy Policy and its associated Terms of Service.',
        '1.2 Entity Disclosure: MSX Fintech Holding limited (MSX) is the actual service provider of the Platform, responsible for the development, operation, maintenance, user support, and all related services of the Platform.',
      ],
    ),
    MSXAgreementSection(
      title: '2. User Eligibility and Restricted Jurisdictions',
      content: <String>[
        'In view of the varying regulatory requirements for privacy protection and decentralized protocols across different jurisdictions, the Platform implements the following access restrictions:',
        '2.1 Legal Age: You must have reached the legal age of majority required by your jurisdiction (typically 18 years of age or older).',
        '2.2 Restricted Jurisdictions: The Platform explicitly does not provide services to residents, citizens, or legal entities incorporated in the following countries or regions:',
        '• The United States;',
        '• Canada;',
        '• Hong Kong, China;',
        'Sanctioned Regions: Any country or region listed on sanctions lists maintained by the United Nations, the U.S. Department of the Treasury’s Office of Foreign Assets Control (OFAC), or other relevant international organizations.',
        '2.3 Compliance Obligations: You represent and warrant that you are not using the Platform on behalf of any person or entity from the aforementioned restricted regions, and you commit not to circumvent geographical restrictions through the use of VPNs or other technical means.',
      ],
    ),
    MSXAgreementSection(
      title: '3. Scope of Data Collection',
      content: <String>[
        '3.1 Information processed for account services',
        'To provide account, security, identity verification, wallet, and support services, MSX processes:',
        '• Email address, used to identify the account and complete verification;',
        '• IP address and device information, including device identifiers. These are used to protect the account and to notify you of a login from an unusual IP address or a new device;',
        '• Identity documents you submit for identity verification, such as an ID card, passport, or driver license;',
        '• Account balances and transaction records for wallet, trading, and withdrawal services;',
        '• Diagnostic logs, only after you confirm in the app. Account and key fields are redacted, and API response bodies are omitted. Other log content may still contain sensitive information. The logs are sent to MSX to troubleshoot the issue.',
        '3.2 On-Chain Public Data',
        'The inherent nature of blockchain networks means the following data is public and immutable by default:',
        '• User wallet addresses and their on-chain transaction hashes;',
        '• Transaction details executed through smart contracts (e.g., token type, amount, timestamp);',
        '• On-chain operation records of user interactions with the MSX protocol.',
        'Note: The above data can be publicly queried by third-party blockchain explorers.',
      ],
    ),
    MSXAgreementSection(
      title: '4. Data Usage and Sharing',
      content: <String>[
        '4.1 Purpose of Data Usage',
        'The account, login, identity verification, wallet, and diagnostic log information described in section 3.1 is processed to provide those services and to protect the account. We may also analyze anonymized data to:',
        '• Optimize protocol performance and user experience;',
        '• Monitor smart contract security;',
        '• Generate global statistics (e.g., total transaction volume, liquidity pool size).',
        '4.2 Data Sharing Principles',
        '• No third-party sharing: MSX will not sell, rent, or share user data with any third party;',
        '• Law enforcement cooperation: If formally requested by a legally recognized judicial authority, we may assist in parsing on-chain public data within technically feasible limits.',
      ],
    ),
    MSXAgreementSection(
      title: '5. User Rights and Choices',
      content: <String>[
        '5.1 Anonymity Protection',
        'Users can enhance privacy through the following methods:',
        '• Use anonymous wallet addresses (e.g., newly generated addresses);',
        '• Access the protocol front-end using privacy tools (e.g., VPN, Tor browser);',
        '• Avoid associating personal identity information with on-chain transactions.',
        '5.2 Data Control Rights',
        'The account information listed in section 3.1 is kept in order to provide the service. On-chain records cannot be deleted or changed by MSX. Contact customer support to ask about access to or correction of that account information.',
        '• Data access, correction, or deletion requests;',
        '• Data portability;',
        '• Restriction or objection to data processing.',
      ],
    ),
    MSXAgreementSection(
      title: '6. Data Security Measures',
      content: <String>[
        '6.1 Technical Safeguards',
        '• Smart contract code is open-source and has undergone third-party security audits;',
        '• Front-end interfaces deploy HTTPS encrypted communication;',
        '• Regular updates to dependency libraries to fix potential vulnerabilities.',
        '6.2 User Responsibilities',
        '• Safeguard private keys and mnemonic phrases to prevent leaks through social engineering or phishing attacks;',
        '• Be vigilant against malicious websites or applications impersonating MSX.',
      ],
    ),
    MSXAgreementSection(
      title: '7. User Responsibilities',
      content: <String>[
        '7.1 Asset Security: You are solely responsible for keeping your wallet private keys, mnemonic phrases, and other authentication information confidential. MSX is not liable for asset losses caused by the leakage, loss, or theft of private keys.',
        '7.2 Compliance Obligations: You must ensure that your trading activities comply with the laws and regulations of your country/region, including but not limited to tax reporting and capital control policies.',
        '7.3 Prohibited Activities: You must not engage in the following activities on this platform:',
        '• Disrupting the normal operation of the protocol\'s smart contracts;',
        '• Exploiting vulnerabilities for arbitrage, attacks, or fraud;',
        '• Spreading malicious code or committing cybercrimes.',
      ],
    ),
    MSXAgreementSection(
      title: '8. Disclaimer',
      content: <String>[
        'Due to the decentralized nature of MSX, the following cannot be guaranteed:',
        '• Deletion or modification of on-chain transaction data;',
        '• Prevention of third-party inference of user behavior through public data;',
        '• Control over personal information leaked through integrated services (e.g., wallets, cross-chain bridges).',
      ],
    ),
    MSXAgreementSection(
      title: '9. Children\'s Privacy Protection',
      content: <String>[
        'MSX does not provide services to users under the legal age of majority (typically 18 years old). If a minor is found using this protocol, please contact us to remove the relevant on-chain data (technically may not be feasible).',
      ],
    ),
    MSXAgreementSection(
      title: '10. International Data Transfers',
      content: <String>[
        'The global nature of blockchain networks means on-chain data may be stored on nodes in any jurisdiction. MSX does not control the physical storage location of data.',
      ],
    ),
    MSXAgreementSection(
      title: '11. Agreement Updates',
      content: <String>[
        'We may revise this privacy agreement to reflect technical or legal changes. Updates will be notified through the following methods:',
        '• Publishing on the website;',
        '• Updating the agreement documentation in the GitHub repository.',
        'Continued use of this protocol constitutes acceptance of the revised terms.',
      ],
    ),
    MSXAgreementSection(
      title: '12. Miscellaneous',
      content: <String>[
        '• This agreement does not constitute legal advice, and users should assess privacy risks independently;',
        '• It is recommended to consult a professional lawyer to ensure compliance with applicable privacy regulations (e.g., GDPR, CCPA).',
      ],
    ),
  ],
  'ja': <MSXAgreementSection>[
    MSXAgreementSection(
      isMainTitle: true,
      mainTitle: 'MSX プライバシー保護合意書',
      updateTime: '最終更新日：2026年10月27日',
      subTitle:
          'MSXはデジタル資産の口座サービスを提供します（以下、「本合意」といいます）。当社はユーザーのプライバシー保護に努め、データがどのように処理されるかを明確に規定します。以下の内容を注意深くお読みください。',
    ),
    MSXAgreementSection(
      title: '1. 規約への同意と主体の開示',
      content: <String>[
        '1.1 規約への同意：MSXプロトコル（以下、「本プラットフォーム」といいます）にアクセスまたは使用することにより、利用者は本プライバシーポリシーおよび関連する利用規約を読み、理解し、拘束されることに同意したものとみなされます。',
        '1.2 主体の開示：本プラットフォームの実際のサービス提供者は MSX Fintech Holding limited(MSX) であり、本プラットフォームの開発、運営、メンテナンス、ユーザーサポート、およびすべての関連サービスを担当します。',
      ],
    ),
    MSXAgreementSection(
      title: '2. ユーザー資格および制限地域',
      content: <String>[
        '管轄区域によってプライバシー保護および分散型プロトコルに関する規制要件が異なるため、本プラットフォームは以下のアクセス制限を実施します。',
        '2.1 法定年齢：利用者は、居住する管轄区域で定められた法定成人年齢（通常は18歳以上）に達している必要があります。',
        '2.2 制限地域：本プラットフォームは、以下の国または地域の居住者、市民、または設立された法人に対して明示的にサービスを提供しません。',
        '• 米国',
        '• カナダ',
        '• 中国香港',
        '制裁地域：国連、米国財務省外国資産管理局（OFAC）、またはその他の関連する国際機関が管理する制裁リストに記載されている国または地域。',
        '2.3 遵守義務：利用者は、上記の制限地域の個人または団体を代理して本プラットフォームを使用していないことを表明および保証し、VPNやその他の技術的手段を通じて地理的制限を回避しないことを約束します。',
      ],
    ),
    MSXAgreementSection(
      title: '3. データ収集の範囲',
      content: <String>[
        '3.1 口座サービスのために取り扱う情報',
        '口座、セキュリティ、本人確認、ウォレット、サポートを提供するため、MSX は次の情報を取り扱います。',
        '• メールアドレス。口座の識別と認証に使用します。',
        '• IP アドレスおよび端末情報（端末識別子を含みます）。口座の保護と、普段と異なる IP アドレスまたは新しい端末からのログイン通知に使用します。',
        '• 本人確認のために提出された証明書（身分証、パスポート、運転免許証など）。',
        '• ウォレット、取引、出金のための口座残高と取引記録。',
        '• 診断ログ。アプリ内で確認した場合にのみ送信されます。口座と鍵の項目はマスクされ、API レスポンス本文は含まれません。その他のログには機密情報が残る場合があります。ログは問題の調査のため MSX に送信されます。',
        '3.2 オンチェーンの公開データ',
        'ブロックチェーンネットワークの本来の性質上、以下のデータはデフォルトで公開され、不変です。',
        '• ユーザーのウォレットアドレスおよびそのオンチェーン取引ハッシュ',
        '• スマートコントラクトを通じて実行された取引の詳細（例：トークンの種類、金額、タイムスタンプ）',
        '• 利用者によるMSXプロトコルとの相互作用のオンチェーン操作記録',
        '注：上記のデータは、第三者のブロックチェーンエクスプローラーを通じて公開クエリが可能です。',
      ],
    ),
    MSXAgreementSection(
      title: '4. データの使用と共有',
      content: <String>[
        '4.1 データ使用の目的',
        '第3.1節に記載した口座、ログイン、本人確認、ウォレット、診断ログの情報は、それらのサービスを提供し、口座を保護するために取り扱います。当社は次の目的で匿名化されたデータを分析することがあります。',
        '• プロトコルのパフォーマンスとユーザーエクスペリエンスの最適化',
        '• スマートコントラクトのセキュリティ監視',
        '• グローバルな統計の生成（例：総取引量、流動性プールの規模）',
        '4.2 データ共有の原則',
        '• 第三者との共有なし：MSXはユーザーデータを第三者に販売、賃貸、または共有しません。',
        '• 法執行機関への協力：法的に認められた司法当局から正式な要請があった場合、技術的に可能な範囲でオンチェーン公開データの解析を支援することがあります。',
      ],
    ),
    MSXAgreementSection(
      title: '5. ユーザーの権利と選択肢',
      content: <String>[
        '5.1 匿名性の保護',
        '利用者は以下の方法を通じてプライバシーを強化できます。',
        '• 匿名ウォレットアドレス（例：新規に生成されたアドレス）の使用',
        '• プライバシーツール（例：VPN、Torブラウザ）を使用したプロトコルフロントエンドへのアクセス',
        '• 個人の識別情報とオンチェーン取引との関連付けの回避',
        '5.2 データ制御権',
        '第3.1節の口座情報は、サービス提供のために保管します。チェーン上の記録は MSX では削除または変更できません。口座情報の確認や訂正は、カスタマーサポートに連絡してください。',
        '• データのアクセス、訂正、または削除の要求',
        '• データポータビリティ',
        '• データ処理への制限または異議申し立て',
      ],
    ),
    MSXAgreementSection(
      title: '6. データセキュリティ対策',
      content: <String>[
        '6.1 技術的保護',
        '• スマートコントラクトのコードはオープンソースであり、第三者によるセキュリティ監査を受けています。',
        '• フロントエンドインターフェースはHTTPS暗号化通信を導入しています。',
        '• 潜在的な脆弱性を修正するため、依存ライブラリの定期的なアップデートを行っています。',
        '6.2 ユーザーの責任',
        '• ソーシャルエンジニアリングやフィッシング攻撃による漏洩を防ぐため、秘密鍵やニーモニックフレーズを安全に管理してください。',
        '• MSXになりすました悪質なウェブサイトやアプリケーションに警戒してください。',
      ],
    ),
    MSXAgreementSection(
      title: '7. ユーザーの責任',
      content: <String>[
        '7.1 資産の安全：利用者は、ウォレットの秘密鍵、ニーモニックフレーズ、およびその他の認証情報の機密性を維持することに対して単独で責任を負います。MSXは、秘密鍵の漏洩、紛失、または盗難によって生じた資産の損失について責任を負いません。',
        '7.2 遵守義務：利用者は、税務報告や資本規制ポリシーを含むがこれらに限定されない、居住する国/地域の法律および規制に取引活動が準拠していることを確認する必要があります。',
        '7.3 禁止行為：利用者は本プラットフォームで以下の行為を行ってはなりません。',
        '• プロトコルのスマートコントラクトの正常な動作を妨害すること',
        '• 脆弱性を利用した裁定取引、攻撃、または詐欺',
        '• 悪質なコードの拡散やサイバー犯罪の実行',
      ],
    ),
    MSXAgreementSection(
      title: '8. 免責事項',
      content: <String>[
        'MSXの分散型の性質上、以下の事項は保証されません。',
        '• オンチェーン取引データの削除または修正',
        '• 公開データを通じた第三者によるユーザー行動の推測の防止',
        '• 統合されたサービス（例：ウォレット、クロスチェーンブリッジ）を通じて漏洩した個人情報の制御',
      ],
    ),
    MSXAgreementSection(
      title: '9. 子供のプライバシー保護',
      content: <String>[
        'MSXは、法定成人年齢（通常は18歳）未満のユーザーにサービスを提供しません。未成年者が本プロトコルを使用していることが判明した場合は、関連するオンチェーンデータの削除について当社にご連絡ください（技術的に不可能な場合があります）。',
      ],
    ),
    MSXAgreementSection(
      title: '10. 国際的なデータ転送',
      content: <String>[
        'ブロックチェーンネットワークのグローバルな性質上、オンチェーンデータはあらゆる管轄区域のノードに保存される可能性があります。MSXはデータの物理的な保存場所を管理しません。',
      ],
    ),
    MSXAgreementSection(
      title: '11. 合意書の更新',
      content: <String>[
        '技術的または法的な変更を反映するために、本プライバシー合意書を改訂することがあります。更新は以下の方法で通知されます。',
        '• ウェブサイト上での公開',
        '• GitHubリポジトリ内の合意書ドキュメントの更新',
        '本プロトコルの継続的な使用は、改訂された規約への同意を構成します。',
      ],
    ),
    MSXAgreementSection(
      title: '12. その他',
      content: <String>[
        '• 本合意は法的助言を構成するものではなく、利用者はプライバシーリスクを独立して評価する必要があります。',
        '• 適用されるプライバシー規制（例：GDPR、CCPA）への準拠を確実にするために、専門の弁護士に相談することをお勧めします。',
      ],
    ),
  ],
  'ko': <MSXAgreementSection>[
    MSXAgreementSection(
      isMainTitle: true,
      mainTitle: 'MSX 개인정보 보호 협정',
      updateTime: '최종 업데이트: 2026년 10월 27일',
      subTitle:
          'MSX는 디지털 자산 계정 서비스를 제공합니다(이하 \'본 협정\'). 당사는 사용자 개인정보를 보호하고 데이터 처리 방식을 명확히 밝히기 위해 최선을 다하고 있습니다. 다음 내용을 주의 깊게 읽어주시기 바랍니다.',
    ),
    MSXAgreementSection(
      title: '1. 약관 동의 및 주체 공개',
      content: <String>[
        '1.1 약관 동의: MSX 프로토콜(이하 "플랫폼")에 접속하거나 이를 이용함으로써 귀하는 본 개인정보 처리방침 및 관련 서비스 약관을 읽고 이해했으며 이에 구속되는 데 동의함을 인정합니다.',
        '1.2 주체 공개: 본 플랫폼의 실제 서비스 제공자는 MSX Fintech Holding limited(MSX)이며, 플랫폼의 개발, 운영, 유지보수, 사용자 지원 및 모든 관련 서비스를 담당합니다.',
      ],
    ),
    MSXAgreementSection(
      title: '2. 사용자 자격 및 제한 관할 구역',
      content: <String>[
        '관할 구역마다 개인정보 보호 및 탈중앙화 프로토콜에 대한 규제 요구 사항이 다르므로 플랫폼은 다음과 같은 접속 제한을 시행합니다.',
        '2.1 법정 연령: 귀하는 해당 관할 구역에서 요구하는 법정 성년 연령(일반적으로 만 18세 이상)에 도달해야 합니다.',
        '2.2 제한 관할 구역: 플랫폼은 다음 국가 또는 지역의 거주자, 시민 또는 법인에 서비스를 제공하지 않음을 명시합니다.',
        '• 미국',
        '• 캐나다',
        '• 중국 홍콩',
        '제재 지역: 유엔, 미국 재무부 해외자산통제국(OFAC) 또는 기타 관련 국제기구에서 유지하는 제재 목록에 포함된 모든 국가 또는 지역.',
        '2.3 준수 의무: 귀하는 상기 제한 지역의 개인 또는 단체를 대신하여 플랫폼을 사용하지 않음을 진술하고 보증하며, VPN 또는 기타 기술적 수단을 통해 지리적 제한을 우회하지 않을 것을 약속합니다.',
      ],
    ),
    MSXAgreementSection(
      title: '3. 데이터 수집 범위',
      content: <String>[
        '3.1 계정 서비스를 위해 처리하는 정보',
        '계정, 보안, 신원 확인, 지갑 및 고객 지원을 제공하기 위해 MSX는 다음 정보를 처리합니다.',
        '• 이메일 주소. 계정을 식별하고 인증을 완료하는 데 사용합니다.',
        '• IP 주소와 기기 정보(기기 식별자 포함). 계정 보호와, 평소와 다른 IP 또는 새 기기 로그인 알림에 사용합니다.',
        '• 신원 확인을 위해 제출하는 서류(신분증, 여권 또는 운전면허증).',
        '• 지갑, 거래 및 출금 서비스를 위한 계정 잔액과 거래 기록.',
        '• 진단 로그. 앱에서 확인한 뒤에만 전송됩니다. 계정과 키 항목은 가려지고 API 응답 본문은 포함되지 않습니다. 다른 로그 내용에는 민감한 정보가 남아 있을 수 있습니다. 로그는 문제 조사를 위해 MSX로 전송됩니다.',
        '3.2 온체인 공개 데이터',
        '블록체인 네트워크의 본질적인 특성으로 인해 다음 데이터는 기본적으로 공개되며 변경할 수 없습니다.',
        '• 사용자 지갑 주소 및 온체인 거래 해시',
        '• 스마트 계약을 통해 실행된 거래 세부 정보(예: 토큰 유형, 수량, 타임스탬프)',
        '• 사용자와 MSX 프로토콜 간의 상호작용에 대한 온체인 운영 기록',
        '참고: 위의 데이터는 제3자 블록체인 탐색기를 통해 공개적으로 조회할 수 있습니다.',
      ],
    ),
    MSXAgreementSection(
      title: '4. 데이터 사용 및 공유',
      content: <String>[
        '4.1 데이터 사용 목적',
        '제3.1절의 계정, 로그인, 신원 확인, 지갑 및 진단 로그 정보는 해당 서비스를 제공하고 계정을 보호하기 위해 처리합니다. 또한 다음과 같은 목적으로 익명화된 데이터를 분석할 수 있습니다.',
        '• 프로토콜 성능 및 사용자 경험 최적화',
        '• 스마트 계약 보안 모니터링',
        '• 글로벌 통계 생성(예: 총 거래량, 유동성 풀 규모)',
        '4.2 데이터 공유 원칙',
        '• 제3자 공유 금지: MSX는 사용자 데이터를 제3자에게 판매, 대여 또는 공유하지 않습니다.',
        '• 법 집행 협조: 법적으로 인정된 사법 기관의 공식적인 요청이 있는 경우, 기술적으로 가능한 범위 내에서 온체인 공개 데이터 분석을 지원할 수 있습니다.',
      ],
    ),
    MSXAgreementSection(
      title: '5. 사용자의 권리 및 선택',
      content: <String>[
        '5.1 익명성 보호',
        '사용자는 다음과 같은 방법을 통해 프라이버시를 강화할 수 있습니다.',
        '• 익명 지갑 주소 사용(예: 새로 생성된 주소)',
        '• 프라이버시 도구(예: VPN, Tor 브라우저)를 사용하여 프로토콜 프런트엔드 접속',
        '• 개인 신원 정보와 온체인 거래의 결합 방지',
        '5.2 데이터 제어권',
        '제3.1절의 계정 정보는 서비스 제공을 위해 보관합니다. 온체인 기록은 MSX가 삭제하거나 수정할 수 없습니다. 계정 정보의 열람이나 정정은 고객 지원에 문의해 주세요.',
        '• 데이터 접속, 수정 또는 삭제 요청',
        '• 데이터 이동성',
        '• 데이터 처리 제한 또는 반대',
      ],
    ),
    MSXAgreementSection(
      title: '6. 데이터 보안 조치',
      content: <String>[
        '6.1 기술적 보호 조치',
        '• 스마트 계약 코드는 오픈 소스이며 제3자 보안 감사를 받았습니다.',
        '• 프런트엔드 인터페이스는 HTTPS 암호화 통신을 배포합니다.',
        '• 잠재적인 취약점을 수정하기 위해 종속성 라이브러리를 정기적으로 업데이트합니다.',
        '6.2 사용자 책임',
        '• 사회 공학적 공격이나 피싱 공격을 통한 유출을 방지하기 위해 개인 키와 니모닉 문구를 안전하게 보관하십시오.',
        '• MSX를 사칭하는 악성 웹사이트나 애플리케이션에 주의하십시오.',
      ],
    ),
    MSXAgreementSection(
      title: '7. 사용자 책임',
      content: <String>[
        '7.1 자산 보안: 귀하는 지갑 개인 키, 니모닉 문구 및 기타 인증 정보의 기밀을 유지할 전적인 책임이 있습니다. MSX는 개인 키의 유출, 분실 또는 도난으로 인한 자산 손실에 대해 책임을 지지 않습니다.',
        '7.2 준수 의무: 귀하는 세금 보고 및 자본 통제 정책을 포함하되 이에 국한되지 않는 해당 국가/지역의 법률 및 규정을 거래 활동이 준수하도록 해야 합니다.',
        '7.3 금지 행위: 귀하는 이 플랫폼에서 다음과 같은 행위를 해서는 안 됩니다.',
        '• 프로토콜 스마트 계약의 정상적인 운영 방해',
        '• 취약점을 이용한 차익 거래, 공격 또는 사기',
        '• 악성 코드 유포 또는 사이버 범죄 저지',
      ],
    ),
    MSXAgreementSection(
      title: '8. 면책 조항',
      content: <String>[
        'MSX의 탈중앙화 특성으로 인해 다음 사항은 보장될 수 없습니다.',
        '• 온체인 거래 데이터의 삭제 또는 수정',
        '• 공개 데이터를 통한 제3자의 사용자 행동 추론 방지',
        '• 통합 서비스(예: 지갑, 크로스체인 브릿지)를 통해 유출된 개인 정보에 대한 통제',
      ],
    ),
    MSXAgreementSection(
      title: '9. 아동 개인정보 보호',
      content: <String>[
        'MSX는 법정 성년(일반적으로 만 18세) 미만의 사용자에게 서비스를 제공하지 않습니다. 미성년자가 이 프로토콜을 사용하는 것이 발견되면 당사에 연락하여 관련 온체인 데이터를 삭제하십시오(기술적으로 불가능할 수 있음).',
      ],
    ),
    MSXAgreementSection(
      title: '10. 국제 데이터 전송',
      content: <String>[
        '블록체인 네트워크의 글로벌 특성상 온체인 데이터는 모든 관할 구역의 노드에 저장될 수 있습니다. MSX는 데이터의 물리적 저장 위치를 제어하지 않습니다.',
      ],
    ),
    MSXAgreementSection(
      title: '11. 협정 업데이트',
      content: <String>[
        '기술적 또는 법적 변화를 반영하기 위해 본 개인정보 보호 협정을 개정할 수 있습니다. 업데이트는 다음 방법을 통해 통지됩니다.',
        '• 웹사이트 게시',
        '• GitHub 저장소의 협정 문서 업데이트',
        '이 프로토콜을 계속 사용하면 개정된 약관에 동의하는 것으로 간주됩니다.',
      ],
    ),
    MSXAgreementSection(
      title: '12. 기타',
      content: <String>[
        '• 본 협정은 법률적 조언이 아니며 사용자는 개인정보 위험을 독립적으로 평가해야 합니다.',
        '• 해당 개인정보 보호 규정(예: GDPR, CCPA)을 준수하기 위해 전문 변호사와 상담하는 것이 권장됩니다.',
      ],
    ),
  ],
  'ru': <MSXAgreementSection>[
    MSXAgreementSection(
      isMainTitle: true,
      mainTitle: 'Соглашение о защите конфиденциальности MSX',
      updateTime: 'Последнее обновление: 27 октября 2026 г.',
      subTitle:
          'MSX предоставляет услуги аккаунта для цифровых активов (далее «настоящее соглашение»). Мы стремимся защищать конфиденциальность пользователей и четко описываем, как обрабатываются данные. Пожалуйста, внимательно ознакомьтесь со следующим содержанием.',
    ),
    MSXAgreementSection(
      title: '1. Принятие условий и раскрытие информации о юридическом лице',
      content: <String>[
        '1.1 Принятие условий: Получая доступ к Протоколу MSX (далее именуемому «Платформа») или используя его, вы подтверждаете, что прочитали, поняли и соглашаетесь соблюдать настоящую Политику конфиденциальности и связанные с ней Условия обслуживания.',
        '1.2 Раскрытие информации о юридическом лице: Фактическим поставщиком услуг Платформы является MSX Fintech Holding limited (MSX), которая отвечает за разработку, эксплуатацию, обслуживание, поддержку пользователей и все связанные услуги Платформы.',
      ],
    ),
    MSXAgreementSection(
      title: '2. Право на использование и регионы с ограниченным доступом',
      content: <String>[
        'В связи с различными нормативными требованиями к защите конфиденциальности и децентрализованным протоколам в разных юрисдикциях, Платформа вводит следующие ограничения доступа:',
        '2.1 Совершеннолетие: Вы должны достичь возраста совершеннолетия, установленного законодательством вашей юрисдикции (обычно 18 лет и старше).',
        '2.2 Регионы с ограниченным доступом: Платформа явно не предоставляет услуги резидентам, гражданам или юридическим лицам, зарегистрированным в следующих странах или регионах:',
        '• Соединенные Штаты;',
        '• Канада;',
        '• Гонконг, Китай;',
        'Санкционные регионы: Любая страна или регион, включенные в санкционные списки, поддерживаемые Организацией Объединенных Наций, Управлением по контролю за иностранными активами Министерства финансов США (OFAC) или другими соответствующими международными организациями.',
        '2.3 Обязательства по соблюдению: Вы заявляете и гарантируете, что не используете Платформу от имени любого лица или организации из вышеупомянутых регионов с ограниченным доступом, и обязуетесь не обходить географические ограничения с помощью VPN или других технических средств.',
      ],
    ),
    MSXAgreementSection(
      title: '3. Объем сбора данных',
      content: <String>[
        '3.1 Информация, обрабатываемая для услуг аккаунта',
        'Для учетной записи, безопасности, проверки личности, кошелька и поддержки MSX обрабатывает:',
        '• Адрес электронной почты для идентификации аккаунта и проверки;',
        '• IP-адрес и сведения об устройстве, включая идентификаторы устройства. Они используются для защиты аккаунта и уведомлений о входе с необычного IP-адреса или нового устройства;',
        '• Документы, которые вы отправляете для проверки личности, например удостоверение личности, паспорт или водительские права;',
        '• Баланс аккаунта и записи операций для кошелька, торговли и вывода;',
        '• Диагностические журналы, только после подтверждения в приложении. Поля аккаунта и ключей маскируются, тела ответов API не включаются. В остальных записях журнала могут оставаться конфиденциальные сведения. Журналы отправляются в MSX для разбора проблемы.',
        '3.2 Публичные данные в блокчейне',
        'Неотъемлемая природа сетей блокчейн означает, что следующие данные являются общедоступными и неизменяемыми по умолчанию:',
        '• Адреса кошельков пользователей и их хеши транзакций в сети;',
        '• Детали транзакций, выполненных через смарт-контракты (например, тип токена, сумма, временная метка);',
        '• Записи операций в сети при взаимодействии пользователей с протоколом MSX.',
        'Примечание: Вышеуказанные данные могут быть публично запрошены через сторонние обозреватели блокчейна.',
      ],
    ),
    MSXAgreementSection(
      title: '4. Использование и передача данных',
      content: <String>[
        '4.1 Цель использования данных',
        'Сведения об аккаунте, входе, проверке личности, кошельке и диагностических журналах из раздела 3.1 обрабатываются для оказания этих услуг и защиты аккаунта. Мы также можем анализировать анонимизированные данные для:',
        '• Оптимизации производительности протокола и пользовательского опыта;',
        '• Мониторинга безопасности смарт-контрактов;',
        '• Создания глобальной статистики (например, общий объем транзакций, размер пула ликвидности).',
        '4.2 Принципы обмена данными',
        '• Отсутствие обмена с третьими лицами: MSX не будет продавать, сдавать в аренду или передавать пользовательские данные третьим лицам;',
        '• Сотрудничество с правоохранительными органами: По официальному запросу юридически признанного судебного органа мы можем оказать содействие в анализе публичных данных блокчейна в технически осуществимых пределах.',
      ],
    ),
    MSXAgreementSection(
      title: '5. Права и выбор пользователя',
      content: <String>[
        '5.1 Защита анонимности',
        'Пользователи могут повысить конфиденциальность следующими методами:',
        '• Использование анонимных адресов кошельков (например, новых адресов);',
        '• Доступ к интерфейсу протокола с использованием инструментов конфиденциальности (например, VPN, браузер Tor);',
        '• Избегание связи личной идентификационной информации с транзакциями в сети.',
        '5.2 Права на контроль данных',
        'Сведения аккаунта из раздела 3.1 хранятся для оказания услуги. Записи в блокчейне MSX удалить или изменить не может. По вопросам доступа к сведениям аккаунта или их исправления обратитесь в службу поддержки.',
        '• Запросы на доступ к данным, их исправление или удаление;',
        '• Переносимость данных;',
        '• Ограничение или возражение против обработки данных.',
      ],
    ),
    MSXAgreementSection(
      title: '6. Меры безопасности данных',
      content: <String>[
        '6.1 Технические меры защиты',
        '• Код смарт-контрактов открыт и прошел аудит безопасности третьей стороной;',
        '• Интерфейсы используют зашифрованное соединение HTTPS;',
        '• Регулярное обновление зависимых библиотек для устранения потенциальных уязвимостей.',
        '6.2 Обязанности пользователя',
        '• Защищайте приватные ключи и мнемонические фразы для предотвращения утечек через социальную инженерию или фишинговые атаки;',
        '• Будьте бдительны по отношению к вредоносным веб-сайтам или приложениям, выдающим себя за MSX.',
      ],
    ),
    MSXAgreementSection(
      title: '7. Обязанности пользователя',
      content: <String>[
        '7.1 Безопасность активов: Вы несете единоличную ответственность за сохранение конфиденциальности приватных ключей вашего кошелька, мнемонических фраз и другой информации для аутентификации. MSX не несет ответственности за потерю активов, вызванную утечкой, потерей или кражей приватных ключей.',
        '7.2 Обязательства по соблюдению законодательства: Вы должны гарантировать, что ваша торговая деятельность соответствует законам и правилам вашей страны/региона, включая, помимо прочего, налоговую отчетность и политику валютного контроля.',
        '7.3 Запрещенная деятельность: Вы не должны заниматься следующей деятельностью на этой платформе:',
        '• Нарушение нормальной работы смарт-контрактов протокола;',
        '• Использование уязвимостей для арбитража, атак или мошенничества;',
        '• Распространение вредоносного кода или совершение киберпреступлений.',
      ],
    ),
    MSXAgreementSection(
      title: '8. Отказ от ответственности',
      content: <String>[
        'Из-за децентрализованного характера MSX следующее не может быть гарантировано:',
        '• Удаление или изменение данных транзакций в сети;',
        '• Предотвращение вывода сторонними лицами поведения пользователей через публичные данные;',
        '• Контроль над личной информацией, утекшей через интегрированные сервисы (например, кошельки, кросс-чейн мосты).',
      ],
    ),
    MSXAgreementSection(
      title: '9. Защита конфиденциальности детей',
      content: <String>[
        'MSX не предоставляет услуги пользователям, не достигшим совершеннолетия (обычно 18 лет). Если будет обнаружено, что протокол использует несовершеннолетний, пожалуйста, свяжитесь с нами для удаления соответствующих данных из сети (технически это может быть неосуществимо).',
      ],
    ),
    MSXAgreementSection(
      title: '10. Международная передача данных',
      content: <String>[
        'Глобальный характер сетей блокчейн означает, что данные в сети могут храниться на узлах в любой юрисдикции. MSX не контролирует физическое место хранения данных.',
      ],
    ),
    MSXAgreementSection(
      title: '11. Обновления соглашения',
      content: <String>[
        'Мы можем пересматривать данное соглашение о конфиденциальности, чтобы отразить технические или юридические изменения. Об обновлениях будет сообщено следующими способами:',
        '• Публикация на веб-сайте;',
        '• Обновление документации соглашения в репозитории GitHub.',
        'Продолжение использования этого протокола означает согласие с пересмотренными условиями.',
      ],
    ),
    MSXAgreementSection(
      title: '12. Разное',
      content: <String>[
        '• Настоящее соглашение не является юридической консультацией, и пользователи должны самостоятельно оценивать риски конфиденциальности;',
        '• Рекомендуется проконсультироваться с профессиональным юристом для обеспечения соответствия применимым правилам конфиденциальности (например, GDPR, CCPA).',
      ],
    ),
  ],
  'es': <MSXAgreementSection>[
    MSXAgreementSection(
      isMainTitle: true,
      mainTitle: 'Acuerdo de Protección de Privacidad de MSX',
      updateTime: 'Última actualización el 27 de octubre de 2026',
      subTitle:
          'MSX presta servicios de cuenta para activos digitales (en adelante, \'este acuerdo\'). Nos comprometemos a proteger la privacidad del usuario y a establecer claramente cómo se tratan los datos. Lea atentamente el siguiente contenido.',
    ),
    MSXAgreementSection(
      title: '1. Aceptación de los Términos y Divulgación de la Entidad',
      content: <String>[
        '1.1 Aceptación de los Términos: Al acceder o utilizar el Protocolo MSX (en adelante, la "Plataforma"), usted reconoce que ha leído, comprendido y aceptado estar sujeto a esta Política de Privacidad y sus Términos de Servicio asociados.',
        '1.2 Divulgación de la Entidad: MSX Fintech Holding limited (MSX) es el proveedor de servicios real de la Plataforma y es responsable del desarrollo, operación, mantenimiento, soporte al usuario y todos los servicios relacionados de la Plataforma.',
      ],
    ),
    MSXAgreementSection(
      title: '2. Elegibilidad del Usuario y Jurisdicciones Restringidas',
      content: <String>[
        'En vista de los variados requisitos regulatorios para la protección de la privacidad y los protocolos descentralizados en diferentes jurisdicciones, la Plataforma implementa las siguientes restricciones de acceso:',
        '2.1 Edad Legal: Debe haber alcanzado la mayoría de edad legal requerida por su jurisdicción (generalmente 18 años o más).',
        '2.2 Jurisdicciones Restringidas: La Plataforma explícitamente no presta servicios a residentes, ciudadanos o entidades legales constituidas en los siguientes países o regiones:',
        '• Los Estados Unidos;',
        '• Canadá;',
        '• Hong Kong, China;',
        'Regiones Sancionadas: Cualquier país o región que figure en las listas de sanciones mantenidas por las Naciones Unidas, la Oficina de Control de Activos Extranjeros (OFAC) del Departamento del Tesoro de los EE. UU. u otras organizaciones internacionales pertinentes.',
        '2.3 Obligaciones de Cumplimiento: Usted declara y garantiza que no está utilizando la Plataforma en nombre de ninguna persona o entidad de las regiones restringidas mencionadas anteriormente, y se compromete a no eludir las restricciones geográficas mediante el uso de VPN u otros medios técnicos.',
      ],
    ),
    MSXAgreementSection(
      title: '3. Alcance de la Recopilación de Datos',
      content: <String>[
        '3.1 Información tratada para los servicios de cuenta',
        'Para prestar los servicios de cuenta, seguridad, verificación de identidad, billetera y soporte, MSX trata:',
        '• La dirección de correo electrónico, para identificar la cuenta y completar la verificación;',
        '• La dirección IP y la información del dispositivo, incluidos los identificadores del dispositivo. Se usan para proteger la cuenta y avisar de un inicio de sesión desde una IP inusual o un dispositivo nuevo;',
        '• Los documentos de identidad que usted envía para la verificación, como un documento de identidad, pasaporte o licencia de conducir;',
        '• Los saldos de la cuenta y los registros de operaciones para la billetera, el trading y los retiros;',
        '• Los registros de diagnóstico, solo después de que usted lo confirme en la aplicación. Los campos de cuenta y de claves se enmascaran, y no se incluyen los cuerpos de respuesta de la API. Otro contenido del registro aún puede contener información sensible. Los registros se envían a MSX para investigar el problema.',
        '3.2 Datos Públicos On-Chain',
        'La naturaleza inherente de las redes blockchain significa que los siguientes datos son públicos e inmutables por defecto:',
        '• Direcciones de billetera de usuario y sus hashes de transacción on-chain;',
        '• Detalles de la transacción ejecutada a través de contratos inteligentes (p. ej., tipo de token, cantidad, marca de tiempo);',
        '• Registros de operaciones on-chain de las interacciones del usuario con el protocolo MSX.',
        'Nota: Los datos anteriores pueden ser consultados públicamente por exploradores de blockchain de terceros.',
      ],
    ),
    MSXAgreementSection(
      title: '4. Uso y Uso Compartido de Datos',
      content: <String>[
        '4.1 Finalidad del Uso de Datos',
        'La información de cuenta, inicio de sesión, verificación de identidad, billetera y registros de diagnóstico del apartado 3.1 se trata para prestar esos servicios y proteger la cuenta. También podemos analizar datos anonimizados para:',
        '• Optimizar el rendimiento del protocolo y la experiencia del usuario;',
        '• Monitorear la seguridad de los contratos inteligentes;',
        '• Generar estadísticas globales (p. ej., volumen total de transacciones, tamaño del pool de liquidez).',
        '4.2 Principios de Intercambio de Datos',
        '• No se comparte con terceros: MSX no venderá, alquilará ni compartirá datos de usuario con ningún tercero;',
        '• Cooperación con las autoridades: Si lo solicita formalmente una autoridad judicial legalmente reconocida, podemos ayudar a analizar datos públicos on-chain dentro de los límites técnicamente factibles.',
      ],
    ),
    MSXAgreementSection(
      title: '5. Derechos y Opciones del Usuario',
      content: <String>[
        '5.1 Protección del Anonimato',
        'Los usuarios pueden mejorar la privacidad a través de los siguientes métodos:',
        '• Usar direcciones de billetera anónimas (p. ej., direcciones recién generadas);',
        '• Acceder al front-end del protocolo utilizando herramientas de privacidad (p. ej., VPN, navegador Tor);',
        '• Evitar asociar información de identidad personal con transacciones on-chain.',
        '5.2 Derechos de Control de Datos',
        'La información de cuenta del apartado 3.1 se conserva para prestar el servicio. MSX no puede borrar ni modificar los registros on-chain. Para consultar o corregir esa información de cuenta, contacte con atención al cliente.',
        '• Solicitudes de acceso, corrección o eliminación de datos;',
        '• Portabilidad de datos;',
        '• Restricción u objeción al procesamiento de datos.',
      ],
    ),
    MSXAgreementSection(
      title: '6. Medidas de Seguridad de Datos',
      content: <String>[
        '6.1 Salvaguardas Técnicas',
        '• El código del contrato inteligente es de fuente abierta y ha sido sometido a auditorías de seguridad de terceros;',
        '• Las interfaces de front-end despliegan comunicación cifrada HTTPS;',
        '• Actualizaciones periódicas de las bibliotecas de dependencia para corregir posibles vulnerabilidades.',
        '6.2 Responsabilidades del Usuario',
        '• Proteja las llaves privadas y las frases mnemotécnicas para evitar filtraciones a través de ingeniería social o ataques de phishing;',
        '• Esté atento a sitios web o aplicaciones maliciosas que se hagan pasar por MSX.',
      ],
    ),
    MSXAgreementSection(
      title: '7. Responsabilidades del Usuario',
      content: <String>[
        '7.1 Seguridad de los Activos: Usted es el único responsable de mantener la confidencialidad de las llaves privadas de su billetera, las frases mnemotécnicas y otra información de autenticación. MSX no se hace responsable de las pérdidas de activos causadas por la filtración, pérdida o robo de llaves privadas.',
        '7.2 Obligaciones de Cumplimiento: Debe asegurarse de que sus actividades comerciales cumplan con las leyes y regulaciones de su país/región, incluyendo, entre otros, los informes fiscales y las políticas de control de capital.',
        '7.3 Actividades Prohibidas: No debe realizar las siguientes actividades en esta plataforma:',
        '• Interrumpir el funcionamiento normal de los contratos inteligentes del protocolo;',
        '• Explotar vulnerabilidades para arbitraje, ataques o fraude;',
        '• Difundir código malicioso o cometer delitos cibernéticos.',
      ],
    ),
    MSXAgreementSection(
      title: '8. Descargo de Responsabilidad',
      content: <String>[
        'Debido a la naturaleza descentralizada de MSX, no se puede garantizar lo siguiente:',
        '• Eliminación o modificación de datos de transacciones on-chain;',
        '• Prevención de la inferencia de terceros sobre el comportamiento del usuario a través de datos públicos;',
        '• Control sobre la información personal filtrada a través de servicios integrados (p. ej., billeteras, puentes cross-chain).',
      ],
    ),
    MSXAgreementSection(
      title: '9. Protección de la Privacidad de los Niños',
      content: <String>[
        'MSX no presta servicios a usuarios menores de la mayoría de edad legal (generalmente 18 años). Si se descubre que un menor utiliza este protocolo, póngase en contacto con nosotros para eliminar los datos on-chain pertinentes (técnicamente puede no ser factible).',
      ],
    ),
    MSXAgreementSection(
      title: '10. Transferencias Internacionales de Datos',
      content: <String>[
        'La naturaleza global de las redes blockchain significa que los datos on-chain pueden almacenarse en nodos de cualquier jurisdicción. MSX no controla la ubicación de almacenamiento físico de los datos.',
      ],
    ),
    MSXAgreementSection(
      title: '11. Actualizaciones del Acuerdo',
      content: <String>[
        'Podemos revisar este acuerdo de privacidad para reflejar cambios técnicos o legales. Las actualizaciones se notificarán a través de los siguientes métodos:',
        '• Publicación en el sitio web;',
        '• Actualización de la documentación del acuerdo en el repositorio de GitHub.',
        'El uso continuado de este protocolo constituye la aceptación de los términos revisados.',
      ],
    ),
    MSXAgreementSection(
      title: '12. Varios',
      content: <String>[
        '• Este acuerdo no constituye asesoramiento legal, y los usuarios deben evaluar los riesgos de privacidad de forma independiente;',
        '• Se recomienda consultar a un abogado profesional para asegurar el cumplimiento de las regulaciones de privacidad aplicables (p. ej., GDPR, CCPA).',
      ],
    ),
  ],
  'pt': <MSXAgreementSection>[
    MSXAgreementSection(
      isMainTitle: true,
      mainTitle: 'Acordo de Proteção de Privacidade MSX',
      updateTime: 'Última atualização em 27 de outubro de 2026',
      subTitle:
          'A MSX fornece serviços de conta para ativos digitais (doravante referido como \'este acordo\'). Estamos comprometidos em proteger a privacidade do usuário e em declarar claramente como os dados são tratados. Leia atentamente o conteúdo a seguir.',
    ),
    MSXAgreementSection(
      title: '1. Aceitação dos Termos e Divulgação da Entidade',
      content: <String>[
        '1.1 Aceitação dos Termos: Ao acessar ou usar o Protocolo MSX (doravante referido como "a Plataforma"), você reconhece que leu, entendeu e concordou em estar vinculado por esta Política de Privacidade e seus Termos de Serviço associados.',
        '1.2 Divulgação da Entidade: A MSX Fintech Holding limited (MSX) é a prestadora de serviços real da Plataforma, responsável pelo desenvolvimento, operação, manutenção, suporte ao usuário e todos os serviços relacionados da Plataforma.',
      ],
    ),
    MSXAgreementSection(
      title: '2. Elegibilidade do Usuário e Jurisdições Restritas',
      content: <String>[
        'Tendo em vista os variados requisitos regulatórios para proteção de privacidade e protocolos descentralizados em diferentes jurisdições, a Plataforma implementa as seguintes restrições de acesso:',
        '2.1 Idade Legal: Você deve ter atingido a idade legal de maioridade exigida pela sua jurisdição (normalmente 18 anos de idade ou mais).',
        '2.2 Jurisdições Restritas: A Plataforma explicitamente não fornece serviços a residentes, cidadãos ou entidades legais constituídas nos seguintes países ou regiões:',
        '• Estados Unidos;',
        '• Canadá;',
        '• Hong Kong, China;',
        'Regiões Sancionadas: Qualquer país ou região listado em listas de sanções mantidas pelas Nações Unidas, pelo Escritório de Controle de Ativos Estrangeiros (OFAC) do Departamento do Tesouro dos EUA ou outras organizações internacionais relevantes.',
        '2.3 Obrigações de Conformidade: Você declara e garante que não está usando a Plataforma em nome de qualquer pessoa ou entidade das regiões restritas mencionadas acima, e se compromete a não contornar restrições geográficas por meio do uso de VPNs ou outros meios técnicos.',
      ],
    ),
    MSXAgreementSection(
      title: '3. Escopo da Coleta de Dados',
      content: <String>[
        '3.1 Informações tratadas para os serviços de conta',
        'Para fornecer conta, segurança, verificação de identidade, carteira e suporte, a MSX trata:',
        '• O endereço de e-mail, para identificar a conta e concluir a verificação;',
        '• O endereço IP e as informações do dispositivo, incluindo identificadores do dispositivo. Eles são usados para proteger a conta e avisar sobre um login a partir de um IP incomum ou de um dispositivo novo;',
        '• Os documentos de identidade que você envia para a verificação, como documento de identidade, passaporte ou carteira de motorista;',
        '• Os saldos da conta e os registros de operações da carteira, das negociações e dos saques;',
        '• Os registros de diagnóstico, somente depois que você confirmar no aplicativo. Os campos de conta e de chaves são mascarados, e os corpos de resposta da API não são incluídos. Outro conteúdo do registro ainda pode conter informações sensíveis. Os registros são enviados à MSX para investigar o problema.',
        '3.2 Dados Públicos On-Chain',
        'A natureza inerente das redes blockchain significa que os seguintes dados são públicos e imutáveis por padrão:',
        '• Endereços de carteira do usuário e seus hashes de transação on-chain;',
        '• Detalhes da transação executados através de contratos inteligentes (ex: tipo de token, valor, registro de data e hora);',
        '• Registros de operação on-chain de interações do usuário com o protocolo MSX.',
        'Nota: Os dados acima podem ser consultados publicamente por exploradores de blockchain de terceiros.',
      ],
    ),
    MSXAgreementSection(
      title: '4. Uso e Compartilhamento de Dados',
      content: <String>[
        '4.1 Finalidade do Uso de Dados',
        'As informações de conta, login, verificação de identidade, carteira e registros de diagnóstico da seção 3.1 são tratadas para prestar esses serviços e proteger a conta. Também podemos analisar dados anonimizados para:',
        '• Otimizar o desempenho do protocolo e a experiência do usuário;',
        '• Monitorar a segurança do contrato inteligente;',
        '• Gerar estatísticas globais (ex: volume total de transações, tamanho do pool de liquidez).',
        '4.2 Princípios de Compartilhamento de Dados',
        '• Nenhum compartilhamento com terceiros: O MSX não venderá, alugará ou compartilhará dados de usuários com terceiros;',
        '• Cooperação com a aplicação da lei: Se formalmente solicitado por uma autoridade judicial legalmente reconhecida, podemos ajudar na análise de dados públicos on-chain dentro dos limites tecnicamente viáveis.',
      ],
    ),
    MSXAgreementSection(
      title: '5. Direitos e Escolhas do Usuário',
      content: <String>[
        '5.1 Proteção de Anonimato',
        'Os usuários podem aumentar a privacidade através dos seguintes métodos:',
        '• Usar endereços de carteira anônimos (ex: endereços recém-gerados);',
        '• Acessar o front-end do protocolo usando ferramentas de privacidade (ex: VPN, navegador Tor);',
        '• Evitar associar informações de identidade pessoal com transações on-chain.',
        '5.2 Direitos de Controle de Dados',
        'As informações de conta da seção 3.1 são mantidas para prestar o serviço. A MSX não pode apagar nem alterar os registros on-chain. Para consultar ou corrigir essas informações de conta, fale com o suporte.',
        '• Solicitações de acesso, correção ou exclusão de dados;',
        '• Portabilidade de dados;',
        '• Restrição ou objeção ao processamento de dados.',
      ],
    ),
    MSXAgreementSection(
      title: '6. Medidas de Segurança de Dados',
      content: <String>[
        '6.1 Salvaguardas Técnicas',
        '• O código do contrato inteligente é de código aberto e passou por auditorias de segurança de terceiros;',
        '• As interfaces front-end implantam comunicação criptografada HTTPS;',
        '• Atualizações regulares das bibliotecas de dependência para corrigir vulnerabilidades potenciais.',
        '6.2 Responsabilidades do Usuário',
        '• Proteja chaves privadas e frases mnemônicas para evitar vazamentos através de engenharia social ou ataques de phishing;',
        '• Esteja vigilante contra sites ou aplicativos maliciosos que se passam pelo MSX.',
      ],
    ),
    MSXAgreementSection(
      title: '7. Responsabilidades do Usuário',
      content: <String>[
        '7.1 Segurança de Ativos: Você é o único responsável por manter a confidencialidade das chaves privadas da sua carteira, frases mnemônicas e outras informações de autenticação. O MSX não é responsável por perdas de ativos causadas pelo vazamento, perda ou roubo de chaves privadas.',
        '7.2 Obrigações de Conformidade: Você deve garantir que suas atividades de negociação cumpram as leis e regulamentos de seu país/região, incluindo, mas não se limitando a, relatórios fiscais e políticas de controle de capital.',
        '7.3 Atividades Proibidas: Você não deve se envolver nas seguintes atividades nesta plataforma:',
        '• Interromper a operação normal dos contratos inteligentes do protocolo;',
        '• Explorar vulnerabilidades para arbitragem, ataques ou fraude;',
        '• Espalhar código malicioso ou cometer crimes cibernéticos.',
      ],
    ),
    MSXAgreementSection(
      title: '8. Isenção de Responsabilidade',
      content: <String>[
        'Devido à natureza descentralizada do MSX, o seguinte não pode ser garantido:',
        '• Exclusão ou modificação de dados de transação on-chain;',
        '• Prevenção de inferência de terceiros sobre o comportamento do usuário através de dados públicos;',
        '• Controle sobre informações pessoais vazadas através de serviços integrados (ex: carteiras, pontes cross-chain).',
      ],
    ),
    MSXAgreementSection(
      title: '9. Proteção da Privacidade das Crianças',
      content: <String>[
        'O MSX não fornece serviços a usuários abaixo da idade legal de maioridade (normalmente 18 anos). Se for descoberto um menor usando este protocolo, entre em contato conosco para remover os dados on-chain relevantes (tecnicamente pode não ser viável).',
      ],
    ),
    MSXAgreementSection(
      title: '10. Transferências Internacionais de Dados',
      content: <String>[
        'A natureza global das redes blockchain significa que os dados on-chain podem ser armazenados em nós em qualquer jurisdição. O MSX não controla o local de armazenamento físico dos dados.',
      ],
    ),
    MSXAgreementSection(
      title: '11. Atualizações do Acordo',
      content: <String>[
        'Podemos revisar este acordo de privacidade para refletir mudanças técnicas ou legais. As atualizações serão notificadas através dos seguintes métodos:',
        '• Publicação no site;',
        '• Atualização da documentação do acordo no repositório GitHub.',
        'O uso continuado deste protocolo constitui a aceitação dos termos revisados.',
      ],
    ),
    MSXAgreementSection(
      title: '12. Diversos',
      content: <String>[
        '• Este acordo não constitui aconselhamento jurídico, e os usuários devem avaliar os riscos de privacidade de forma independente;',
        '• Recomenda-se consultar um advogado profissional para garantir a conformidade com as regulamentações de privacidade aplicáveis (ex: GDPR, CCPA).',
      ],
    ),
  ],
};

/// 协议类型
enum MSXAgreementType {
  /// 用户协议（服务条款）
  userAgreement,

  /// 隐私条款
  privacyProtection,
}

/// 将 Flutter 本地语言代码解析为协议数据语言 key。
///
/// 协议数据仅覆盖 zh / zh_TW / ja / ko / ru / es / pt，其余语言（含
/// en/id/th/vi 等）统一回退到英文，与 RN 项目 i18n.language 取值行为一致。
String _resolveAgreementLangKey(String? lang) {
  switch (lang) {
    case 'zh_CN':
    case 'zh':
      return 'zh';
    case 'zh_TW':
      return 'zh_TW';
    case 'ja':
      return 'ja';
    case 'ko':
      return 'ko';
    case 'ru':
      return 'ru';
    case 'es':
      return 'es';
    case 'pt':
      return 'pt';
    default:
      return 'en';
  }
}

/// 按语言获取指定协议的展示内容，未覆盖语言回退英文。
List<MSXAgreementSection> agreementSectionsByLang(
  MSXAgreementType type,
  String? lang,
) {
  final dataMap = type == MSXAgreementType.userAgreement
      ? msxUserAgreementData
      : msxPrivacyProtectionData;
  return dataMap[_resolveAgreementLangKey(lang)] ?? dataMap['en']!;
}
