import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/database_models.dart';
import 'package:onepanel_client/data/models/database_option_models.dart';
import 'package:onepanel_client/data/repositories/database_repository.dart';

class DatabasesService {
  DatabasesService({DatabaseRepository? repository})
      : _repository = repository ?? DatabaseRepository();

  final DatabaseRepository _repository;

  Future<bool> checkRedisCliAvailable() {
    return _repository.checkRedisCliAvailable();
  }

  Future<void> installRedisCli() {
    return _repository.installRedisCli();
  }

  Future<List<String>> loadGrantedUsers(DatabaseListItem item) {
    return _repository.loadGrantedUsers(item);
  }

  Future<List<String>> checkRemoteDatabaseUnbind(int id) {
    return _repository.checkRemoteDatabaseUnbind(id);
  }

  Future<List<String>> unbindRemoteDatabase(int id) async {
    final dependentApps = await checkRemoteDatabaseUnbind(id);
    if (dependentApps.isEmpty) await _repository.unbindRemoteDatabase(id);
    return dependentApps;
  }

  Future<PageResult<DatabaseListItem>> loadPage({
    required DatabaseScope scope,
    String? targetDatabase,
    String? query,
    int page = 1,
    int pageSize = 20,
    bool forceRefresh = false,
  }) {
    return _repository.searchByScope(
      scope: scope,
      targetDatabase: targetDatabase,
      query: query,
      page: page,
      pageSize: pageSize,
      forceRefresh: forceRefresh,
    );
  }

  Future<DatabaseDetailData> loadDetail(
    DatabaseListItem item, {
    bool forceRefresh = false,
  }) {
    return _repository.loadDetail(item, forceRefresh: forceRefresh);
  }

  Future<void> submitForm(DatabaseFormInput input) {
    return _repository.submitForm(input);
  }

  Future<List<DatabaseItemOption>> loadDatabaseItems(String type) {
    return _repository.loadDatabaseItems(type);
  }

  Future<List<DatabaseListItem>> loadDatabaseTargets(
    DatabaseScope scope, {
    bool forceRefresh = false,
  }) {
    return _repository.loadDatabaseTargets(scope, forceRefresh: forceRefresh);
  }

  Future<DatabaseBaseInfo> loadBaseInfo(DatabaseListItem item) {
    return _repository.loadBaseInfo(item);
  }

  Future<void> deleteDatabase(DatabaseListItem item) {
    return _repository.deleteDatabase(item);
  }

  Future<List<String>> checkDeleteDatabase(DatabaseListItem item) {
    return _repository.checkDeleteDatabase(item);
  }

  Future<void> updateDescription(DatabaseListItem item, String description) {
    return _repository.updateDescription(item, description);
  }

  Future<void> changePassword(DatabaseListItem item, String password) {
    return _repository.changePassword(item, password);
  }

  Future<void> bindUser(
    DatabaseListItem item, {
    required String username,
    required String password,
  }) {
    return _repository.bindUser(
      item,
      username: username,
      password: password,
    );
  }

  Future<bool> testRemoteConnection(DatabaseFormInput input) {
    return _repository.testRemoteConnection(input);
  }

  Future<void> updateRedisConfig({
    required String database,
    required Map<String, dynamic> payload,
  }) {
    return _repository.updateRedisConfig(database: database, payload: payload);
  }

  Future<void> updateRedisPersistence({
    required String database,
    required Map<String, dynamic> payload,
  }) {
    return _repository.updateRedisPersistence(
      database: database,
      payload: payload,
    );
  }

  Future<void> loadFromRemote(DatabaseListItem item) {
    return _repository.loadFromRemote(item);
  }
}
