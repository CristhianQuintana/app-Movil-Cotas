import 'dart:async';

import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/core/error/app_failure.dart';
import 'package:appcotasiptv/features/account/data/account_api.dart';
import 'package:appcotasiptv/features/account/domain/device_filters.dart';
import 'package:appcotasiptv/features/account/domain/linked_device.dart';
import 'package:appcotasiptv/features/session/application/session_controller.dart';
import 'package:flutter/foundation.dart';

enum DevicesPhase { idle, loading, ready, failure }

enum DeviceNoticeKind { success, info, error }

final class DeviceNotice {
  const DeviceNotice({
    required this.message,
    this.kind = DeviceNoticeKind.info,
  });

  final String message;
  final DeviceNoticeKind kind;
}

final class DevicesController extends ChangeNotifier {
  DevicesController({
    required AccountApi api,
    required SessionController session,
  }) : _api = api,
       _session = session;

  final AccountApi _api;
  final SessionController _session;
  Timer? _messageTimer;
  Timer? _pollTimer;
  final List<DeviceNotice> _pendingNotices = <DeviceNotice>[];
  Future<void>? _refreshInFlight;
  final Set<String> _announcedRemovals = <String>{};

  /// Se dispara cuando un aparato ajeno desaparece de la lista (logout remoto).
  void Function(LinkedDevice device)? onRemoteDeviceLogout;

  DevicesPhase phase = DevicesPhase.idle;
  String? message;
  int? used;
  int? limit;
  List<LinkedDevice> items = const [];
  bool approving = false;
  String? approvingDeviceId;
  DeviceFilters filters = const DeviceFilters();
  bool _hasSnapshot = false;

  /// Aviso pendiente para UI global (cierre remoto, etc.).
  DeviceNotice? takePendingNotice() {
    if (_pendingNotices.isEmpty) {
      return null;
    }
    return _pendingNotices.removeAt(0);
  }

  DeviceNotice? peekPendingNotice() =>
      _pendingNotices.isEmpty ? null : _pendingNotices.first;

  bool get isAtLimit =>
      used != null && limit != null && used! >= limit! && limit! > 0;

  int? get slotsLeft {
    if (used == null || limit == null) {
      return null;
    }
    final left = limit! - used!;
    return left < 0 ? 0 : left;
  }

  LinkedDevice? get currentDevice {
    for (final item in items) {
      if (item.current) {
        return item;
      }
    }
    return null;
  }

  List<LinkedDevice> get otherDevices =>
      items.where((item) => !item.current).toList(growable: false);

  List<LinkedDevice> get filteredItems => filters.apply(items);

  LinkedDevice? get filteredCurrent {
    final current = currentDevice;
    if (current == null) {
      return null;
    }
    final matched = filters.apply([current]);
    return matched.isEmpty ? null : matched.first;
  }

  List<LinkedDevice> get filteredOthers =>
      filters.apply(otherDevices);

  void setFilters(DeviceFilters next) {
    filters = next;
    notifyListeners();
  }

  void clearFilters() {
    filters = const DeviceFilters();
    notifyListeners();
  }

  void clearMessage() {
    _messageTimer?.cancel();
    _messageTimer = null;
    if (message == null) {
      return;
    }
    message = null;
    notifyListeners();
  }

  void _setTransientMessage(
    String value, {
    Duration ttl = const Duration(seconds: 4),
  }) {
    _messageTimer?.cancel();
    message = value;
    notifyListeners();
    _messageTimer = Timer(ttl, () {
      if (message == value) {
        message = null;
        notifyListeners();
      }
    });
  }

  void _queueNotice(DeviceNotice notice) {
    _pendingNotices.add(notice);
    notifyListeners();
  }

  /// Poll silencioso mientras la sesión esté activa.
  void startWatching({Duration interval = const Duration(seconds: 15)}) {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(interval, (_) {
      unawaited(refresh(silent: true, detectRemovals: true));
    });
    unawaited(refresh(silent: true, detectRemovals: false));
  }

  void stopWatching() {
    _pollTimer?.cancel();
    _pollTimer = null;
    _hasSnapshot = false;
    _announcedRemovals.clear();
    onRemoteDeviceLogout = null;
  }

  @override
  void dispose() {
    _messageTimer?.cancel();
    _pollTimer?.cancel();
    super.dispose();
  }

  String get usageLabel {
    if (used == null && limit == null) {
      return '—';
    }
    if (used != null && limit != null) {
      return '$used / $limit';
    }
    if (used != null) {
      return '$used / —';
    }
    return '— / $limit';
  }

