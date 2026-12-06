import 'package:flutter/material.dart';

import '../algorithms/quiz.dart';
import '../widgets/section_card.dart';

class QuizResultScreen extends StatelessWidget {
  const QuizResultScreen({super.key, required this.result});
  final QuizResult result;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Quiz results')),
      body: SafeArea(
        child: ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: result.total + 2,
          itemBuilder: (context, index) {
            if (index == 0) {
              return SectionCard(
                highlighted: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${result.correct} of ${result.total} correct',
                      style: text.headlineMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${(result.correct * 100 / result.total).round()}% accuracy',
                    ),
                  ],
                ),
              );
            }
            if (index == result.total + 1) {
              return FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Back to Today'),
              );
            }
            final answer = result.answers[index - 1];
            return Card(
              child: ListTile(
                leading: Icon(
                  answer.isCorrect
                      ? Icons.check_circle_outline
                      : Icons.cancel_outlined,
                ),
                title: Text(answer.question.word.english),
                subtitle: Text(
                  answer.isCorrect
                      ? '${answer.correct} · Correct'
                      : 'Your answer: ${answer.selected}\nCorrect answer: ${answer.correct}',
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
