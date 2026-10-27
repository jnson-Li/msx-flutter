import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:asn1lib/asn1lib.dart';
import 'package:http2/transport.dart';
import 'package:msx/msx_common/msx_request/msx_debug_proxy.dart';
import 'package:pointycastle/export.dart' as pc;

/// 测试启动时在内存中生成证书和密钥，不提交密钥、不依赖 openssl 或外部服务。
class ProxyTestCertificate {
  ProxyTestCertificate() {
    ASN1Sequence sequence(List<ASN1Object> items, {int tag = 0x30}) {
      final result = ASN1Sequence(tag: tag);
      items.forEach(result.add);
      return result;
    }

    final random = pc.FortunaRandom()
      ..seed(pc.KeyParameter(Uint8List.fromList(
          List.generate(32, (_) => Random.secure().nextInt(256)))));
    final generator = pc.RSAKeyGenerator()
      ..init(pc.ParametersWithRandom(
          pc.RSAKeyGeneratorParameters(BigInt.from(65537), 2048, 64), random));
    final pair = generator.generateKeyPair();
    final key = pair.privateKey as pc.RSAPrivateKey;
    final public = pair.publicKey as pc.RSAPublicKey;
    final algorithm = sequence([
      ASN1ObjectIdentifier.fromComponentString('1.2.840.113549.1.1.11'),
      ASN1Null(),
    ]);
    final commonName = ASN1Set()
      ..add(sequence([
        ASN1ObjectIdentifier.fromComponentString('2.5.4.3'),
        ASN1UTF8String('localhost'),
      ]));
    final name = sequence([commonName]);
    final subjectKey = sequence([
      sequence([
        ASN1ObjectIdentifier.fromComponentString('1.2.840.113549.1.1.1'),
        ASN1Null(),
      ]),
      ASN1BitString(sequence([
        ASN1Integer(public.modulus!),
        ASN1Integer(public.exponent!),
      ]).encodedBytes),
    ]);
    final names = sequence([
      ASN1OctetString(Uint8List.fromList([127, 0, 0, 1]), tag: 0x87),
    ]);
    final tbs = sequence([
      sequence([ASN1Integer(BigInt.from(2))], tag: 0xa0),
      ASN1Integer(BigInt.one),
      algorithm,
      name,
      sequence([
        ASN1UtcTime(DateTime.now().toUtc().subtract(const Duration(days: 1))),
        ASN1UtcTime(DateTime.now().toUtc().add(const Duration(days: 1))),
      ]),
      name,
      subjectKey,
      sequence([
        sequence([
          sequence([
            ASN1ObjectIdentifier.fromComponentString('2.5.29.17'),
            ASN1OctetString(names.encodedBytes),
          ]),
          sequence([
            ASN1ObjectIdentifier.fromComponentString('2.5.29.19'),
            ASN1Boolean(true),
            ASN1OctetString(sequence([ASN1Boolean(true)]).encodedBytes),
          ]),
          sequence([
            ASN1ObjectIdentifier.fromComponentString('2.5.29.37'),
            ASN1OctetString(sequence([
              ASN1ObjectIdentifier.fromComponentString('1.3.6.1.5.5.7.3.1'),
            ]).encodedBytes),
          ]),
        ])
      ], tag: 0xa3),
    ]);
    final signer = pc.RSASigner(pc.SHA256Digest(), '0609608648016503040201')
      ..init(true, pc.PrivateKeyParameter<pc.RSAPrivateKey>(key));
    final signature = signer.generateSignature(tbs.encodedBytes);
    final cert = sequence([tbs, algorithm, ASN1BitString(signature.bytes)]);
    final privateKey = sequence([
      ASN1Integer(BigInt.zero),
      ASN1Integer(key.modulus!),
      ASN1Integer(public.exponent!),
      ASN1Integer(key.privateExponent!),
      ASN1Integer(key.p!),
      ASN1Integer(key.q!),
      ASN1Integer(key.privateExponent! % (key.p! - BigInt.one)),
      ASN1Integer(key.privateExponent! % (key.q! - BigInt.one)),
      ASN1Integer(key.q!.modInverse(key.p!)),
    ]);
    certificate = cert.encodedBytes;
    List<int> pem(String label, List<int> bytes) => utf8.encode(
        '-----BEGIN $label-----\n${base64Encode(bytes)}\n-----END $label-----\n');
    serverContext = SecurityContext()
      ..useCertificateChainBytes(pem('CERTIFICATE', certificate))
      ..usePrivateKeyBytes(pem('RSA PRIVATE KEY', privateKey.encodedBytes));
  }

