import 'package:flutter/foundation.dart';
import 'package:onepanel_client/core/presentation/safe_change_notifier.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/data/repositories/firewall_repository.dart';

class FirewallV2Provider extends ChangeNotifier with SafeChangeNotifier {
  FirewallV2Provider({FirewallRepository? repository})
      : _repository = repository ?? const FirewallRepository();

  final FirewallRepository _repository;

  bool isLoading = false;
  String? error;
  Map<String, dynamic> settings = const <String, dynamic>{};
  Map<String, dynamic> ruleInventory = const <String, dynamic>{};
  Map<String, dynamic> ruleBackups = const <String, dynamic>{};
  Map<String, dynamic> forwardBase = const <String, dynamic>{};
  Map<String, dynamic> forwardRules = const <String, dynamic>{};
  Map<String, dynamic> dockerPorts = const <String, dynamic>{};
  List<dynamic> dockerEndpoints = const <dynamic>[];

  Future<void> _run(Future<void> Function() action) async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      await action();
    } catch (e) {
      error = ErrorMessageUtils.userFacingMessage(e);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadSettings({bool forceRefresh = false}) => _run(() async {
        settings = await _repository.loadSettings(forceRefresh: forceRefresh);
      });

  Future<void> loadRuleInventory({
    String? info,
    bool forceRefresh = false,
  }) =>
      _run(() async {
        ruleInventory = await _repository.searchRuleInventory(
          info: info,
          forceRefresh: forceRefresh,
        );
      });

  Future<void> loadRuleBackups(
    String subsystem, {
    bool forceRefresh = false,
  }) =>
      _run(() async {
        ruleBackups = await _repository.loadRuleBackups(
          subsystem,
          forceRefresh: forceRefresh,
        );
      });

  Future<void> loadForward({bool forceRefresh = false}) => _run(() async {
        forwardBase =
            await _repository.loadForwardBase(forceRefresh: forceRefresh);
        forwardRules = await _repository.searchForwardRules(
          forceRefresh: forceRefresh,
        );
      });

  Future<void> loadDocker({bool forceRefresh = false}) => _run(() async {
        dockerPorts =
            await _repository.loadDockerPorts(forceRefresh: forceRefresh);
        dockerEndpoints = await _repository.loadDockerEndpoints(
          forceRefresh: forceRefresh,
        );
      });
}
