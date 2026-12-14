import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/services/runtimes/runtime_service.dart';
import 'package:onepanel_client/data/models/runtime_form_draft.dart';

void main() {
  test('更新运行环境时需要已有的运行环境 ID', () {
    final service = RuntimeService();

    expect(
      () => service.buildUpdateRequest(const RuntimeFormDraft()),
      throwsArgumentError,
    );
    expect(
      service.buildUpdateRequest(const RuntimeFormDraft(id: 17)).toJson()['id'],
      17,
    );
  });
}
