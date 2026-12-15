import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/model_downloader_models.dart';
import 'package:onepanel_client/data/models/setting_models.dart';
import 'package:onepanel_client/data/repositories/model_downloader_repository.dart';
import 'package:onepanel_client/features/ai/providers/model_downloader_provider.dart';

class _MockModelDownloaderRepository extends Mock
    implements ModelDownloaderRepository {}

void main() {
  late _MockModelDownloaderRepository repository;
  late ModelDownloaderProvider provider;

  setUpAll(() {
    registerFallbackValue(const FeaturedModelSearch());
    registerFallbackValue(const ModelSearch());
    registerFallbackValue(const ModelDownload(repoID: 'org/model'));
    registerFallbackValue(const LocalModelSearch());
    registerFallbackValue(const LocalModelDelete(name: 'model'));
    registerFallbackValue(const ModelDownloadTaskSearch());
    registerFallbackValue(const ModelDownloadTaskOperate(id: 1));
    registerFallbackValue(const OperateByID(id: 1));
    registerFallbackValue(const ModelDownloaderSetting(modelDir: '/models'));
  });

  setUp(() {
    repository = _MockModelDownloaderRepository();
    provider = ModelDownloaderProvider(repository: repository);
  });

  tearDown(() {
    provider.dispose();
  });

  group('ModelDownloaderProvider', () {
    test('loadFeatured stores catalog and families', () async {
      when(() => repository.searchFeatured(
            page: any(named: 'page'),
            pageSize: any(named: 'pageSize'),
            family: any(named: 'family'),
            info: any(named: 'info'),
          )).thenAnswer((_) async => const FeaturedModelPage(
            items: <FeaturedModel>[
              FeaturedModel(
                key: 'qwen3-7b',
                repoID: 'Qwen/Qwen3',
                family: 'Qwen',
                architecture: 'qwen3',
                backboneParams: '7B',
                activeParams: '7B',
                engram: '',
                weightGB: 6.2,
                sources: <String>['hf'],
                sourceModelIds: <String, String>{'hf': 'Qwen/Qwen3'},
                description: <String, String>{'zh': '通义千问 3 7B'},
                sort: 1,
              ),
            ],
            total: 1,
            families: <String>['Qwen', 'Llama'],
          ));

      await provider.loadFeatured();

      expect(provider.featured.items.length, 1);
      expect(provider.featured.families.length, 2);
      expect(provider.featuredError, isNull);
    });

    test('loadFeatured applies the family filter', () async {
      when(() => repository.searchFeatured(
            page: any(named: 'page'),
            pageSize: any(named: 'pageSize'),
            family: any(named: 'family'),
            info: any(named: 'info'),
          )).thenAnswer((_) async => const FeaturedModelPage(
            items: <FeaturedModel>[],
            total: 0,
            families: <String>[],
          ));

      await provider.loadFeatured(family: 'Qwen');

      expect(provider.featuredFamily, 'Qwen');
      verify(() => repository.searchFeatured(
            page: any(named: 'page'),
            pageSize: any(named: 'pageSize'),
            family: 'Qwen',
            info: any(named: 'info'),
          )).called(1);
    });

    test('search uses Hugging Face when the source is hf', () async {
      when(() => repository.searchHuggingFace(
            page: any(named: 'page'),
            pageSize: any(named: 'pageSize'),
            query: any(named: 'query'),
            sort: any(named: 'sort'),
          )).thenAnswer((_) async => const PageResult<ModelItem>(
            items: <ModelItem>[
              ModelItem(
                repoID: 'org/model',
                name: 'org/model',
                downloads: 120,
                likes: 8,
                size: 7000000000,
                sizeFormatted: '7B',
              ),
            ],
            total: 1,
          ));

      await provider.search(source: 'hf', query: 'qwen');

      expect(provider.searchSource, 'hf');
      expect(provider.searchResults.length, 1);
      verifyNever(() => repository.searchModelScope(
            page: any(named: 'page'),
            pageSize: any(named: 'pageSize'),
            query: any(named: 'query'),
            sort: any(named: 'sort'),
          ));
    });

    test('search uses ModelScope when the source is modelscope', () async {
      when(() => repository.searchModelScope(
            page: any(named: 'page'),
            pageSize: any(named: 'pageSize'),
            query: any(named: 'query'),
            sort: any(named: 'sort'),
          )).thenAnswer((_) async => const PageResult<ModelItem>(
            items: <ModelItem>[],
            total: 0,
          ));

      await provider.search(source: 'modelscope');

      expect(provider.searchSource, 'modelscope');
      verify(() => repository.searchModelScope(
            page: any(named: 'page'),
            pageSize: any(named: 'pageSize'),
            query: any(named: 'query'),
            sort: any(named: 'sort'),
          )).called(1);
    });

    test('search records an error when the service throws', () async {
      when(() => repository.searchHuggingFace(
            page: any(named: 'page'),
            pageSize: any(named: 'pageSize'),
            query: any(named: 'query'),
            sort: any(named: 'sort'),
          )).thenThrow(Exception('offline'));

      await provider.search(source: 'hf');

      expect(provider.searchResults, isEmpty);
      expect(provider.searchError, isNotNull);
    });

    test('downloadFeatured resolves the source-specific repo id', () async {
      when(() => repository.downloadHuggingFace(
            repoID: any(named: 'repoID'),
            revision: any(named: 'revision'),
            downloadType: any(named: 'downloadType'),
          )).thenAnswer((_) async {});
      when(() => repository.searchTasks(
            page: any(named: 'page'),
            pageSize: any(named: 'pageSize'),
            status: any(named: 'status'),
            includeLocal: any(named: 'includeLocal'),
          )).thenAnswer((_) async => const PageResult<ModelDownloadTaskItem>(
            items: <ModelDownloadTaskItem>[],
            total: 0,
          ));

      const model = FeaturedModel(
        key: 'qwen3-7b',
        repoID: 'Qwen/Qwen3',
        family: 'Qwen',
        architecture: 'qwen3',
        backboneParams: '7B',
        activeParams: '7B',
        engram: '',
        weightGB: 6.2,
        sources: <String>['hf', 'modelscope'],
        sourceModelIds: <String, String>{'hf': 'Qwen/Qwen3-HF'},
        description: <String, String>{'zh': '通义千问 3 7B'},
        sort: 1,
      );

      await provider.downloadFeatured(model);

      verify(() => repository.downloadHuggingFace(
            repoID: 'Qwen/Qwen3-HF',
            revision: any(named: 'revision'),
            downloadType: any(named: 'downloadType'),
          )).called(1);
    });

    test('downloadFeatured falls back to the model repo id', () async {
      when(() => repository.downloadHuggingFace(
            repoID: any(named: 'repoID'),
            revision: any(named: 'revision'),
            downloadType: any(named: 'downloadType'),
          )).thenAnswer((_) async {});
      when(() => repository.searchTasks(
            page: any(named: 'page'),
            pageSize: any(named: 'pageSize'),
            status: any(named: 'status'),
            includeLocal: any(named: 'includeLocal'),
          )).thenAnswer((_) async => const PageResult<ModelDownloadTaskItem>(
            items: <ModelDownloadTaskItem>[],
            total: 0,
          ));

      const model = FeaturedModel(
        key: 'qwen3-7b',
        repoID: 'Qwen/Qwen3',
        family: 'Qwen',
        architecture: 'qwen3',
        backboneParams: '7B',
        activeParams: '7B',
        engram: '',
        weightGB: 6.2,
        sources: <String>[],
        sourceModelIds: <String, String>{},
        description: <String, String>{},
        sort: 1,
      );

      await provider.downloadFeatured(model);

      verify(() => repository.downloadHuggingFace(
            repoID: 'Qwen/Qwen3',
            revision: any(named: 'revision'),
            downloadType: any(named: 'downloadType'),
          )).called(1);
    });

    test('loadTasks stores items and tracks active downloads', () async {
      when(() => repository.searchTasks(
            page: any(named: 'page'),
            pageSize: any(named: 'pageSize'),
            status: any(named: 'status'),
            includeLocal: any(named: 'includeLocal'),
          )).thenAnswer((_) async => const PageResult<ModelDownloadTaskItem>(
            items: <ModelDownloadTaskItem>[
              ModelDownloadTaskItem(
                id: 1,
                modelName: 'Qwen3-7B',
                repoID: 'Qwen/Qwen3',
                revision: 'main',
                downloadType: 'all',
                source: 'hf',
                status: 'running',
                progress: 0.4,
                downloadedSize: 4000000000,
                totalSize: 6200000000,
                targetDir: '/opt/models',
                canCancel: true,
                canRetry: false,
                canRemoveRecord: false,
              ),
            ],
            total: 1,
          ));

      await provider.loadTasks();

      expect(provider.tasks.length, 1);
      expect(provider.hasActiveTasks, isTrue);
    });

    test('hasActiveTasks is false with completed tasks only', () async {
      when(() => repository.searchTasks(
            page: any(named: 'page'),
            pageSize: any(named: 'pageSize'),
            status: any(named: 'status'),
            includeLocal: any(named: 'includeLocal'),
          )).thenAnswer((_) async => const PageResult<ModelDownloadTaskItem>(
            items: <ModelDownloadTaskItem>[
              ModelDownloadTaskItem(
                id: 1,
                modelName: 'Qwen3-7B',
                repoID: 'Qwen/Qwen3',
                revision: 'main',
                downloadType: 'all',
                source: 'hf',
                status: 'completed',
                progress: 1,
                downloadedSize: 6200000000,
                totalSize: 6200000000,
                targetDir: '/opt/models',
                canCancel: false,
                canRetry: false,
                canRemoveRecord: true,
              ),
            ],
            total: 1,
          ));

      await provider.loadTasks();

      expect(provider.hasActiveTasks, isFalse);
    });

    test('cancelTask forwards the file flag and reloads tasks', () async {
      when(() => repository.cancelTask(any(), withFile: any(named: 'withFile')))
          .thenAnswer((_) async {});
      when(() => repository.searchTasks(
            page: any(named: 'page'),
            pageSize: any(named: 'pageSize'),
            status: any(named: 'status'),
            includeLocal: any(named: 'includeLocal'),
          )).thenAnswer((_) async => const PageResult<ModelDownloadTaskItem>(
            items: <ModelDownloadTaskItem>[],
            total: 0,
          ));

      await provider.cancelTask(1, withFile: true);

      verify(() => repository.cancelTask(1, withFile: true)).called(1);
    });

    test('deleteLocalModel forwards the file flag', () async {
      when(() => repository.deleteLocalModel(
            name: any(named: 'name'),
            downloadType: any(named: 'downloadType'),
            withFile: any(named: 'withFile'),
          )).thenAnswer((_) async {});
      when(() => repository.searchLocal(
            page: any(named: 'page'),
            pageSize: any(named: 'pageSize'),
            info: any(named: 'info'),
            downloadType: any(named: 'downloadType'),
          )).thenAnswer((_) async => const PageResult<LocalModelItem>(
            items: <LocalModelItem>[],
            total: 0,
          ));

      await provider.deleteLocalModel('qwen', withFile: false);

      verify(() => repository.deleteLocalModel(
            name: 'qwen',
            downloadType: any(named: 'downloadType'),
            withFile: false,
          )).called(1);
    });

    test('loadSettings stores the downloader configuration', () async {
      when(() => repository.getSettings()).thenAnswer(
        (_) async => const ModelDownloaderSetting(
          modelDir: '/opt/models',
          hfEndpoint: 'https://hf-mirror.com',
          featuredModelsSync: 'Enable',
        ),
      );

      await provider.loadSettings();

      expect(provider.settings.modelDir, '/opt/models');
      expect(provider.settings.hfEndpoint, 'https://hf-mirror.com');
      expect(provider.settingsError, isNull);
    });

    test('loadSettings records error when the endpoint is unavailable',
        () async {
      when(() => repository.getSettings()).thenThrow(Exception('404'));

      await provider.loadSettings();

      expect(provider.settingsError, isNotNull);
    });

    test('onServerChanged resets service and reloads sections', () async {
      when(() => repository.resetForServerChange()).thenReturn(null);
      when(() => repository.searchFeatured(
            page: any(named: 'page'),
            pageSize: any(named: 'pageSize'),
            family: any(named: 'family'),
            info: any(named: 'info'),
          )).thenAnswer((_) async => const FeaturedModelPage(
            items: <FeaturedModel>[],
            total: 0,
            families: <String>[],
          ));
      when(() => repository.searchTasks(
            page: any(named: 'page'),
            pageSize: any(named: 'pageSize'),
            status: any(named: 'status'),
            includeLocal: any(named: 'includeLocal'),
          )).thenAnswer((_) async => const PageResult<ModelDownloadTaskItem>(
            items: <ModelDownloadTaskItem>[],
            total: 0,
          ));
      when(() => repository.searchLocal(
            page: any(named: 'page'),
            pageSize: any(named: 'pageSize'),
            info: any(named: 'info'),
            downloadType: any(named: 'downloadType'),
          )).thenAnswer((_) async => const PageResult<LocalModelItem>(
            items: <LocalModelItem>[],
            total: 0,
          ));

      await provider.onServerChanged();

      verify(() => repository.resetForServerChange()).called(1);
      expect(provider.featured.items, isEmpty);
      expect(provider.tasks, isEmpty);
    });
  });
}
