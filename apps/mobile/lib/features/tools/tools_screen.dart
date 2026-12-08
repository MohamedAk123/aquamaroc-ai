import 'package:material_ui/material_ui.dart';

import '../../data/api_client.dart';
import '../../domain/models.dart';
import '../../presentation/widgets.dart';
import 'basin_period_screen.dart';
import 'exercise_screen.dart';
import 'experiments_screen.dart';

class ToolsScreen extends StatelessWidget {
  final ApiClient api;
  final Catalog catalog;
  const ToolsScreen({super.key, required this.api, required this.catalog});

  @override
  Widget build(BuildContext context) {
    final items = <(String, String, IconData, WidgetBuilder)>[
      (
        'Chronologie des barrages',
        'Rejouer les relevés d’un mois.',
        Icons.play_circle_outline,
        (_) => BasinPeriodScreen(api: api, catalog: catalog, bulletin: false),
      ),
      (
        'Bulletin mensuel',
        'Comparer les réserves et copier le bulletin.',
        Icons.article_outlined,
        (_) => BasinPeriodScreen(api: api, catalog: catalog, bulletin: true),
      ),
      (
        'Carnet des expériences IA',
        'Voir les résultats FLAML et H2O sur données synthétiques.',
        Icons.science_outlined,
        (_) => ExperimentsScreen(api: api),
      ),
      (
        'Exercice d’annonce',
        'Prévisualiser une bannière et un SMS.',
        Icons.campaign_outlined,
        (_) => const ExerciseScreen(),
      ),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Outils d’analyse')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final (title, description, icon, builder) in items)
              Card(
                child: ListTile(
                  leading: Icon(icon, color: water),
                  title: Text(title),
                  subtitle: Text(description),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () =>
                      Navigator.of(context)
                          .push<void>(MaterialPageRoute(builder: builder)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
