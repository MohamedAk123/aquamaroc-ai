import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/api_client.dart';
import '../../data/official_observations.dart';
import '../../domain/models.dart';
import '../../domain/observed_period.dart';
import '../../presentation/widgets.dart';
import '../reservoirs/history_chart.dart';

class VariationScreen extends StatefulWidget {
  final ApiClient api;
  final Catalog catalog;
  const VariationScreen({super.key, required this.api, required this.catalog});

  @override
  State<VariationScreen> createState() => _VariationScreenState();
}

class _VariationScreenState extends State<VariationScreen> {
  late Future<_Study?> load = _load();

  Future<_Study?> _load() async {
    final payload = await widget.api.get('/data/variation-review');
    widget.api.checkMode(payload);
    if (payload['status'] != 'available') return null;
    return _Study.fromJson(payload['report'] as Map<String, dynamic>);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Variations inhabituelles · IA')),
    body: SafeArea(
      child: FutureBuilder<_Study?>(
        future: load,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Notice(
                  'Analyse momentanément inaccessible.',
                  warning: true,
                  action: TextButton(
                    onPressed: () => setState(() => load = _load()),
                    child: const Text('Réessayer'),
                  ),
                ),
              ),
            );
          }
          final study = snapshot.data;
          if (study == null) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Notice(
                'Aucun rapport IA ne correspond aux relevés du jeu actif.',
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SectionCard(
                title: 'Étude rétrospective · Isolation Forest',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${study.findings.length} variations à examiner sur ${study.analysedSamples} relevés officiels analysés.',
                    ),
                    Text('Du ${day(study.start)} au ${day(study.end)}'),
                    const SizedBox(height: 8),
                    const Text(
                      'Les écarts sur 1 et 7 jours sont comparés à l’historique du même barrage. Chaque signalement appelle une vérification des relevés et du contexte.',
                    ),
                  ],
                ),
              ),
              if (study.findings.isEmpty)
                const Notice('Aucun relevé au-delà du seuil de tri.'),
              for (final item in study.findings)
                SectionCard(
                  title: item.name,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${day(item.observedAt)}\n'
                        'Réserve : ${number(item.storage, 'Mm³')}\n'
                        'Écart sur 1 j : ${number(item.daily, 'Mm³')}\n'
                        'Écart sur 7 j : ${number(item.weekly, 'Mm³')}',
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.arrow_forward),
                        label: const Text('Voir la fiche'),
                        onPressed: () => Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (_) => _FindingScreen(
                              api: widget.api,
                              catalog: widget.catalog,
                              finding: item,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );
}

class _Study {
  final DateTime start, end;
  final int analysedSamples;
  final List<_Finding> findings;
  _Study.fromJson(Map<String, dynamic> json)
    : start = DateTime.parse(json['analysed_start'] as String),
      end = DateTime.parse(json['analysed_end'] as String),
      analysedSamples = json['analysed_samples'] as int,
      findings = (json['findings'] as List<dynamic>)
          .map((row) => _Finding.fromJson(row as Map<String, dynamic>))
          .toList();
}

class _Finding {
  final String name, reservoirId, sourceId, checksum;
  final DateTime observedAt;
  final double storage, daily, weekly;
  _Finding.fromJson(Map<String, dynamic> json)
    : name = json['reservoir_name'] as String,
      reservoirId = json['reservoir_id'] as String,
      sourceId = json['source_id'] as String,
      checksum = json['file_sha256'] as String,
      observedAt = DateTime.parse(json['observation_date'] as String),
      storage = double.parse(json['storage_mm3'] as String),
      daily = double.parse(json['delta_1d_mm3'] as String),
      weekly = double.parse(json['delta_7d_mm3'] as String);
}

class _FindingScreen extends StatefulWidget {
  final ApiClient api;
  final Catalog catalog;
  final _Finding finding;
  const _FindingScreen({
    required this.api,
    required this.catalog,
    required this.finding,
  });

