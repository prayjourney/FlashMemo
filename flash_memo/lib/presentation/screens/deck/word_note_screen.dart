import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/phonetic_display_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/logger.dart';
import '../../../data/models/word_model.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../../data/repositories/word_repository.dart';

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
    final success = await _wordRepository.updateNote(widget.word.id, note);
    setState(() => _isSaving = false);

    if (success && mounted) {
      Navigator.pop(context, true);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('保存失败')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    final word = widget.word;

    return Scaffold(
      appBar: AppBar(
        title: const Text('笔记'),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _save,
            child: _isSaving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('保存'),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 单词信息卡片（只读）
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    word.term,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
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
                        style: TextStyle(
                          fontSize: 14,
                          color: isLight
                              ? AppTheme.lightTextSecondary
                              : AppTheme.darkTextSecondary,
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    word.definition.replaceAll(r'\n', '\n'),
                    style: TextStyle(
                      fontSize: 15,
                      color: isLight
                          ? AppTheme.lightTextSecondary
                          : AppTheme.darkTextSecondary,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            // 笔记输入区
            Text(
              '笔记',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: isLight
                    ? AppTheme.lightTextPrimary
                    : AppTheme.darkTextPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: TextField(
                controller: _noteController,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                decoration: InputDecoration(
                  hintText: '记录你对这个单词的理解、记忆技巧、同义词辨析...',
                  hintStyle: TextStyle(
                    color: isLight
                        ? AppTheme.lightTextSecondary.withOpacity(0.5)
                        : AppTheme.darkTextSecondary.withOpacity(0.5),
                  ),
                  filled: true,
                  fillColor: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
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
