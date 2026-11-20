import 'package:appcotasiptv/core/network/network_probe.dart';
import 'package:appcotasiptv/core/performance/device_capability_service.dart';

/// Una consulta de alcance, no una prueba de velocidad del vídeo.
final class ConnectivityPerformanceService {
  ConnectivityPerformanceService({NetworkProbe? probe})
    : _probe = probe ?? const DnsNetworkProbe();

  final NetworkProbe _probe;

  Future<ConnectivityReading> measure({
    NetworkTransport transport = NetworkTransport.unknown,
  }) async {
    final watch = Stopwatch()..start();
    var online = true;
    try {
      online = await _probe.isOnline;
    } on Object {
      online = false;
    }
    watch.stop();
    return ConnectivityReading(
      transport: transport,
      online: online,
      latencyMs: online ? watch.elapsedMilliseconds : null,
    );
  }
}
