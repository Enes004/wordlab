import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/learning_view_model.dart';
import '../widgets/section_card.dart';
import 'flashcard_screen.dart';
import 'collections_screen.dart';
import 'quiz_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final model = context.watch<LearningViewModel>();
    final text = Theme.of(context).textTheme;
    final today = model.stats.reviewsToday;
    final goal = model.profile.dailyGoal;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Text(
          model.profile.name.isEmpty
              ? 'Ready to practice?'
              : 'Hi, ${model.profile.name}',
          style: text.headlineMedium,
        ),
        const SizedBox(height: 18),
        SectionCard(
          highlighted: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.flag_outlined,
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(child: Text('Daily goal')),
                ],
              ),
              const SizedBox(height: 6),
              Text('$today / $goal reviews', style: text.headlineSmall),
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: model.goalProgress,
                semanticsLabel: 'Daily review goal',
                borderRadius: BorderRadius.circular(8),
                minHeight: 8,
              ),
              if (today >= goal) ...[
                const SizedBox(height: 8),
                const Text('Daily goal complete'),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Flashcards', style: text.titleLarge),
              const SizedBox(height: 6),
              Text(
                model.dueCount == 0
                    ? 'No words are due right now.'
                    : '${model.dueCount} ${model.dueCount == 1 ? 'word' : 'words'} ready to review',
              ),
              const SizedBox(height: 12),
              FilledButton.tonalIcon(
                onPressed: model.dueCount == 0
                    ? null
                    : () {
                        final deck = model.reviewDeck();
                        Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => FlashcardScreen(deck: deck),
                          ),
                        );
                      },
                icon: const Icon(Icons.style_outlined),
                label: const Text('Review flashcards'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Multiple-choice quiz', style: text.titleLarge),
              const SizedBox(height: 6),
              const Text('Match English words to their Turkish meanings.'),
              const SizedBox(height: 12),
              FilledButton.tonalIcon(
                onPressed: () {
                  final questions = model.newQuiz();
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => QuizScreen(questions: questions),
                    ),
                  );
                },
                icon: const Icon(Icons.quiz_outlined),
                label: const Text('Start quiz'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text('Learning progress', style: text.titleLarge),
        const SizedBox(height: 8),
        Text(
          '${model.words.where((word) => word.mastered).length} of ${model.words.length} words mastered',
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: model.words.isEmpty
              ? 0
              : model.words.where((word) => word.mastered).length /
                    model.words.length,
          semanticsLabel: 'Mastered vocabulary',
        ),
        if (model.collections.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text('Recent collections', style: text.titleLarge),
          const SizedBox(height: 8),
          for (final collection in model.collections.take(3))
            CollectionTile(collection: collection),
        ],
      ],
    );
  }
}
