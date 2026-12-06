import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../algorithms/quiz.dart';
import '../viewmodels/learning_view_model.dart';
import '../viewmodels/quiz_view_model.dart';
import '../widgets/section_card.dart';
import '../widgets/status_panel.dart';
import 'quiz_result_screen.dart';

class QuizScreen extends StatelessWidget {
  const QuizScreen({super.key, required this.questions});
  final List<QuizQuestion> questions;

  @override
  Widget build(BuildContext context) {
    if (questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Quiz')),
        body: const StatusPanel(
          icon: Icons.quiz_outlined,
          title: 'More vocabulary needed',
          message: 'Choose a larger deck or try typing practice.',
        ),
      );
    }
    return ChangeNotifierProvider(
      create: (_) => QuizViewModel(questions),
      child: const _QuizBody(),
    );
  }
}

class _QuizBody extends StatefulWidget {
  const _QuizBody();

  @override
  State<_QuizBody> createState() => _QuizBodyState();
}

class _QuizBodyState extends State<_QuizBody> {
  bool _saving = false;

  Future<void> _finish(QuizViewModel quiz) async {
    if (_saving) return;
    final result = quiz.finish();
    setState(() => _saving = true);
    final model = context.read<LearningViewModel>();
    final saved = await runUiAction(context, () => model.saveQuiz(result));
    if (!mounted) return;
    if (!saved) {
      setState(() => _saving = false);
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => QuizResultScreen(result: result)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final quiz = context.watch<QuizViewModel>();
    final question = quiz.question;
    final selected = quiz.selected;
    final total = quiz.questions.length;
    final text = Theme.of(context).textTheme;

    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(title: const Text('Quiz')),
        body: SafeArea(
          child: ListView(
            key: ValueKey(quiz.questionNumber),
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Question ${quiz.questionNumber} of $total',
                style: text.titleMedium,
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value:
                    (quiz.questionNumber - (selected == null ? 1 : 0)) / total,
                semanticsLabel: 'Questions answered',
              ),
              const SizedBox(height: 20),
              SectionCard(
                highlighted: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      question.reverse
                          ? 'Choose the English word'
                          : 'Choose the Turkish meaning',
                    ),
                    const SizedBox(height: 6),
                    Text(question.prompt, style: text.headlineSmall),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              for (var index = 0; index < question.options.length; index++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: OutlinedButton.icon(
                    onPressed: selected == null
                        ? () => quiz.select(index)
                        : null,
                    icon: Icon(
                      selected == null
                          ? Icons.circle_outlined
                          : index == question.correctIndex
                          ? Icons.check_circle_outline
                          : index == selected
                          ? Icons.cancel_outlined
                          : Icons.circle_outlined,
                    ),
                    label: Text(question.options[index]),
                  ),
                ),
              if (selected != null)
                Semantics(
                  liveRegion: true,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      selected == question.correctIndex
                          ? 'Correct!'
                          : 'Correct answer: ${question.options[question.correctIndex]}',
                    ),
                  ),
                ),
              FilledButton(
                onPressed: selected == null || _saving
                    ? null
                    : quiz.isLast
                    ? () => _finish(quiz)
                    : quiz.advance,
                child: Text(
                  _saving
                      ? 'Saving…'
                      : quiz.isLast
                      ? 'See results'
                      : 'Next question',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
