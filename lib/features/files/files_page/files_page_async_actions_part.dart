part of 'package:onepanel_client/features/files/files_page.dart';

extension _FilesViewAsyncActions on _FilesViewState {
  void _startDownload(
    BuildContext context,
    FilesProvider provider,
    FileInfo file,
    AppLocalizations l10n,
  ) {
    appLogger.dWithPackage('files_page', '_startDownload: 开始下载 ${file.name}');
    SnackBarUtils.showCustom(
      context,
      SnackBar(
        content: ListenableBuilder(
          listenable: provider,
          builder: (context, _) {
            if (provider.data.isDownloading) {
              final progress = (provider.data.downloadProgress * 100).toInt();
              return Row(
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(l10n.filesDownloadProgress(progress))),
                ],
              );
            }
            return Text(l10n.filesDownloadSuccess);
          },
        ),
        duration: const Duration(seconds: 30),
        action: SnackBarAction(
          label: l10n.commonCancel,
          onPressed: () => provider.cancelDownload(),
        ),
      ),
    );

    provider.downloadFile(file).then((savePath) {
      if (savePath != null && context.mounted) {
        SnackBarUtils.showSuccess(context, l10n.filesDownloadSuccess,
            action: SnackBarAction(
              label: l10n.commonConfirm,
              onPressed: () {},
            ));
      }
    }).catchError((e, stackTrace) async {
      appLogger.eWithPackage(
        'files_page',
        '_startDownload: 下载失败',
        error: e,
        stackTrace: stackTrace,
      );
      if (!context.mounted) return;
      final errorMsg = e.toString();
      if (errorMsg.contains('cancelled')) {
        SnackBarUtils.showInfo(context, l10n.filesDownloadCancelled);
      } else {
        SnackBarUtils.showErrorWithDebugDetails(context, l10n.filesDownloadFailed, error: e, stackTrace: stackTrace);
      }
    });
  }

  Future<void> _toggleFavorite(
    BuildContext context,
    FilesProvider provider,
    FileInfo file,
    AppLocalizations l10n,
  ) async {
    appLogger.dWithPackage('files_page', '_toggleFavorite: path=${file.path}');
    final isFavorite = provider.data.isFavorite(file.path);

    // Already favorited — show info and return early. The server returns an
    // error for duplicate favorites, so we avoid the round-trip.
    if (isFavorite) {
      if (context.mounted) {
        SnackBarUtils.showInfo(context, l10n.filesFavoritesAdded);
      }
      return;
    }

    try {
      await provider.addToFavorites(file);
      if (context.mounted) {
        SnackBarUtils.showSuccess(context, l10n.filesFavoritesAdded);
      }
    } on DioException catch (e) {
      appLogger.eWithPackage('files_page', '_toggleFavorite: 失败', error: e);
      if (!context.mounted) return;
      final errorMsg = e.response?.data?.toString() ?? e.message ?? '';
      // Server returns "已收藏" / "already" for duplicate favorites — treat as
      // success rather than showing an error to the user.
      if (errorMsg.contains('已收藏') || errorMsg.contains('already')) {
        SnackBarUtils.showInfo(context, l10n.filesFavoritesAdded);
      } else {
        SnackBarUtils.showErrorWithDebugDetails(context, l10n.filesFavoritesLoadFailed, error: e);
      }
    } catch (e, stackTrace) {
      appLogger.eWithPackage(
        'files_page',
        '_toggleFavorite: 失败',
        error: e,
        stackTrace: stackTrace,
      );
      if (!context.mounted) return;
      final errorMsg = e.toString();
      // Same duplicate-favorite handling for non-Dio exceptions.
      if (errorMsg.contains('已收藏') || errorMsg.contains('already')) {
        SnackBarUtils.showInfo(context, l10n.filesFavoritesAdded);
      } else {
        SnackBarUtils.showErrorWithDebugDetails(context, l10n.filesFavoritesLoadFailed, error: e, stackTrace: stackTrace);
      }
    }
  }
}
