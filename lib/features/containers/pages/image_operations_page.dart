import 'package:flutter/material.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/container_models.dart';
import 'package:onepanel_client/data/repositories/orchestration_repository.dart';

/// Image build/push/save/tag operations page.
/// Mirrors frontend's container image operations.
class ImageOperationsPage extends StatefulWidget {
  const ImageOperationsPage({super.key});

  @override
  State<ImageOperationsPage> createState() => _ImageOperationsPageState();
}

class _ImageOperationsPageState extends State<ImageOperationsPage> {
  final _pushTagNameController = TextEditingController();
  final _pushTargetNameController = TextEditingController();
  final _saveTagNameController = TextEditingController();
  final _savePathController = TextEditingController();
  final _saveNameController = TextEditingController();
  final _tagSourceIdController = TextEditingController();
  final _tagTargetsController = TextEditingController();
  final _repository = OrchestrationRepository();

  List<ContainerRepo> _repos = const <ContainerRepo>[];
  int? _selectedRepoID;
  bool _isPushing = false;
  bool _isSaving = false;
  bool _isTagging = false;

  @override
  void initState() {
    super.initState();
    _loadRepos();
  }

  @override
  void dispose() {
    _pushTagNameController.dispose();
    _pushTargetNameController.dispose();
    _saveTagNameController.dispose();
    _savePathController.dispose();
    _saveNameController.dispose();
    _tagSourceIdController.dispose();
    _tagTargetsController.dispose();
    super.dispose();
  }

  Future<void> _loadRepos() async {
    try {
      final repos = await _repository.loadRepos();
      if (!mounted) {
        return;
      }
      setState(() {
        _repos = repos;
        _selectedRepoID = repos.isEmpty ? null : repos.first.id;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _repos = const <ContainerRepo>[]);
      }
    }
  }

  Future<void> _pushImage() async {
    final repoID = _selectedRepoID;
    if (repoID == null ||
        _pushTagNameController.text.trim().isEmpty ||
        _pushTargetNameController.text.trim().isEmpty) {
      return;
    }
    setState(() => _isPushing = true);
    try {
      await _repository.pushImage(
        ImagePush(
          taskID: DateTime.now().microsecondsSinceEpoch.toString(),
          repoID: repoID,
          tagName: _pushTagNameController.text.trim(),
          name: _pushTargetNameController.text.trim(),
        ),
      );
      if (mounted) {
        SnackBarUtils.showSuccess(context, context.l10n.imageOpsPushStarted);
      }
    } catch (_) {
      if (mounted) {
        SnackBarUtils.showError(context, context.l10n.imageOpsPushFailed);
      }
    } finally {
      if (mounted) setState(() => _isPushing = false);
    }
  }

  Future<void> _saveImage() async {
    if (_saveTagNameController.text.trim().isEmpty ||
        _savePathController.text.trim().isEmpty ||
        _saveNameController.text.trim().isEmpty) {
      return;
    }
    setState(() => _isSaving = true);
    try {
      await _repository.saveImage(
        ImageSave(
          taskID: DateTime.now().microsecondsSinceEpoch.toString(),
          tagName: _saveTagNameController.text.trim(),
          path: _savePathController.text.trim(),
          name: _saveNameController.text.trim(),
        ),
      );
      if (mounted) {
        SnackBarUtils.showSuccess(context, context.l10n.imageOpsImageSaved);
      }
    } catch (_) {
      if (mounted) {
        SnackBarUtils.showError(context, context.l10n.commonSaveFailed);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _tagImage() async {
    if (_tagSourceIdController.text.trim().isEmpty ||
        _tagTargetsController.text.trim().isEmpty) {
      return;
    }
    final targets = _tagTargetsController.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (targets.isEmpty) {
      return;
    }
    setState(() => _isTagging = true);
    try {
      await _repository.tagImage(
        ImageTag(
          sourceID: _tagSourceIdController.text.trim(),
          tags: targets,
        ),
      );
      if (mounted) {
        SnackBarUtils.showSuccess(context, context.l10n.imageOpsTagged);
      }
    } catch (_) {
      if (mounted) {
        SnackBarUtils.showError(context, context.l10n.imageOpsTagFailed);
      }
    } finally {
      if (mounted) setState(() => _isTagging = false);
    }
  }

  InputDecoration _decoration(String label) {
    return InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(title: Text(l10n.imageOpsTitle)),
      body: ListView(
        padding: AppDesignTokens.cardPadding,
        children: [
          Card(
            child: Padding(
              padding: AppDesignTokens.cardPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.imageOpsPushImage,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    initialValue: _selectedRepoID,
                    decoration: _decoration(l10n.containerImageRepo),
                    items: <DropdownMenuItem<int>>[
                      for (final repo in _repos)
                        DropdownMenuItem<int>(
                          value: repo.id,
                          child: Text(repo.name),
                        ),
                    ],
                    onChanged: (value) =>
                        setState(() => _selectedRepoID = value),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _pushTagNameController,
                    decoration: _decoration(l10n.containerImageTagName),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _pushTargetNameController,
                    decoration: _decoration(l10n.containerPushTargetName),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: _isPushing ? null : _pushImage,
                    icon: _isPushing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.upload),
                    label: Text(l10n.imageOpsPush),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: AppDesignTokens.cardPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.imageOpsSaveImage,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _saveTagNameController,
                    decoration: _decoration(l10n.containerImageTagName),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _savePathController,
                    decoration: _decoration(l10n.containerSavePath),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _saveNameController,
                    decoration: _decoration(l10n.containerSaveName),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.tonalIcon(
                    onPressed: _isSaving ? null : _saveImage,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.download),
                    label: Text(l10n.commonSave),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: AppDesignTokens.cardPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.imageOpsTagImage,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _tagSourceIdController,
                    decoration: _decoration(l10n.imageOpsSourceImage),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _tagTargetsController,
                    decoration: _decoration(l10n.containerImageTags),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.tonalIcon(
                    onPressed: _isTagging ? null : _tagImage,
                    icon: _isTagging
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.label),
                    label: Text(l10n.imageOpsTag),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
