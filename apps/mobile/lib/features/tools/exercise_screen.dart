import 'package:material_ui/material_ui.dart';

import '../../presentation/widgets.dart';

const _french = (
  badge: 'EXERCICE UNIQUEMENT',
  heading: 'Simulation de montée des eaux',
  zones: ['Douar fictif A', 'Quartier fictif B', 'Zone fictive en aval'],
  durations: ['30 minutes', '1 heure', '2 heures'],
  instructions: [
    'Éloignez-vous des berges de l’oued.',
    'Ne traversez pas les routes inondées, même à pied.',
    'Évitez les zones basses.',
  ],
);
const _darija = (
  badge: 'تمرين فقط',
  heading: 'محاكاة ديال ارتفاع منسوب الما',
  zones: ['دوّار خيالي أ', 'حي خيالي ب', 'منطقة خيالية تحت السد'],
  durations: ['نص ساعة', 'ساعة وحدة', 'جوج سوايع'],
  instructions: [
    'بعدو على جناب الواد.',
    'ما تدوزوش من الطرقان اللي غمرها الما، حتى على رجليكم.',
    'بعدو على البلايص الواطية.',
  ],
);

class ExerciseScreen extends StatefulWidget {
  const ExerciseScreen({super.key});

  @override
  State<ExerciseScreen> createState() => _ExerciseScreenState();
}

class _ExerciseScreenState extends State<ExerciseScreen> {
  int zone = 0, duration = 0, instruction = 0, language = 0;

  Widget _choice(
    String label,
    List<String> options,
    int value,
    ValueChanged<int> select,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: DropdownButtonFormField<int>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final (index, option) in options.indexed)
          DropdownMenuItem(
            value: index,
            child: Text(option, maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (next) {
        if (next != null) setState(() => select(next));
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    final messages = language == 1 ? _darija : _french;
    final direction = language == 1 ? TextDirection.rtl : TextDirection.ltr;
    final text =
        '${messages.zones[zone]} · ${messages.durations[duration]}. ${messages.instructions[instruction]}';
    return Scaffold(
      appBar: AppBar(title: const Text('Simulateur d’annonce')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Notice(
              'EXERCICE · Zone fictive. Les aperçus restent dans cette page.',
              warning: true,
            ),
            SectionCard(
              title: 'Scénario de l’exercice',
              child: Column(
                children: [
                  _choice(
                    'Zone fictive',
                    _french.zones,
                    zone,
                    (next) => zone = next,
                  ),
                  _choice(
                    'Durée de l’exercice',
                    _french.durations,
                    duration,
                    (next) => duration = next,
                  ),
                  _choice(
                    'Consigne',
                    _french.instructions,
                    instruction,
                    (next) => instruction = next,
                  ),
                  _choice(
                    'Langue du message',
                    const ['Français', 'Darija'],
                    language,
                    (next) => language = next,
                  ),
                ],
              ),
            ),
            SectionCard(
              title: 'Aperçu de la bannière',
              child: Directionality(
                textDirection: direction,
                child: Notice(
                  '${messages.badge}\n${messages.heading}\n$text',
                  warning: true,
                ),
              ),
            ),
            SectionCard(
              title: 'Aperçu du SMS',
              child: Directionality(
                textDirection: direction,
                child: Text(
                  '${messages.badge} — $text',
                  textAlign: TextAlign.start,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
