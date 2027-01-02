import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/phonetic_display_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/word_model.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../../data/repositories/word_repository.dart';
import '../../widgets/app_ui.dart';
import '../../../../l10n/app_text.dart';

/// 单词笔记编辑页面
/// 笔记关联到单词上，在学习过程中也能看到
class WordNoteScreen extends ConsumerStatefulWidget {
  final WordModel word;

  const WordNoteScreen({super.key, required this.word});

  @override
  ConsumerState<WordNoteScreen> createState() => _WordNoteScreenState();
}

class _WordNoteScreenState extends ConsumerState<WordNoteScreen> {
  final TextEditingController _noteController = TextEditingController();
  final WordRepository _wordRepository = WordRepository();
  final SettingsRepository _settingsRepository = SettingsRepository();
  bool _isSaving = false;
  String _ttsVoice = 'us';

  @override
  void initState() {
    super.initState();
    _noteController.text = widget.word.note ?? '';
    _loadTtsVoice();
  }

  Future<void> _loadTtsVoice() async {
    final voice = await _settingsRepository.getSettingWithDefault('tts_voice');
    if (mounted) {
      setState(() => _ttsVoice = voice.isNotEmpty ? voice : 'us');
    }
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final trimmed = _noteController.text.trim();
    final note = trimmed.isEmpty ? null : trimmed;

    setState(() => _isSaving = true);
    final success = await _wordRepository.updateNote(widget.word.term, note);
    setState(() => _isSaving = false);

    if (success && mounted) {
      Navigator.pop(context, true);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('保存失败'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final word = widget.word;

    return AppSubPageScaffold(
      title: tr('笔记'),
      trailing: _isSaving
          ? const Padding(
              padding: EdgeInsets.only(right: 8),
              child: CupertinoActivityIndicator(radius: 8),
            )
          : TextButton(
              onPressed: _save,
              child: Text(
                tr('保存'),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 单词信息卡片（只读）
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    word.term,
                    style: theme.textTheme.headlineMedium,
                  ),
                  if (word.phonetic != null && word.phonetic!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        getListPhoneticText(
                          ttsVoice: _ttsVoice,
                          phonetic: word.phonetic,
                          phoneticUs: word.phoneticUs,
                          useBracket: ref.watch(phoneticDisplayProvider),
                        ),
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: AppTheme.textSecondary(context),
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    word.definition.replaceAll(r'\n', '\n'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textSecondary(context),
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // 笔记输入区
            AppSectionHeader(
              tr('笔记'),
              padding: EdgeInsets.fromLTRB(4, 4, 4, 8),
            ),
            Expanded(
              child: TextField(
                controller: _noteController,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontSize: 15,
                  height: 1.5,
                ),
                decoration: InputDecoration(
                  hintText: tr('记录你对这个单词的理解、记忆技巧、同义词辨析...'),
                  fillColor: AppTheme.surface(context),
                  contentPadding: const EdgeInsets.all(16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
