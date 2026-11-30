import 'package:onepanel_client/api/github/github_release_api.dart';
import 'package:onepanel_client/data/models/app_update_models.dart';

class AppUpdateRepository {
  AppUpdateRepository({GithubReleaseApi? api})
      : _api = api ?? GithubReleaseApi();

  final GithubReleaseApi _api;

  Future<List<AppRelease>> fetchReleases() => _api.fetchReleases();
}
