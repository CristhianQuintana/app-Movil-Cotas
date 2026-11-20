import 'package:appcotasiptv/core/config/api_paths.dart';
import 'package:appcotasiptv/core/error/app_failure.dart';
import 'package:appcotasiptv/core/network/api_client.dart';
import 'package:appcotasiptv/features/support/domain/support_models.dart';

final class SupportApi {
  SupportApi(this._client);

  final ApiClient _client;

  Future<SupportConfig> fetchConfig() async {
    final response = await _client.send(
      method: 'GET',
      path: ApiPaths.supportConfig,
      authenticated: true,
      allowRetry: true,
    );
    final json = response.json;
    if (json is! Map) {
      throw const MalformedResponseFailure();
    }
    return SupportConfig(
      phoneDisplay:
          '${json['phoneDisplay'] ?? SupportConfig.fallback.phoneDisplay}',
      phoneDigits:
          '${json['phoneDigits'] ?? SupportConfig.fallback.phoneDigits}',
      phoneE164: '${json['phoneE164'] ?? SupportConfig.fallback.phoneE164}',
      email: '${json['email'] ?? SupportConfig.fallback.email}',
      hours: '${json['hours'] ?? SupportConfig.fallback.hours}',
      whatsappE164:
          '${json['whatsappE164'] ?? json['phoneE164'] ?? SupportConfig.fallback.whatsappE164}',
    );
  }

  Future<List<FaqItem>> fetchFaq() async {
    final response = await _client.send(
      method: 'GET',
      path: ApiPaths.supportFaq,
      authenticated: true,
      allowRetry: true,
    );
    final json = response.json;
    final items = json is Map ? json['items'] : json;
    if (items is! List) {
      throw const MalformedResponseFailure();
    }
    return items.whereType<Map>().map((item) {
      return FaqItem(
        id: '${item['id'] ?? item['question']}',
        question: '${item['question']}',
        answer: '${item['answer']}',
      );
    }).toList(growable: false);
  }

  Future<String> submitReport({
    required SupportReportCategory category,
    required String description,
    required String username,
    String? deviceModel,
    required String appVersion,
  }) async {
    final response = await _client.send(
      method: 'POST',
      path: ApiPaths.supportReports,
      authenticated: true,
      jsonBody: {
        'category': category.name,
        'description': description.trim(),
        'username': username,
        'deviceModel': deviceModel,
        'appVersion': appVersion,
        'reportedAt': DateTime.now().toUtc().toIso8601String(),
      },
    );
    final json = response.json;
    if (json is Map && json['id'] != null) {
      return '${json['id']}';
    }
    return 'ok';
  }
}
