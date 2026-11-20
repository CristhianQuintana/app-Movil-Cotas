import 'package:appcotasiptv/core/config/api_paths.dart';
import 'package:appcotasiptv/core/error/app_failure.dart';
import 'package:appcotasiptv/core/network/api_client.dart';
import 'package:appcotasiptv/features/account/domain/account_subscription.dart';
import 'package:appcotasiptv/features/account/domain/device_quota.dart';
import 'package:appcotasiptv/features/account/domain/linked_device.dart';

final class AccountApi {
  AccountApi(this._client);

  final ApiClient _client;

  /// `GET /api/v1/account/subscription`
  Future<AccountSubscription> fetchSubscription({String? bearer}) async {
    final response = await _client.send(
      method: 'GET',
      path: ApiPaths.accountSubscription,
      authenticated: true,
      bearer: bearer,
      allowRetry: true,
    );
    final json = response.json;
    if (json is! Map) {
      throw const MalformedResponseFailure();
    }
    return AccountSubscription.fromJson(
      json.map((key, value) => MapEntry('$key', value)),
    );
  }

  /// `GET /api/v1/devices` → cupo + ítems.
  Future<LinkedDevicesPage> fetchDevices({String? bearer}) async {
    final response = await _client.send(
      method: 'GET',
      path: ApiPaths.devices,
      authenticated: true,
      bearer: bearer,
      allowRetry: true,
    );
    final json = response.json;
    if (json is! Map) {
      throw const MalformedResponseFailure();
    }
    return LinkedDevicesPage.fromJson(
      json.map((key, value) => MapEntry('$key', value)),
    );
  }

  /// Compatibilidad: solo `used`/`limit`.
  Future<DeviceQuota> fetchDeviceQuota({String? bearer}) async {
    final page = await fetchDevices(bearer: bearer);
    return page.quota;
  }

  /// `POST /api/v1/auth/device-link/approve`
  Future<DeviceLinkApproval> approveDeviceLink({
    required String linkCode,
    required String deviceName,
  }) async {
    final response = await _client.send(
      method: 'POST',
      path: ApiPaths.deviceLinkApprove,
      authenticated: true,
      jsonBody: {
        'linkCode': linkCode.trim().toUpperCase(),
        'deviceName': deviceName.trim(),
      },
    );
    final json = response.json;
    if (json is! Map) {
      throw const MalformedResponseFailure();
    }
    try {
      return DeviceLinkApproval.fromJson(
        json.map((key, value) => MapEntry('$key', value)),
      );
    } on FormatException {
      throw const MalformedResponseFailure();
    }
  }

  /// `DELETE /api/v1/devices/{id}` → 204.
  Future<void> revokeDevice(String id) async {
    final normalized = id.trim();
    if (normalized.isEmpty ||
        normalized.contains('/') ||
        normalized.contains('..') ||
        normalized.contains(' ')) {
      throw ArgumentError('Identificador de dispositivo inválido.');
    }
    await _client.send(
      method: 'DELETE',
      path: ApiPaths.device(normalized),
      authenticated: true,
    );
  }
}
