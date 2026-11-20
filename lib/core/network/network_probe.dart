import 'dart:async';
import 'dart:io';

/// Comprueba si el dispositivo puede salir a internet. No abre el catálogo.
abstract class NetworkProbe {
  Future<bool> get isOnline;
}

final class DnsNetworkProbe implements NetworkProbe {
  const DnsNetworkProbe();

  @override
  Future<bool> get isOnline async {
    try {
      final result = await InternetAddress.lookup(
        'api.cotasperu.com',
      ).timeout(const Duration(seconds: 3));
      return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } on Object {
      return false;
    }
  }
}

final class FixedNetworkProbe implements NetworkProbe {
  const FixedNetworkProbe(this.online);

  final bool online;

  @override
  Future<bool> get isOnline async => online;
}
