import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_model.dart';

enum MSXLineSwitchEnv {
  develop,
  test,
  pre,
  prod;

  /// 线路列表 url（并发请求，取最先成功的结果）
  List<String> get networkLineListUrls {
    switch (this) {
      case MSXLineSwitchEnv.prod:
        return [
          ///TODO: 生产环境的线路列表地址，暂时使用开发环境环境的地址
          "https://pre.msxzcun.click/public/app/config.json"
        ];
      case MSXLineSwitchEnv.develop:
        return [
          "https://demo.msxzcun.click/public/app/config.json"
          // "https://demo.msxzcun.click/public/app/config.json",
        ];
      case MSXLineSwitchEnv.test:
        return [
          "https://test.msxzcun.click/public/app/config.json"
          //   "https://demo.msxzcun.click/public/app/config.json",
          //
        ];
      case MSXLineSwitchEnv.pre:
        return ["https://pre.msxzcun.click/public/app/config.json"];
    }
  }

  /// 默认线路数据，
  /// 按业务约定，默认线路不配置 stocksWs。
  List<MSXNetworkLine> get defalutLineList {
    // Debug / MSXEnv=test 启动时使用的默认线路
    final test = MSXNetworkLine(
      name: 'line1',
      mainHost: 'https://test.msxzcun.click',
      spotWs: 'wss://sws-test.msxzcun.click',
      onChainWs: 'wss://test.msxzcun.click',
      futureWs: 'wss://fws-test.msxzcun.click',
      h5BaseUrl: 'https://test.msxzcun.click',
    );
    final develop = MSXNetworkLine(
      name: 'testline1',
      mainHost: 'https://demo.msxzcun.click',
      spotWs: 'wss://sws-demo.msxzcun.click',
      onChainWs: 'wss://demo.msxzcun.click',
      futureWs: 'wss://fws-demo.msxzcun.click',
      h5BaseUrl: 'https://demo.msxzcun.click',
    );
    final pre = MSXNetworkLine(
      name: 'Line1',
      mainHost: 'https://pre.msxzcun.click',
      spotWs: 'wss://sws-pre.msxzcun.click',
      onChainWs: 'wss://pre.msxzcun.click',
      futureWs: 'wss://fws-pre.msxzcun.click',
      h5BaseUrl: 'https://pre.msxzcun.click'
    );
    // TODO: 生产默认线路暂时沿用预发环境地址
    final prod = pre;

    switch (this) {
      case MSXLineSwitchEnv.develop:
        return [develop];
      case MSXLineSwitchEnv.test:
        return [test];
      case MSXLineSwitchEnv.pre:
        return [pre];
      case MSXLineSwitchEnv.prod:
        return [prod];
    }
  }
}
