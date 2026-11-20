/// Perfil efectivo de recursos. No quita módulos ni pantallas.
enum PerformanceProfile {
  high,
  balanced,
  low;

  PerformanceProfile stepDown() {
    return switch (this) {
      PerformanceProfile.high => PerformanceProfile.balanced,
      PerformanceProfile.balanced => PerformanceProfile.low,
      PerformanceProfile.low => PerformanceProfile.low,
    };
  }

  PerformanceProfile stepUp() {
    return switch (this) {
      PerformanceProfile.low => PerformanceProfile.balanced,
      PerformanceProfile.balanced => PerformanceProfile.high,
      PerformanceProfile.high => PerformanceProfile.high,
    };
  }

  int get rank => switch (this) {
    PerformanceProfile.high => 2,
    PerformanceProfile.balanced => 1,
    PerformanceProfile.low => 0,
  };

  static PerformanceProfile fromRank(int rank) {
    return switch (rank) {
      >= 2 => PerformanceProfile.high,
      <= 0 => PerformanceProfile.low,
      _ => PerformanceProfile.balanced,
    };
  }
}

/// Preferencia guardada en el teléfono. Automático puede mover el perfil.
enum PerformanceMode {
  automatic,
  visualHigh,
  balanced,
  maxPerformance;

  static PerformanceMode parse(String? raw) {
    for (final mode in PerformanceMode.values) {
      if (mode.name == raw) {
        return mode;
      }
    }
    return PerformanceMode.automatic;
  }
}
