import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/profile.dart';
import '../viewmodels/learning_view_model.dart';
import '../widgets/status_panel.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _goal;
  late Appearance _appearance;

  @override
  void initState() {
    super.initState();
    final profile = context.read<LearningViewModel>().profile;
    _name = TextEditingController(text: profile.name);
    _goal = TextEditingController(text: '${profile.dailyGoal}');
    _appearance = profile.appearance;
  }

  @override
  void dispose() {
    _name.dispose();
    _goal.dispose();
    super.dispose();
  }

  Future<void> _save(LearningViewModel model) async {
    if (!_form.currentState!.validate()) return;
    final profile = Profile(
      name: _name.text,
      dailyGoal: int.parse(_goal.text.trim()),
      appearance: _appearance,
    );
    final saved = await runUiAction(context, () => model.saveProfile(profile));
    if (mounted && saved) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Settings saved')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<LearningViewModel>();
    return Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text(
            'Your profile',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _name,
            maxLength: 40,
            decoration: const InputDecoration(labelText: 'Display name'),
          ),
          TextFormField(
            controller: _goal,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Daily review goal',
              helperText: 'Set a target of 1–100 flashcard reviews per day.',
            ),
            validator: (value) {
              final goal = int.tryParse(value?.trim() ?? '');
              return goal == null || goal < 1 || goal > 100
                  ? 'Enter a number from 1 to 100'
                  : null;
            },
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<Appearance>(
            initialValue: _appearance,
            decoration: const InputDecoration(labelText: 'Appearance'),
            items: const [
              DropdownMenuItem(
                value: Appearance.system,
                child: Text('Follow device'),
              ),
              DropdownMenuItem(value: Appearance.light, child: Text('Light')),
              DropdownMenuItem(value: Appearance.dark, child: Text('Dark')),
            ],
            onChanged: (value) => _appearance = value ?? _appearance,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: model.saving ? null : () => _save(model),
            child: Text(model.saving ? 'Saving…' : 'Save settings'),
          ),
        ],
      ),
    );
  }
}
