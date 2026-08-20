import 'package:flutter/cupertino.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

import 'package:msx/msx_env_config.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_config.dart';

const String _jcEnvKey = 'jc_env';
const String _apiPipIdKey = 'api_pip_id';
const String _proxyIpKey = 'proxy_ip';
const String _proxyPortKey = 'proxy_port';
const String _devToolOpenKey = 'dev_tool_open';

void loadJcEnv()  {

  final value =  MSXMMKVUtil.getString(_jcEnvKey);
  switch (value) {
    case 'develop':
      jcEnv = MSXEnv.develop;
      break;
    case 'test':
      jcEnv = MSXEnv.test;
      break;
    case 'pre':
      jcEnv = MSXEnv.pre;
      break;
    case 'prd':
      jcEnv = MSXEnv.prd;
      break;
    default:
      jcEnv = jcEnv;
  }
}

Future<void> saveJcEnv() async {
  String envStr;
  switch (jcEnv) {
    case MSXEnv.develop:
      envStr = 'develop';
      break;
    case MSXEnv.test:
      envStr = 'test';
      break;
    case MSXEnv.pre:
      envStr = 'pre';
      break;
    case MSXEnv.prd:
      envStr = 'prd';
      break;
  }

   MSXMMKVUtil.setString(_jcEnvKey, envStr);
}



void loadProxyConfig()  {

  MSXDevToolConfig.proxyIp = MSXMMKVUtil.getString(_proxyIpKey) ?? '';
  MSXDevToolConfig.proxyPort = MSXMMKVUtil.getString(_proxyPortKey) ?? '';
}

void saveProxyConfig()  {

  if (MSXDevToolConfig.proxyIp.isNotEmpty && MSXDevToolConfig.proxyPort.isNotEmpty) {
    MSXMMKVUtil.setString(_proxyIpKey, MSXDevToolConfig.proxyIp);
    MSXMMKVUtil.setString(_proxyPortKey, MSXDevToolConfig.proxyPort);
  } else if(MSXDevToolConfig.proxyIp.isEmpty && MSXDevToolConfig.proxyPort.isEmpty){
    MSXMMKVUtil.setString(_proxyIpKey, MSXDevToolConfig.proxyIp);
    MSXMMKVUtil.setString(_proxyPortKey, MSXDevToolConfig.proxyPort);
  }
}

void loadPipConfig()  {

  MSXDevToolConfig.pipId =  MSXMMKVUtil.getString(_apiPipIdKey) ?? '';
}

void savePipConfig()  {

   MSXMMKVUtil.setString(_apiPipIdKey, MSXDevToolConfig.pipId);
}

void saveDevOpenConfig()  {

   MSXMMKVUtil.setBool(_devToolOpenKey, MSXDevToolConfig.devOpen);
}

void loadDevOpenConfig()  {


  MSXDevToolConfig.devOpen =  MSXMMKVUtil.getBool(_devToolOpenKey) ?? true;
}
