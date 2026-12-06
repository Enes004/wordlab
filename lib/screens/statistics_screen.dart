import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/learning_view_model.dart';
import '../widgets/section_card.dart';

class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final model = context.watch<LearningViewModel>();
    final stats = model.stats;
    final accuracy = stats.quizAnswers == 0
        ? '—'
        : '${(100 * stats.correctAnswers / stats.quizAnswers).toStringAsFixed(1)}%';
    final metrics = [
      ('Words in library', '${model.words.length}', Icons.menu_book_outlined),
      (
        'Favorites',
        '${model.words.where((word) => word.favorite).length}',
        Icons.star_outline,
      ),
      ('Flashcard reviews', '${stats.totalReviews}', Icons.replay),
      ('Quiz accuracy', accuracy, Icons.check_circle_outline),
    ];

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 240,
        mainAxisExtent:
            135 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0),
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: metrics.length + 1,
      itemBuilder: (context, index) {
        if (index == metrics.length) {
          return SectionCard(
            child: Text(
              stats.quizAnswers == 0
                  ? 'Complete a quiz to see your accuracy.'
                  : '${stats.correctAnswers} correct out of ${stats.quizAnswers} quiz answers.',
            ),
          );
        }
        final (label, value, icon) = metrics[index];
        return SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              Text(value, style: Theme.of(context).textTheme.headlineSmall),
              Flexible(child: Text(label)),
            ],
          ),
        );
      },
    );
  }
}