  Future<void> refresh({
    bool silent = false,
    bool detectRemovals = true,
  }) async {
    final previousFlight = _refreshInFlight;
    if (previousFlight != null) {
      await previousFlight;
    }
    if (!silent && phase == DevicesPhase.loading) {
      return;
    }

    late final Future<void> flight;
    flight = _doRefresh(silent: silent, detectRemovals: detectRemovals);
    _refreshInFlight = flight;
    try {
      await flight;
    } finally {
      if (identical(_refreshInFlight, flight)) {
        _refreshInFlight = null;
      }
    }
  }

  Future<void> _doRefresh({
    required bool silent,
    required bool detectRemovals,
  }) async {
    final previous = List<LinkedDevice>.from(items);
    final hadSnapshot = _hasSnapshot;
    if (!silent) {
      phase = DevicesPhase.loading;
      message = null;
      notifyListeners();
    }
    try {
      final page = await _api.fetchDevices();
      used = page.used;
      limit = page.limit;
      items = page.items;
      phase = DevicesPhase.ready;
      if (!silent) {
        message = null;
      }
      _syncProfileQuota(page.used, page.limit);
      _hasSnapshot = true;
      if (detectRemovals && hadSnapshot) {
        _detectRemoteLogouts(previous, items);
      } else {
        _syncAnnouncedRemovals(items);
      }
    } on AppFailure catch (error) {
      if (!silent) {
        phase = DevicesPhase.failure;
        message = error.userMessage;
      }
    } on Object {
      if (!silent) {
        phase = DevicesPhase.failure;
        message = 'No se pudo cargar la lista de dispositivos.';
      }
    }
    notifyListeners();
  }

  void _syncAnnouncedRemovals(List<LinkedDevice> next) {
    final nextIds = next.map((d) => d.id).toSet();
    _announcedRemovals.removeWhere(nextIds.contains);
  }

  void _detectRemoteLogouts(
    List<LinkedDevice> previous,
    List<LinkedDevice> next,
  ) {
    final nextIds = next.map((d) => d.id).toSet();
    _announcedRemovals.removeWhere(nextIds.contains);
    for (final device in previous) {
      if (device.current || device.id.isEmpty) {
        continue;
      }
      if (nextIds.contains(device.id)) {
        continue;
      }
      if (!_announcedRemovals.add(device.id)) {
        continue;
      }
      _queueNotice(
        DeviceNotice(
          message: UiText.deviceRemoteLogout(device.deviceName),
          kind: DeviceNoticeKind.info,
        ),
      );
      onRemoteDeviceLogout?.call(device);
    }
  }

  Future<DeviceLinkApproval?> approveLink({
    required String linkCode,
    required String deviceName,
  }) async {
    if (approving) {
      return null;
    }
    approving = true;
    message = null;
    notifyListeners();
    try {
      final result = await _api.approveDeviceLink(
        linkCode: linkCode,
        deviceName: deviceName,
      );
      used = result.used ?? used;
      limit = result.limit ?? limit;
      _syncProfileQuota(result.used, result.limit);
      await refresh(detectRemovals: false);
      return result;
    } on AppFailure catch (error) {
      _setTransientMessage(error.userMessage);
      return null;
    } on Object {
      _setTransientMessage('No se pudo vincular el televisor.');
      return null;
    } finally {
      approving = false;
      notifyListeners();
    }
  }

  Future<bool> revoke(LinkedDevice device) async {
    if (approvingDeviceId != null) {
      return false;
    }
    approvingDeviceId = device.id;
    message = null;
    notifyListeners();
    try {
      await _api.revokeDevice(device.id);
      await refresh(detectRemovals: false);
      await _session.refreshProfile();
      return true;
    } on AppFailure catch (error) {
      _setTransientMessage(error.userMessage);
      return false;
    } on Object {
      _setTransientMessage('No se pudo cerrar la sesión del dispositivo.');
      return false;
    } finally {
      approvingDeviceId = null;
      notifyListeners();
    }
  }

  void _syncProfileQuota(int? nextUsed, int? nextLimit) {
    final profile = _session.profile;
    if (profile == null) {
      return;
    }
    if (nextUsed == null && nextLimit == null) {
      return;
    }
    _session.applyLocalProfile(
      profile.copyWith(
        connectedSessions: nextUsed ?? profile.connectedSessions,
        maxDevices: nextLimit ?? profile.maxDevices,
      ),
    );
  }
}