  @override
  State<_FindingScreen> createState() => _FindingScreenState();
}

typedef _ContextData = ({
  List<Measurement> rows,
  Measurement? marked,
  Json? workbook,
});

class _FindingScreenState extends State<_FindingScreen> {
  late Future<_ContextData> load = _load();

  Future<_ContextData> _load() async {
    final item = widget.finding;
    final observed = civilDay(item.observedAt);
    final (rows, imports) = await (
      officialHistory(
        widget.api,
        item.reservoirId,
        item.sourceId,
        observed.subtract(const Duration(days: 7)),
        observed.add(const Duration(days: 7)),
      ),
      widget.api.all('/data/quality/imports'),
    ).wait;
    final marked = rows
        .where((row) => civilDay(row.observedAt) == observed)
        .firstOrNull;
    final workbook = imports
        .cast<Json>()
        .where(
          (run) =>
              run['id'] == marked?.ingestionRunId &&
              run['sha256'] == item.checksum,
        )
        .firstOrNull;
    return (rows: rows, marked: marked, workbook: workbook);
  }

  Future<void> _open(Uri uri) async {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // Report an unavailable platform handler in the current screen.
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Le lien n’a pas pu être ouvert.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.finding;
    final source = widget.catalog.source(item.sourceId);
    return Scaffold(
      appBar: AppBar(title: const Text('Fiche du relevé signalé')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const KindBadge(DataKind.official),
            SectionCard(
              title: '${item.name} · ${day(item.observedAt)}',
              child: Text(
                'Réserve signalée · ${_volume(item.storage)}\n'
                'Écart sur 1 jour · ${_volume(item.daily)}\n'
                'Écart sur 7 jours · ${_volume(item.weekly)}',
              ),
            ),
            FutureBuilder<_ContextData>(
              future: load,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                final result = snapshot.data;
                if (snapshot.hasError || result == null) {
                  return Notice(
                    'Les relevés de contexte sont indisponibles.',
                    warning: true,
                    action: TextButton(
                      onPressed: () => setState(() => load = _load()),
                      child: const Text('Réessayer'),
                    ),
                  );
                }
                final workbook = result.workbook;
                final uri = Uri.tryParse(
                  workbook?['resource_url'] as String? ?? '',
                );
                final downloadable =
                    uri != null &&
                    uri.host.isNotEmpty &&
                    ['http', 'https'].contains(uri.scheme);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionCard(
                      title: 'Historique autour du relevé',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          HistoryChart(
                            values: result.rows,
                            catalog: widget.catalog,
                            filling: false,
                            highlight: result.marked?.observedAt,
                          ),
                          if (result.marked != null)
                            const Text(
                              'Le trait orange repère le relevé signalé.',
                            ),
                          if (result.rows.isNotEmpty)
                            ExpansionTile(
                              title: const Text('Relevés du graphique'),
                              children: [
                                for (final row in result.rows)
                                  ListTile(
                                    title: Text(day(row.observedAt)),
                                    trailing: Text(_volume(row.storage)),
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    SectionCard(
                      title: 'Classeur d’origine',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (source != null) Text(source.title),
                          Text(
                            workbook?['filename'] as String? ?? 'Classeur indisponible dans le journal d’import.',
                          ),
                          Text(
                            'Date de publication · ${day(result.marked?.publishedAt)}',
                          ),
                          if (downloadable)
                            TextButton.icon(
                              onPressed: () => _open(uri),
                              icon: const Icon(Icons.open_in_new),
                              label: const Text('Ouvrir le classeur officiel'),
                            ),
                          ExpansionTile(
                            title: const Text('Empreinte du classeur'),
                            children: [SelectableText(item.checksum)],
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

String _volume(double? value) => value == null
    ? 'Non disponible'
    : '${value.toStringAsFixed(3).replaceAll('.', ',')} Mm³';
