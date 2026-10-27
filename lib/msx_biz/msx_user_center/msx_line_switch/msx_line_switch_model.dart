/// 线路里的 WebSocket 地址只取 scheme + host。
/// 开发环境远程配置会把 `/market` 写进 spotWs / futureWs，
/// 客户端再拼 `/public` 或 `/market` 后会变成不存在的路径，握手 404，行情停在 HTTP 快照。
String wsOrigin(String? raw) {
  if (raw == null || raw.trim().isEmpty) {
    return '';
  }
  final value = raw.trim();
  final withScheme = value.startsWith('ws') ? value : 'wss://$value';
  final uri = Uri.tryParse(withScheme);
  if (uri == null || uri.host.isEmpty) {
    return withScheme;
  }
  final port = uri.hasPort ? ':${uri.port}' : '';
  return '${uri.scheme}://${uri.host}$port';
}

class MSXNetworkLine {
  String? name;
  String? mainHost;
  String? spotWs;
  String? onChainWs;
  String? stocksWs;
  String? futureWs;
  String? h5BaseUrl;

  int? latency;
  int? spotWsLatency;

  String get appBaseUrl => mainHost?.startsWith('http') == true ? (mainHost ?? '') : 'https://$mainHost';
  String get appHost => appBaseUrl.replaceFirst('http://', '').replaceFirst('https://', '');
  // 现货、合约客户端会自行拼接 /public、/market 等频道路径，这里只保留源站。
  String get spotWssUrl => wsOrigin(spotWs);
  String get chainWssUrl => onChainWs?.startsWith('ws') == true ? (onChainWs ?? '') : 'wss://$onChainWs';
  String get stocksWssUrl => stocksWs?.startsWith('ws') == true ? (stocksWs ?? '') : 'wss://$stocksWs';
  String get futureWsUrl => wsOrigin(futureWs);
  String get webBaseUrl => h5BaseUrl?.startsWith('http') == true ? (h5BaseUrl ?? '') : 'https://$h5BaseUrl';
  String get webHost => webBaseUrl.replaceFirst('http://', '').replaceFirst('https://', '');

  MSXNetworkLine({
    this.name,
    this.mainHost,
    this.spotWs,
    this.onChainWs,
    this.stocksWs,
    this.futureWs,
    this.h5BaseUrl,
    this.latency,
    this.spotWsLatency,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'mainHost': mainHost,
      'spotWs': spotWs,
      'onChainWs': onChainWs,
      'stocksWs': stocksWs,
      'futureWs': futureWs,
      'h5BaseUrl': h5BaseUrl,
      'latency': latency,
      'spotWsLatency': spotWsLatency,
    };
  }

  factory MSXNetworkLine.fromMap(Map<String, dynamic> map) {
    return MSXNetworkLine(
      name: map['name'],
      mainHost: map['mainHost'],
      spotWs: map['spotWs'],
      onChainWs: map['onChainWs'],
      stocksWs: map['stocksWs'],
      futureWs: map['futureWs'],
      h5BaseUrl: map['h5BaseUrl'],
      latency: int.tryParse('${map['latency']}'),
      spotWsLatency: int.tryParse('${map['spotWsLatency']}'),
    );
  }
}