  late final Uint8List certificate;
  late final SecurityContext serverContext;
  SecurityContext trustedContext() =>
      msxCreateProxySecurityContext([certificate]);
}

/// 本机 TLS HTTP/2 服务与 CONNECT 代理；协议协商和隧道均走真实 Socket。
class ProxyTestServer {
  final List<Socket> _sockets = [];
  final List<ServerTransportConnection> _connections = [];
  final List<ServerSocket> _proxies = [];
  final List<String> selectedProtocols = [];
  final Map<int, int> tunnels = {};
  late SecureServerSocket _server;
  bool _closed = false;
  Completer<void>? holdResponse;
  final heldRequest = Completer<void>();
  Uri get uri => Uri.parse('https://127.0.0.1:${_server.port}/rpc');

  Future<void> start(ProxyTestCertificate certificate) async {
    certificate.serverContext.setAlpnProtocols(['h2'], true);
    _server = await SecureServerSocket.bind(
      InternetAddress.loopbackIPv4,
      0,
      certificate.serverContext,
      supportedProtocols: ['h2'],
    );
    _server.listen((socket) {
      _sockets.add(socket);
      selectedProtocols.add(socket.selectedProtocol ?? '');
      final connection = ServerTransportConnection.viaSocket(socket);
      _connections.add(connection);
      connection.incomingStreams.listen((stream) {
        String? path;
        stream.incomingMessages.listen((message) {
          if (message is HeadersStreamMessage) {
            for (final header in message.headers) {
              if (ascii.decode(header.name) == ':path') {
                path = utf8.decode(header.value);
              }
            }
          }
        }, onDone: () async {
          if (path == '/hold' && holdResponse != null) {
            if (!heldRequest.isCompleted) heldRequest.complete();
            await holdResponse!.future;
          }
          stream.sendHeaders([
            Header.ascii(':status', '200'),
            Header.ascii('content-type', 'application/json'),
          ]);
          stream.sendData(utf8.encode('{"result":"0x1"}'), endStream: true);
        });
      });
    }, onError: (Object error) {
      // 负向证书测试会使服务端收到握手失败；其他错误仍抛出。
      if (error is! HandshakeException) throw error;
    });
  }

  Future<Uri> addProxy() async {
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    _proxies.add(server);
    tunnels[server.port] = 0;
    server.listen((downstream) {
      _sockets.add(downstream);
      Socket? upstream;
      final header = <int>[];
      late StreamSubscription<Uint8List> subscription;
      subscription = downstream.listen((data) async {
        if (upstream != null) {
          upstream!.add(data);
          return;
        }
        header.addAll(data);
        final text = ascii.decode(header);
        if (!text.contains('\r\n\r\n')) return;
        subscription.pause();
        final parts = text.split('\r\n').first.split(' ');
        if (parts.first != 'CONNECT') throw StateError('Expected CONNECT');
        final target = Uri.parse('http://${parts[1]}');
        // 测试代理仅允许连接本机，防止测试误访问业务接口。
        if (target.host != '127.0.0.1') throw StateError('Non-local tunnel');
        tunnels[server.port] = tunnels[server.port]! + 1;
        upstream = await Socket.connect(target.host, target.port);
        _sockets.add(upstream!);
        downstream.write('HTTP/1.1 200 Connection established\r\n\r\n');
        await downstream.flush();
        upstream!.listen(downstream.add, onDone: downstream.destroy);
        subscription.resume();
      }, onDone: () => upstream?.destroy());
    });
    return Uri.parse('http://127.0.0.1:${server.port}');
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    if (holdResponse != null && !holdResponse!.isCompleted) {
      holdResponse!.complete();
    }
    for (final connection in _connections) {
      await connection.finish();
    }
    for (final socket in _sockets) {
      socket.destroy();
    }
    for (final proxy in _proxies) {
      await proxy.close();
    }
    await _server.close();
  }
}
