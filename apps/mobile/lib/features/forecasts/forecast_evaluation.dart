import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../presentation/widgets.dart';

class ForecastEvaluation {
  final bool h2oSelected;
  final String candidate, runId;
  final double modelError, persistenceError;

  ForecastEvaluation.fromJson(Json json)
    : h2oSelected = json['selected_on_synthetic_validation'] == 'h2o_automl',
      candidate = json['h2o_candidate'] as String,
      runId = (json['training_run_id'] ?? json['mlflow_run_id']) as String,
      modelError = _error(json, 'test_selected'),
      persistenceError = _error(json, 'test_persistence') {
    if (json['data_kind'] != 'DEMO' ||
        json['status'] != 'experimental_synthetic_training' ||
        json['horizon_days'] != 7 ||
        json['target_kind'] != 'filling_rate_pct' ||
        ![
          'h2o_automl',
          'persistence',
        ].contains(json['selected_on_synthetic_validation'])) {
      throw const FormatException('Évaluation H2O DEMO incompatible.');
    }
  }

  static double _error(Json json, String split) {
    final metrics = json['metrics_synthetic_only'] as Json;
    final value = decimal((metrics[split] as Json)['mae_pp']);
    if (value == null || value < 0) {
      throw const FormatException('Erreur moyenne invalide.');
    }
    return value;
  }
}

class ForecastEvaluationCard extends StatelessWidget {
  final ForecastEvaluation result;
  final String title;
  const ForecastEvaluationCard(
    this.result, {
    super.key,
    this.title = 'Évaluation sur données synthétiques',
  });

  @override
  Widget build(BuildContext context) => SectionCard(
    title: title,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const KindBadge(DataKind.demo),
        const SizedBox(height: 8),
        const Text(
          'Cible · Taux de remplissage à J+7 sur des barrages fictifs.',
        ),
        Text(
          'Modèle retenu · ${result.h2oSelected ? 'H2O AutoML' : 'Persistance'}',
        ),
        Text('Candidat H2O · ${result.candidate}'),
        Text('Erreur sur le test · ${_points(result.modelError)}'),
        Text('Référence, dernier taux · ${_points(result.persistenceError)}'),
        ExpansionTile(
          title: const Text('Run MLflow'),
          children: [SelectableText(result.runId)],
        ),
      ],
    ),
  );

  String _points(double value) =>
      '${value.toStringAsFixed(3).replaceAll('.', ',')} points de pourcentage';
}
