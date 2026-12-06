import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/vocabulary_transfer.dart';
import '../viewmodels/learning_view_model.dart';
import '../widgets/status_panel.dart';

class TransferScreen extends StatefulWidget {
  const TransferScreen({super.key});

  @override
  State<TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends State<TransferScreen> {
  static const _files = MethodChannel('wordlab/files');
  final _paste = TextEditingController();
  ImportPreview? _preview;
  bool _busy = false;

  @override
  void dispose() {
    _paste.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    await runUiAction(
      context,
      action,
      failure:
          'The file operation failed. Check the selected file and try again.',
    );
    if (mounted) setState(() => _busy = false);
  }

  void _showPreview(String source, {bool pasted = false}) {
    setState(() => _preview = null);
    final preview = previewImport(
      source,
      context.read<LearningViewModel>().words,
      pasted: pasted,
    );
    setState(() => _preview = preview);
  }

  Future<void> _restore() async {
    final source = await _files.invokeMethod<String>('open');
    if (!mounted || source == null) return;
    final model = context.read<LearningViewModel>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Replace local data?'),
        content: const Text(
          'Restoring a backup replaces vocabulary, collections, settings and learning history on this device. Save a backup of current data first if you need it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await model.restore(source);
    if (mounted) {
      setState(() => _preview = null);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Backup restored')));
    }
  }

  Future<void> _export({required bool backup, required bool share}) async {
    final model = context.read<LearningViewModel>();
    final source = await (backup ? model.backup() : model.exportVocabulary());
    if (!mounted) return;
    await _files.invokeMethod<bool>(share ? 'share' : 'save', {
      'name': backup ? 'wordlab-backup.json' : 'wordlab-vocabulary.json',
      'text': source,
    });
  }

  @override
  Widget build(BuildContext context) {
    final preview = _preview;
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(title: const Text('Import & backup')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              FilledButton.tonalIcon(
                onPressed: _busy
                    ? null
                    : () => _run(() async {
                        final source = await _files.invokeMethod<String>(
                          'open',
                        );
                        if (mounted && source != null) _showPreview(source);
                      }),
                icon: const Icon(Icons.file_open_outlined),
                label: const Text('Select CSV or JSON'),
              ),
              TextButton(
                onPressed: _busy
                    ? null
                    : () => _run(() async {
                        await Clipboard.setData(
                          const ClipboardData(text: csvTemplate),
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('CSV template copied'),
                            ),
                          );
                        }
                      }),
                child: const Text('Copy CSV template'),
              ),
              TextField(
                controller: _paste,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Paste words',
                  hintText: 'apple | elma\npear | armut',
                ),
              ),
              OutlinedButton(
                onPressed: _busy
                    ? null
                    : () => _run(
                        () async => _showPreview(_paste.text, pasted: true),
                      ),
                child: const Text('Preview pasted words'),
              ),
              if (preview != null) ...[
                Text(
                  '${preview.entries.length} new words · ${preview.issues.length} skipped',
                ),
                if (preview.membershipUpdates.isNotEmpty)
                  Text(
                    '${preview.membershipUpdates.length} existing records will receive collection memberships.',
                  ),
                if (preview.collections.isNotEmpty)
                  Text('${preview.collections.length} collection records'),
                ExpansionTile(
                  initiallyExpanded: true,
                  title: const Text('Preview entries and validation'),
                  children: [
                    for (final issue in preview.issues.take(20))
                      ListTile(title: Text(issue)),
                    for (final entry in [
                      ...preview.entries,
                      ...preview.membershipUpdates,
                    ].take(20))
                      ListTile(
                        title: Text(entry.word.english),
                        subtitle: Text(entry.word.turkish),
                      ),
                    if (preview.entries.length +
                                preview.membershipUpdates.length >
                            20 ||
                        preview.issues.length > 20)
                      const ListTile(
                        title: Text(
                          'Showing up to 20 entries and 20 validation messages.',
                        ),
                      ),
                  ],
                ),
                FilledButton(
                  onPressed:
                      _busy ||
                          (preview.entries.isEmpty &&
                              preview.collections.isEmpty &&
                              preview.membershipUpdates.isEmpty)
                      ? null
                      : () => _run(() async {
                          await context.read<LearningViewModel>().importWords(
                            preview,
                          );
                          if (context.mounted) {
                            setState(() => _preview = null);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Import complete')),
                            );
                          }
                        }),
                  child: const Text('Confirm import'),
                ),
              ],
              const Divider(height: 32),
              for (final backup in [false, true])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    backup ? 'Full backup' : 'Vocabulary and collections',
                  ),
                  subtitle: Text(
                    backup
                        ? 'Includes learning progress and settings'
                        : 'JSON for vocabulary import',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: backup ? 'Save backup' : 'Save vocabulary',
                        onPressed: _busy
                            ? null
                            : () => _run(
                                () => _export(backup: backup, share: false),
                              ),
                        icon: const Icon(Icons.save_alt),
                      ),
                      IconButton(
                        tooltip: backup ? 'Share backup' : 'Share vocabulary',
                        onPressed: _busy
                            ? null
                            : () => _run(
                                () => _export(backup: backup, share: true),
                              ),
                        icon: const Icon(Icons.share_outlined),
                      ),
                    ],
                  ),
                ),
              OutlinedButton(
                onPressed: _busy ? null : () => _run(_restore),
                child: const Text('Restore backup'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
