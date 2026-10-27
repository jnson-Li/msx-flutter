/// Public client configuration used to initialize the Intercom mobile SDK.
/// 原生构建默认按 MSXEnv 选 workspace；修改下方配置可独立切换 Intercom。
/// auto：develop/test 用测试，pre/prd 用正式；test/production：强制指定。
/// 命令行 --dart-define=INTERCOM_WORKSPACE=production 优先于此配置。
/// 这是原生 SDK 初始化配置，切换后需重新构建；后端 JWT 签名密钥也须匹配。
const intercomWorkspaceOverride = 'auto';
// 支持三个值：
// - auto：默认按 MSXEnv 选择。
// - production：强制使用正式 workspace。
// - test：强制使用 Test workspace。

const intercomTestAppId = 'f97e4yuw';
const intercomTestAndroidApiKey =
    'android_sdk-a1082e069d2eacef0c327e9bfe09b0827200e13a';
const intercomTestIosApiKey =
    'ios_sdk-94a8044f8fede56dacde37fa855fd7fe750a351d';

const intercomProductionAppId = 'xyihzksz';
const intercomProductionAndroidApiKey =
    'android_sdk-e8f8a621f9651e477ecc9845e5bfcf40bb9de944';
const intercomProductionIosApiKey =
    'ios_sdk-de227013c2120caa4f3bfaf0bb858dc00504611a';

/// EngageLab client configuration copied from the RN project's local profile.
const mtpushAppKey = '5794c8dc6a02435bb5cc01ed';

/// 构建脚本按包用途选择渠道；测试/预发和内部调试包不计入正式渠道。
const mtpushDevelopmentChannel = 'developer-default';
const mtpushProductionChannel = 'production';
