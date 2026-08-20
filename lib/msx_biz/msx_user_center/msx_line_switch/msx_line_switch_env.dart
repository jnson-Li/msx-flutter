import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_model.dart';

enum MSXLineSwitchEnv {
  develop,
  qa,
  pre,
  line;

  /// 线路列表 url（并发请求，取最先成功的结果）
  List<String> get networkLineListUrls {
    switch (this) {
      case MSXLineSwitchEnv.line:
        return [
          "https://appstatic.mxcm.com/public/app/config1.json",
          "http://mxcm-ex-app-prd.oss-ap-southeast-1.aliyuncs.com/public/app/config1.json",
          "https://mxcm-ex-app-prd-1375042096.cos.ap-singapore.myqcloud.com/public/app/config1.json",
        ];
      case MSXLineSwitchEnv.develop:
        return [
          "https://appstatic.mxcm.com/public/app/config1.json",
          "http://mxcm-ex-app-prd.oss-ap-southeast-1.aliyuncs.com/public/app/config1.json",
          "https://mxcm-ex-app-prd-1375042096.cos.ap-singapore.myqcloud.com/public/app/config1.json",
        ];
      case MSXLineSwitchEnv.qa:
          return ["https://appstatic.mxcm.com/public/app/config1.json",
          "http://mxcm-ex-app-prd.oss-ap-southeast-1.aliyuncs.com/public/app/config1.json",
          "https://mxcm-ex-app-prd-1375042096.cos.ap-singapore.myqcloud.com/public/app/config1.json"];
      case MSXLineSwitchEnv.pre:
        return [];
    }
  }
  /// 默认线路数据
  List<MSXNetworkLine> get defalutLineList {

    final line = MSXNetworkLine(
        name: 'line1',
        mainHost: "https://www.mxcm.com",
        spotWs: "wss://sws.mxcm.com",
        onChainWs: "wss://www.mxcm.com",
        stocksWs: "wss://ews.mxcm.com",
        futureWs: "wss://fws.mxcm.com",
        h5BaseUrl: "https://www.mxcm.com");

    final qa = MSXNetworkLine(
        name: 'line1',
        mainHost: "https://www.mxcm.com",
        spotWs: "wss://sws.mxcm.com",
        onChainWs: "wss://www.mxcm.com",
        stocksWs: "wss://ews.mxcm.com",
        futureWs: "wss://fws.mxcm.com",
        h5BaseUrl: "https://www.mxcm.com");
    switch (this) {
      case MSXLineSwitchEnv.develop:
        return [line];
      case MSXLineSwitchEnv.qa:
        return [qa];
      case MSXLineSwitchEnv.pre:
        return [line];
      case MSXLineSwitchEnv.line:
        return [line];
    }
  }
}
