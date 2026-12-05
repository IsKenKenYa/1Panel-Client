import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/repositories/command_repository.dart';
import 'package:onepanel_client/features/commands/services/command_service.dart';

class _FakeCommandRepository extends CommandRepository {
  _FakeCommandRepository(this.items);

  final List<CommandInfo> items;
  int uploadCallCount = 0;
  Uint8List? lastBytes;

  @override
  Future<List<CommandInfo>> uploadCommandsCsv({
    required Uint8List bytes,
    required String fileName,
  }) async {
    uploadCallCount++;
    lastBytes = bytes;
    return items;
  }
}

void main() {
  group('CommandService.parseImportPreviewCsv', () {
    test('delegates the CSV to the repository upload action', () async {
      final repository = _FakeCommandRepository(const <CommandInfo>[
        CommandInfo(
          name: 'Restart Nginx',
          command: 'systemctl restart nginx',
          type: 'command',
        ),
      ]);
      final service = CommandService(repository: repository);
      final bytes = Uint8List.fromList(<int>[110, 97, 109, 101]);

      final result = await service.parseImportPreviewCsv(
        bytes: bytes,
        fileName: 'commands.csv',
      );

      expect(repository.uploadCallCount, 1);
      expect(repository.lastBytes, bytes);
      expect(result, hasLength(1));
      expect(result.first.name, 'Restart Nginx');
      expect(result.first.command, 'systemctl restart nginx');
    });

    test('returns an empty preview when the upload returns no items', () async {
      final repository = _FakeCommandRepository(const <CommandInfo>[]);
      final service = CommandService(repository: repository);

      final result = await service.parseImportPreviewCsv(
        bytes: Uint8List.fromList(<int>[49, 50]),
        fileName: 'empty.csv',
      );

      expect(result, isEmpty);
    });
  });
}
