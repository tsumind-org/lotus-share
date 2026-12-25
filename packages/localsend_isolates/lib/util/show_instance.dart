import 'dart:convert';
import 'dart:io';

import 'package:localsend_isolates/api_route_builder.dart';
import 'package:localsend_isolates/model/stored_security_context.dart';
import 'package:logging/logging.dart';

final _logger = Logger('ShowInstance');

/// Asks an app instance that is already running on this machine to show itself
/// and to take over [args].
///
/// Returns `true` when a running instance accepted the handover, so the caller
/// can exit instead of starting a second instance.
///
/// The server demands a client certificate whenever the web pages are not
/// served, so this client must present the device's own certificate. Without
/// it, the TLS handshake is rejected before the request is ever sent and the
/// running instance is never reached.
///
/// [probeTimeout] only covers a bare TCP connect: on Windows a closed loopback
/// port takes about 2 s to be refused, and every regular app start goes through
/// here. Once something listens, the first TLS handshake of a freshly started
/// process takes well over 100 ms there, so it gets the longer
/// [connectionTimeout].
Future<bool> notifyRunningInstance({
  required StoredSecurityContext securityContext,
  required int port,
  required bool https,
  required String showToken,
  required List<String> args,
  Duration probeTimeout = const Duration(milliseconds: 250),
  Duration connectionTimeout = const Duration(seconds: 3),
  Duration responseTimeout = const Duration(seconds: 2),
}) async {
  try {
    final probe = await Socket.connect(InternetAddress.loopbackIPv4, port, timeout: probeTimeout);
    probe.destroy();
  } catch (e) {
    // Nothing is listening - the normal case on a regular app start.
    _logger.fine('No running instance is listening: $e');
    return false;
  }

  final client = HttpClient(context: https ? _clientContext(securityContext) : null);
  client.connectionTimeout = connectionTimeout;

  // The peer is this device itself; its certificate is self-signed by design.
  client.badCertificateCallback = (cert, host, port) => true;

  try {
    // `show` is an internal endpoint that is only served on the v2 path, so the
    // route must not be negotiated like a peer's protocol version.
    final uri = Uri(
      scheme: https ? 'https' : 'http',
      host: '127.0.0.1',
      port: port,
      path: ApiRoute.show.v2,
      queryParameters: {
        'token': showToken,
      },
    );

    final request = await client.postUrl(uri);
    request.headers.contentType = ContentType.json;
    request.write(jsonEncode({'args': args}));
    final response = await request.close().timeout(responseTimeout);
    final statusCode = response.statusCode;

    // Read the (empty) body so the connection is not left half-read, but never
    // wait longer than the response timeout for it: the status is already known
    // and startup must not hang on whatever is holding the port.
    try {
      await response.drain<void>().timeout(responseTimeout);
    } catch (_) {
      // A body that never arrives does not change the answer above.
    }

    if (statusCode != 200) {
      // Something answered on the port but refused the handover. That is never
      // normal, and it is exactly what silently degrades into a second instance
      // fighting over the port, so it must not be swallowed.
      _logger.warning('The running instance refused to take over the arguments: HTTP $statusCode');
      return false;
    }
    return true;
  } on HandshakeException catch (e) {
    // An instance is listening but the TLS handshake did not complete, e.g.
    // because it did not accept this device's certificate. Also never normal.
    _logger.warning('TLS handshake with the running instance failed: $e');
    return false;
  } catch (e) {
    // Something listens but did not answer in time or hung up. The app now
    // starts a second instance that cannot bind the port, so leave a trace.
    _logger.warning('The running instance did not take over the arguments: $e');
    return false;
  } finally {
    client.close(force: true);
  }
}

/// Presents the device's own certificate, which the server verifies.
SecurityContext _clientContext(StoredSecurityContext securityContext) {
  return SecurityContext(withTrustedRoots: false)
    ..useCertificateChainBytes(utf8.encode(securityContext.certificate))
    ..usePrivateKeyBytes(utf8.encode(securityContext.privateKey));
}
