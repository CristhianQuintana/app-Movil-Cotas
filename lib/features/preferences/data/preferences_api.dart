import 'package:appcotasiptv/core/config/api_paths.dart';
import 'package:appcotasiptv/core/error/app_failure.dart';
import 'package:appcotasiptv/core/network/api_client.dart';
import 'package:appcotasiptv/features/preferences/domain/user_preferences.dart';

final class PreferencesApi {
  PreferencesApi(this._client);

  final ApiClient _client;

  Future<UserPreferences?> fetch() async {
    final response = await _client.send(
      method: 'GET',
      path: ApiPaths.preferences,
      authenticated: true,
    );
    final json = response.json;
    if (json is! Map) {
      throw const MalformedResponseFailure();
    }
    return UserPreferences.fromJson(
      json.map((key, value) => MapEntry('$key', value)),
    );
  }

  Future<UserPreferences> save(UserPreferences preferences) async {
    final jsonBody = preferences.toJson()..remove('notifications');
    final response = await _client.send(
      method: 'PUT',
      path: ApiPaths.preferences,
      authenticated: true,
      jsonBody: jsonBody,
    );
    final json = response.json;
    if (json is Map) {
      return UserPreferences.fromJson(
        json.map((key, value) => MapEntry('$key', value)),
      );
    }
    return preferences;
  }
}
