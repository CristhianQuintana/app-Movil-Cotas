import 'package:appcotasiptv/core/error/app_failure.dart';
import 'package:appcotasiptv/features/support/data/support_api.dart';
import 'package:appcotasiptv/features/support/domain/support_models.dart';
import 'package:flutter/foundation.dart';

final class SupportController extends ChangeNotifier {
  SupportController(this._api);

  final SupportApi _api;

  SupportConfig config = SupportConfig.fallback;
  List<FaqItem> faq = DefaultFaq.items;
  bool ready = false;
  bool submitting = false;
  String? lastReportMessage;

  Future<void> load() async {
    ready = true;
    notifyListeners();
    try {
      config = await _api.fetchConfig();
      notifyListeners();
    } on AppFailure {
      config = SupportConfig.fallback;
    } on Object {
      config = SupportConfig.fallback;
    }
    try {
      final remoteFaq = await _api.fetchFaq();
      if (remoteFaq.isNotEmpty) {
        faq = remoteFaq;
        notifyListeners();
      }
    } on AppFailure {
      faq = DefaultFaq.items;
    } on Object {
      faq = DefaultFaq.items;
    }
  }

  Future<bool> submitReport({
    required SupportReportCategory category,
    required String description,
    required String username,
    String? deviceModel,
    required String appVersion,
  }) async {
    if (submitting) {
      return false;
    }
    submitting = true;
    lastReportMessage = null;
    notifyListeners();
    try {
      await _api.submitReport(
        category: category,
        description: description,
        username: username,
        deviceModel: deviceModel,
        appVersion: appVersion,
      );
      lastReportMessage =
          'Gracias. Recibimos su reporte y el equipo de soporte lo revisará.';
      return true;
    } on AppFailure catch (error) {
      lastReportMessage = error.userMessage;
      return false;
    } on Object {
      lastReportMessage = 'No se pudo enviar el reporte. Inténtelo más tarde.';
      return false;
    } finally {
      submitting = false;
      notifyListeners();
    }
  }
}
