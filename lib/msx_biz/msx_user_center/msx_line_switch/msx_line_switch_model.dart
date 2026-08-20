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
  String get spotWssUrl => spotWs?.startsWith('ws') == true ? (spotWs ?? '') : 'wss://$spotWs';
  String get chainWssUrl => onChainWs?.startsWith('ws') == true ? (onChainWs ?? '') : 'wss://$onChainWs';
  String get stocksWssUrl => stocksWs?.startsWith('ws') == true ? (stocksWs ?? '') : 'wss://$stocksWs';
  String get futureWsUrl => futureWs?.startsWith('ws') == true ? (futureWs ?? '') : 'wss://$futureWs';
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
