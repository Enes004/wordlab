import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/learning_view_model.dart';
import '../widgets/section_card.dart';
import 'collections_screen.dart';
import 'word_detail_screen.dart';

class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final model = context.watch<LearningViewModel>();
    final stats = model.stats;
    final mastered = model.words.where((word) => word.mastered).length;
    final newWords = model.words
        .where((word) => word.intervalDays == null)
        .length;
    final difficult = model.words.where((word) => word.misses > 0).toList()
      ..sort((a, b) => b.misses.compareTo(a.misses));
    final ratio = stats.quizAccuracy;
    final accuracy = ratio == null
        ? '—'
        : '${(100 * ratio).toStringAsFixed(1)}%';
    final now = DateTime.now();
    final week = [
      for (var offset = 6; offset >= 0; offset--)
        DateTime(now.year, now.month, now.day - offset),
    ];
    final total = week.fold(
      0,
      (sum, date) => sum + (stats.activity[date] ?? 0),
    );
    final text = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Text('Learning activity', style: text.headlineSmall),
        const SizedBox(height: 8),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${stats.streak} day streak', style: text.titleLarge),
              Text(
                '${stats.activity[week.last] ?? 0} today · $total in the last 7 days',
              ),
              const SizedBox(height: 8),
              const Text(
                'Activity counts card reviews, finished quizzes and submitted typing or listening answers.',
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final day in week)
                    Chip(
                      label: Text(
                        '${day.day}/${day.month} · ${stats.activity[day] ?? 0}',
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.check_circle_outline),
          title: const Text('Quiz accuracy'),
          subtitle: Text(
            '${stats.correctAnswers} correct out of ${stats.quizAnswers} quiz answers',
          ),
          trailing: Text(accuracy, style: text.titleLarge),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.replay),
          title: const Text('Flashcard reviews'),
          trailing: Text('${stats.totalReviews}'),
        ),
        const Divider(),
        Text('Vocabulary progress', style: text.titleLarge),
        Text(
          '$newWords new · ${model.words.length - newWords - mastered} learning · $mastered mastered',
        ),
        const Text(
          'Mastered means the current review interval is at least 21 days.',
        ),
        const SizedBox(height: 12),
        if (model.collections.isNotEmpty) ...[
          Text('Collection progress', style: text.titleLarge),
          for (final collection in model.collections)
            CollectionTile(collection: collection),
          const SizedBox(height: 12),
        ],
        Text('Difficult words', style: text.titleLarge),
        if (difficult.isEmpty) const Text('No mistakes recorded yet.'),
        for (final word in difficult.take(10))
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(word.english),
            subtitle: Text(word.turkish),
            trailing: Text('${word.misses} misses'),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => WordDetailScreen(id: word.id),
              ),
            ),
          ),
        const SizedBox(height: 18),
        _ReviewCalendar(reviews: stats.reviewsByDay),
      ],
    );
  }
}

class _ReviewCalendar extends StatefulWidget {
  const _ReviewCalendar({required this.reviews});
  final Map<DateTime, int> reviews;

  @override
  State<_ReviewCalendar> createState() => _ReviewCalendarState();
}

class _ReviewCalendarState extends State<_ReviewCalendar> {
  final _today = DateTime.now();
  late DateTime _month = DateTime(_today.year, _today.month);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final locale = MaterialLocalizations.of(context);
    final count = DateTime(_month.year, _month.month + 1, 0).day;
    final offset = _month.weekday - 1;
    return SectionCard(
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous month',
                icon: const Icon(Icons.chevron_left),
                onPressed: () => setState(
                  () => _month = DateTime(_month.year, _month.month - 1),
                ),
              ),
              Expanded(
                child: Text(
                  locale.formatMonthYear(_month),
                  textAlign: TextAlign.center,
                ),
              ),
              IconButton(
                tooltip: 'Next month',
                icon: const Icon(Icons.chevron_right),
                onPressed:
                    _month.month == _today.month && _month.year == _today.year
                    ? null
                    : () => setState(
                        () => _month = DateTime(_month.year, _month.month + 1),
                      ),
              ),
            ],
          ),
          const Text('Review calendar'),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final day in const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
                Expanded(child: Center(child: Text(day))),
            ],
          ),
          for (var start = 0; start < count + offset; start += 7)
            Row(
              children: [
                for (var column = 0; column < 7; column++)
                  Expanded(
                    child: _day(
                      start + column - offset + 1,
                      count,
                      scheme,
                      locale,
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _day(
    int day,
    int count,
    ColorScheme scheme,
    MaterialLocalizations locale,
  ) {
    if (day < 1 || day > count) return const SizedBox.shrink();
    final date = DateTime(_month.year, _month.month, day);
    final reviews = widget.reviews[date] ?? 0;
    final label = '${locale.formatFullDate(date)} · $reviews reviews';
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: Container(
          margin: const EdgeInsets.all(2),
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: reviews > 0
                ? scheme.primaryContainer
                : scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            '$day',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: reviews > 0 ? scheme.onPrimaryContainer : scheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
