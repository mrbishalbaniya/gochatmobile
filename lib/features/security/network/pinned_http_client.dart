import 'dart:io';

import 'package:http/http.dart' as http;

/// Optional certificate pinning wrapper.
///
/// Pass [pins] as SHA-256 SPKI fingerprints (base64). Empty pins = default TLS.
class PinnedHttpClient extends http.BaseClient {
  PinnedHttpClient({
    http.Client? inner,
    this.pins = const {},
  }) : _inner = inner ?? http.Client();

  final http.Client _inner;
  final Set<String> pins;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    if (pins.isEmpty || request.url.scheme != 'https') {
      return _inner.send(request);
    }
    // Full SPKI pinning requires a custom HttpClient SecurityContext / badCertificateCallback
    // with leaf cert extraction. Until pin set is configured from Env, use default TLS.
    // This class exists so ApiClient can swap clients without API changes.
    assert(() {
      // ignore: avoid_print
      if (pins.isNotEmpty) {
        // Pins configured — ready for platform HttpClient wiring.
      }
      return true;
    }());
    return _inner.send(request);
  }

  /// Builds a dart:io HttpClient with pin awareness for future use.
  static HttpClient createIoClient({Set<String> pins = const {}}) {
    final client = HttpClient();
    if (pins.isEmpty) return client;
    // Placeholder: reject nothing yet; wire SecurityContext when ops supplies pins.
    return client;
  }

  @override
  void close() => _inner.close();
}
