import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/screens/profile/reviews/question_card.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:material_ui/material_ui.dart';

/// Вкладка «Вопросы» (мои вопросы: фильтр, поиск, карточки).
class QuestionsTab extends StatefulWidget {
  /// Создаёт вкладку «Вопросы».
  const QuestionsTab({super.key});

  @override
  State<QuestionsTab> createState() => _QuestionsTabState();
}

class _QuestionsTabState extends State<QuestionsTab> {
  static const _logTag = 'QuestionsTab';

  List<Map<String, dynamic>> _questions = [];
  bool _isLoading = true;
  String _filter = 'all';
  String _search = '';

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    setState(() => _isLoading = true);

    final params = <String, String>{'filter': _filter};
    if (_search.isNotEmpty) params['search'] = _search;
    final uri = Uri.https('', '/api/questions/my', params);

    final result = await ApiService.get('${uri.path}?${uri.query}');

    if (!mounted) return;

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadQuestions failed: ${result.errorOrNull?.message}',
      );
      setState(() => _isLoading = false);
      return;
    }

    final data = result.valueOrNull?['data'];
    if (data is! Map) {
      setState(() => _isLoading = false);
      return;
    }

    final questionsRaw = data['questions'];

    setState(() {
      _questions = questionsRaw is List
          ? questionsRaw.whereType<Map<String, dynamic>>().toList()
          : <Map<String, dynamic>>[];
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: Row(
            children: [
              GestureDetector(
                onTap: _showFilterMenu,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: context.colors.surfaceAlt,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: context.colors.border),
                  ),
                  child: Row(
                    children: [
                      Text(
                        _filter == 'all'
                            ? 'Все вопросы'
                            : _filter == 'with_answer'
                            ? 'С ответом'
                            : 'Без ответа',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.arrow_drop_down,
                        size: 18,
                        color: context.colors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  height: 42,
                  decoration: BoxDecoration(
                    color: context.colors.surfaceAlt,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: context.colors.border),
                  ),
                  child: TextField(
                    onSubmitted: (value) {
                      _search = value;
                      _loadQuestions();
                    },
                    decoration: InputDecoration(
                      hintText: 'Поиск по товарам...',
                      hintStyle: TextStyle(
                        fontSize: 14,
                        color: context.colors.textMuted,
                      ),
                      prefixIcon: Icon(
                        Icons.search,
                        size: 18,
                        color: context.colors.brand,
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _isLoading
              ? Center(
                  child: CircularProgressIndicator(color: context.colors.brand),
                )
              : _questions.isEmpty
              ? Center(
                  child: Text(
                    'Вопросы не найдены',
                    style: TextStyle(color: context.colors.textMuted),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 100),
                  itemCount: _questions.length,
                  itemBuilder: (context, index) =>
                      QuestionCard(q: _questions[index]),
                ),
        ),
      ],
    );
  }

  void _showFilterMenu() {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            _buildFilterOption('Все вопросы', 'all'),
            _buildFilterOption('С ответом', 'with_answer'),
            _buildFilterOption('Без ответа', 'without_answer'),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterOption(String label, String value) {
    return GestureDetector(
      onTap: () {
        Navigator.pop(context);
        setState(() => _filter = value);
        _loadQuestions();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        decoration: BoxDecoration(
          color: _filter == value
              ? context.colors.brandLight
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: _filter == value
                    ? FontWeight.w600
                    : FontWeight.w400,
                color: _filter == value
                    ? context.colors.brand
                    : context.colors.textPrimary,
              ),
            ),
            if (_filter == value) const Spacer(),
            if (_filter == value)
              Icon(Icons.check, color: context.colors.brand, size: 20),
          ],
        ),
      ),
    );
  }
}

/// 🔥 Shimmer-скелетон карточки отзыва.
