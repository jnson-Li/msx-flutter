import 'dart:io';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXMyHttpOverrides extends HttpOverrides {
  late String proxySetting;

  // 证书开始时间2023年5月4号 有效时间10年
  final myCrt = '''
-----BEGIN CERTIFICATE-----
MIIFGDCCAwACCQCibZpHetWy0zANBgkqhkiG9w0BAQsFADBOMQswCQYDVQQGEwJD
TjELMAkGA1UECAwCU0gxCzAJBgNVBAcMAlNIMQswCQYDVQQKDAJYVDELMAkGA1UE
CwwCWFQxCzAJBgNVBAMMAlhUMB4XDTIzMDcyNjA2MjkzNloXDTI0MTIwNzA2Mjkz
NlowTjELMAkGA1UEBhMCQ04xCzAJBgNVBAgMAlNIMQswCQYDVQQHDAJTSDELMAkG
A1UECgwCWFQxCzAJBgNVBAsMAlhUMQswCQYDVQQDDAJYVDCCAiIwDQYJKoZIhvcN
AQEBBQADggIPADCCAgoCggIBAL+Y0MMrfpyFpb8KZzlKsJdVmlGlip83BVx/M/RX
zTMXgsMSjefWUShRnHoLSojp02e92M2xvoQI4b/cNOG7qLMkXhk030npsW3XGgre
zoaNHv1BWXoLR7zg68AGZqmkubYHlGUCv3/obgt1mfZpeLH9mD+jup56dbiYWKXy
wbb/ZIMur5GYwylwiUyhK6yf4ub3kRL+qWaZf5nX9h0/U8iobm+MrPd61OUGkitp
zLcwFn/omhr95hNrppr33SP1qusBjIRjtRwatJ5WUrCQcwaZViZ9/jN9g2rzq8XE
cT71/NcbD/yAtQeo35CDpfZjpwC1wm+txWXZ4vxKAgmK09uwqbjSTnh2pzDHA8qI
yhUNUTttfMZCGwjW7gNBZD9/OZrUDxcKC88p3zjEPM8X7MYaCQtfq6UseqIcBVGS
rvq97TrqV+gOrcGDkaO/xZcn08R9wMJcWSIk0yhsWykRKIU1muW7HY6oebBsxj/L
vsJ2egXpb1kpoF96zJ4uICoUeHuf5ZSHjHcOOTatk9FR5aZgau9Rshb5eQOsyE7N
tuKrwcQdoMoUBf3IAtHqP2V/ecHkW42RPQGmu0X1wpP1EFDxwnK1FJdkeLlqCLDW
IGtovN+44bwq6vangRQvKZXJpvprmMt5GhydBuumUE3p7+QlE6SxC/4lOfmSngGb
hW/LAgMBAAEwDQYJKoZIhvcNAQELBQADggIBAK1ypI2BMZdSYU69g7DHAAi3ozPL
U8KuoVsJiHtSyxn8/Lsj/X4wHCAaWr2QrycuqAtFv23t9qdtTpC6/Y0GTtHitugl
JH6dWM5dA8RYnb1+wtJ+MJ6PHMObmSJM9hzoyUW2CmOAJrDoylnQc+9xJ1Ij0eKm
pvfu5hhGv3LsT7d8DF7qSes1RNHrMlHPZuRyjkD1Vnds5b5Hi2vfWznhlH146HiH
eKy+BycnSiYjlsAAEvWhc1QL9AC79DfVnKUMVo59CTsN0IqyhewA2YnulTyrqkka
VYuPGMzmv9M8tERkEPXUNW+k9THfJasCAu46AH0+m9+tg9DzUqhy2td1bflT/JYv
l07jcxJXHdFXHooZGvmR8wcOOh/pzbJVsPigwnvR4cVoFmdRLQydIIY9dTXkfw6X
d0DymuOIcoQQ1BUTdqXQIbgOb4M2HsiS5/lbagFnH++mgjWwk+f02zZYWjwflgcw
N4Slw1Seqnd42JKLEWXGN1ePk3bA+TXc1e8vCqNR+kGhkaWgX5IWIWZoOgVMCaI9
YMHM5LeeJ8acHAR70FL03WlWkAs7bYSDlWfjn9q0cKNunh8ZPe6mSyCZwFE7icoJ
bG8mmVJuJBf9WguwhE50aHRAl6Pu4aCIIqHzSUVHh8gqIyL11p7pKWglkxBavGmD
ZIl276BPfCBNekb3
-----END CERTIFICATE-----
''';

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    //使用此方法设置受信任根证书
    var http = super.createHttpClient(context);
    http.findProxy = (url) {
      return 'PROXY 192.168.101.113:9091';
    };
    http.badCertificateCallback = (X509Certificate cert, String host, int port) => true;
    return http;
    // return super.createHttpClient(context)
    //   ..badCertificateCallback = (X509Certificate cert, String host, int port) {
    //     return cert.pem.trim() == myCrt.trim();
    //   };
  }
}