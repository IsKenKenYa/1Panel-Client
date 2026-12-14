import 'package:flutter/foundation.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/presentation/safe_change_notifier.dart';

import '../../../data/models/website_models.dart';
import 'package:onepanel_client/core/services/websites/website_domain_service.dart';

class WebsiteDomainProvider extends ChangeNotifier with SafeChangeNotifier {
  final int websiteId;
  final WebsiteDomainService _service;

  WebsiteDomainProvider({
    required this.websiteId,
    WebsiteDomainService? service,
  }) : _service = service ?? WebsiteDomainService();

  bool isLoading = false;
  String? error;
  List<WebsiteDomain> domains = const [];

  Future<void> loadDomains() async {
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      domains = await _service.fetchDomains(websiteId);
    } catch (e) {
      error = ErrorMessageUtils.userFacingMessage(e);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addDomain({
    required String domain,
    required int port,
    bool ssl = false,
  }) {
    return _runMutation(() async {
      await _service.addDomain(
        websiteId: websiteId,
        domain: domain,
        port: port,
        ssl: ssl,
      );
    });
  }

  Future<void> addDomainsBatch(List<Map<String, dynamic>> domains) {
    return _runMutation(() async {
      await _service.addDomains(
        websiteId: websiteId,
        domains: domains,
      );
    });
  }

  Future<void> updateDomain({
    required int id,
    String? domain,
    int? port,
    bool? ssl,
  }) {
    return _runMutation(() async {
      await _service.updateDomain(
        id: id,
        domain: domain,
        port: port,
        ssl: ssl,
      );
    });
  }

  Future<void> updateDomainSsl({
    required int id,
    required bool ssl,
  }) {
    return _runMutation(() async {
      await _service.updateDomainSsl(id: id, ssl: ssl);
    });
  }

  Future<void> deleteDomain(int id) {
    return _runMutation(() async {
      await _service.deleteDomain(id);
    });
  }

  Future<void> _runMutation(Future<void> Function() action) async {
    error = null;
    notifyListeners();
    try {
      await action();
      await loadDomains();
    } catch (e) {
      error = ErrorMessageUtils.userFacingMessage(e);
      notifyListeners();
    }
  }
}
