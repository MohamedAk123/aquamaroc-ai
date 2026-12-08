import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/api_client.dart';
import '../../domain/models.dart';
import '../../presentation/widgets.dart';
import '../forecasts/forecast_evaluation.dart';

class ExperimentsScreen extends StatefulWidget {
  final ApiClient api;
  const ExperimentsScreen({super.key, required this.api});

  @override
  State<ExperimentsScreen> createState() => _ExperimentsScreenState();
}

class _ExperimentsScreenState extends State<ExperimentsScreen> {
  late final Future<_FlamlReport> flaml = _loadFlaml();
  late Future<ForecastEvaluation?> h2o = _loadH2o();

  Future<_FlamlReport> _loadFlaml() async => _FlamlReport.fromJson(
    jsonDecode(await rootBundle.loadString('assets/flaml-demo.json')) as Json,
  );

  Future<ForecastEvaluation?> _loadH2o() async {
    final report = await widget.api.get('/demo/forecast');
    return report['status'] == 'unavailable'
        ? null
        : ForecastEvaluation.fromJson(report);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Carnet des expériences IA')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Notice(
            'DEMO · Résultats synthétiques. Les deux expériences évaluent des cibles différentes.',
          ),
          FutureBuilder<_FlamlReport>(
            future: flaml,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              final result = snapshot.data;
              if (result == null) {
                return const Notice(
                  'Rapport FLAML indisponible.',
                  warning: true,
                );
              }
              return _FlamlCard(result);
            },
          ),
          FutureBuilder<ForecastEvaluation?>(
            future: h2o,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Notice(
                  'Rapport H2O momentanément inaccessible.',
                  warning: true,
                  action: TextButton(
                    onPressed: () => setState(() => h2o = _loadH2o()),
                    child: const Text('Réessayer'),
                  ),
                );
              }
              final result = snapshot.data;
              if (result == null) {
                return const Notice('Rapport H2O indisponible sur ce serveur.');
              }
              return ForecastEvaluationCard(result, title: 'H2O AutoML');
            },
          ),
        ],
      ),
    ),
  );
}

const _candidateNames = {
  'catboost': 'CatBoost',
  'xgboost': 'XGBoost',
  'lgbm': 'LightGBM',
};

class _FlamlReport {
  final String version, selected;
  final int training, validation, test;
  final List<MapEntry<String, num>> scores;
  final num testError, referenceError;

  _FlamlReport.fromJson(Json json)
    : version = (json['versions'] as Json)['flaml'] as String,
      selected = json['selected_estimator'] as String,
      training = _rows(json, 'train'),
      validation = _rows(json, 'validation'),
      test = _rows(json, 'test'),
      scores =
          (json['validation_mae_mm3'] as Json)
              .cast<String, num>()
              .entries
              .toList()
            ..sort((left, right) => left.value.compareTo(right.value)),
      testError = _error(json, 'flaml'),
      referenceError = _error(json, 'persistence') {
    if (json['data_kind'] != 'DEMO' ||
        json['target'] != 'inflow_mm3' ||
        !_candidateNames.containsKey(selected) ||
        scores.any((item) => !item.value.isFinite || item.value < 0)) {
      throw const FormatException('Rapport FLAML incompatible.');
    }
  }

  static int _rows(Json json, String split) =>
      ((json['splits'] as Json)[split] as Json)['rows'] as int;
  static double _error(Json json, String row) {
    final value = decimal(
      ((json['test_metrics'] as Json)[row] as Json)['mae_mm3'],
    );
    if (value == null || value < 0) {
      throw const FormatException('Erreur moyenne invalide.');
    }
    return value;
  }
}

class _FlamlCard extends StatelessWidget {
  final _FlamlReport result;
  const _FlamlCard(this.result);

  @override
  Widget build(BuildContext context) => SectionCard(
    title: 'FLAML ${result.version}',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const KindBadge(DataKind.demo),
        const SizedBox(height: 8),
        const Text(
          'Cible · Apport journalier estimé sur un barrage fictif. Données de pluie, fonte et apport de la veille.',
        ),
        Text(
          '${result.training} jours d’entraînement · ${result.validation} de validation · ${result.test} de test',
        ),
        Text('Modèle retenu · ${_candidateNames[result.selected]}'),
        Text('Erreur sur le test · ${_volume(result.testError)}'),
        Text(
          'Référence, apport de la veille · ${_volume(result.referenceError)}',
        ),
        ExpansionTile(
          title: const Text('Résultats de validation FLAML'),
          children: [
            for (final item in result.scores)
              ListTile(
                title: Text(_candidateNames[item.key] ?? item.key),
                subtitle: Text(_volume(item.value, 4)),
              ),
          ],
        ),
      ],
    ),
  );

  String _volume(num value, [int digits = 3]) =>
      '${value.toStringAsFixed(digits).replaceAll('.', ',')} Mm³';
}
