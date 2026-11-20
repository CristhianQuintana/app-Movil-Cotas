enum ConnectionPhase { checking, ready, apiDown, databaseDown, databaseUnknown }

final class BackendConnection {
  const BackendConnection({required this.phase, this.correlationId});

  final ConnectionPhase phase;
  final String? correlationId;

  const BackendConnection.ready({String? correlationId})
    : this(phase: ConnectionPhase.ready, correlationId: correlationId);

  const BackendConnection.apiDown({String? correlationId})
    : this(phase: ConnectionPhase.apiDown, correlationId: correlationId);

  const BackendConnection.databaseDown({String? correlationId})
    : this(phase: ConnectionPhase.databaseDown, correlationId: correlationId);

  const BackendConnection.databaseUnknown({String? correlationId})
    : this(
        phase: ConnectionPhase.databaseUnknown,
        correlationId: correlationId,
      );
}
