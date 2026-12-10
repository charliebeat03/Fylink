import 'dart:io';

import '../security/device_identity.dart';

/// TLS 1.2+ TCP transport. Certificate acceptance is delegated to the pairing
/// layer; this class never silently trusts an unknown certificate.
class FylinkTlsTransport {
  FylinkTlsTransport._();

  static const int defaultPort = 43821;

  static Future<SecureServerSocket> listen({
    required DeviceIdentity identity,
    InternetAddress? address,
    int port = defaultPort,
    int backlog = 16,
  }) {
    return SecureServerSocket.bind(
      address ?? InternetAddress.anyIPv4,
      port,
      identity.createServerContext(),
      backlog: backlog,
      shared: false,
      requestClientCertificate: false,
      requireClientCertificate: false,
    );
  }

  static Future<SecureSocket> connect({
    required InternetAddress address,
    int port = defaultPort,
    required bool Function(X509Certificate certificate) validatePeer,
    Duration timeout = const Duration(seconds: 10),
  }) {
    return SecureSocket.connect(
      address,
      port,
      context: SecurityContext(withTrustedRoots: false),
      onBadCertificate: validatePeer,
      timeout: timeout,
    );
  }
}
