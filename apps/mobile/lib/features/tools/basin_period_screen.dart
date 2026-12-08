import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/api_client.dart';
import '../../data/official_observations.dart';
import '../../domain/models.dart';
import '../../domain/observed_period.dart';
import '../../presentation/widgets.dart';

class _BasinSource {
  final Basin basin;
  final Source source;
  final List<Reservoir> reservoirs;
  final List<DateTime> months;
  const _BasinSource(this.basin, this.source, this.reservoirs, this.months);
}

class BasinPeriodScreen extends StatefulWidget {
  final Catalog catalog;
  final ApiClient api;
  final bool bulletin;
  const BasinPeriodScreen({
    super.key,
    required this.catalog,
    required this.api,
    required this.bulletin,
  });

  @override
  State<BasinPeriodScreen> createState() => _BasinPeriodScreenState();
}

class _BasinPeriodScreenState extends State<BasinPeriodScreen> {
  late Future<List<_BasinSource>> catalog = _load();

  Future<List<_BasinSource>> _load() async {
    if (widget.api.mode != AppMode.official) return [];
    final (rawReservoirs, rawCoverage) = await (
      widget.api.all('/reservoirs'),
      widget.api.all('/data/quality/coverage'),
    ).wait;
    final reservoirs = rawReservoirs
        .cast<Json>()
        .map(Reservoir.fromJson)
        .toList();
    final coverage = rawCoverage
        .cast<Json>()
        .where((row) => row['data_kind'] == 'OFFICIAL')
        .toList();
    final options = <_BasinSource>[];
    for (final basin in widget.catalog.basins) {
      final inBasin = reservoirs
          .where((row) => row.basinId == basin.id)
          .toList();
      final ids = inBasin.map((row) => row.id).toSet();
      for (final source in widget.catalog.sources.where(
        (row) => row.status == 'VERIFIED',
      )) {
        final rows = coverage
            .where(
              (row) =>
                  row['source_id'] == source.id &&
                  ids.contains(row['reservoir_id']),
            )
            .toList();
        if (rows.isEmpty) continue;
        final covered = rows.map((row) => row['reservoir_id']).toSet();
        final first = rows.map((row) => row['first_date'] as String).toList()
          ..sort();
        final last = rows.map((row) => row['last_date'] as String).toList()
          ..sort();
        final start = DateTime.parse(first.first);
        final end = civilDay(DateTime.parse(last.last));
        final months = <DateTime>[];
        for (
          var month = DateTime.utc(start.year, start.month);
          !month.isAfter(end);
          month = DateTime.utc(month.year, month.month + 1)
        ) {
          months.add(month);
        }
        if (months.isNotEmpty) {
          options.add(
            _BasinSource(
              basin,
              source,
              inBasin.where((row) => covered.contains(row.id)).toList(),
              months,
            ),
          );
        }
      }
    }
    return options;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.bulletin ? 'Bulletin mensuel' : 'Chronologie des barrages',
      ),
    ),
    body: SafeArea(
      child: widget.api.mode != AppMode.official
          ? const Padding(
              padding: EdgeInsets.all(16),
              child: Notice('Cette vue utilise les relevés du mode officiel.'),
            )
          : FutureBuilder<List<_BasinSource>>(
              future: catalog,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: Notice(
                      'Les sources du bassin sont momentanément indisponibles.',
                      warning: true,
                      action: TextButton(
                        onPressed: () => setState(() => catalog = _load()),
                        child: const Text('Réessayer'),
                      ),
                    ),
                  );
                }
                final options = snapshot.data ?? [];
                if (options.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Notice(
                      'Aucun relevé officiel avec une source vérifiée.',
                    ),
                  );
                }
                return _PeriodSelection(
                  api: widget.api,
                  options: options,
                  bulletin: widget.bulletin,
                );
              },
            ),
    ),
  );
}

class _PeriodSelection extends StatefulWidget {
  final ApiClient api;
  final List<_BasinSource> options;
  final bool bulletin;
  const _PeriodSelection({
    required this.api,
    required this.options,
    required this.bulletin,
  });

  @override
  State<_PeriodSelection> createState() => _PeriodSelectionState();
}

class _PeriodSelectionState extends State<_PeriodSelection> {
  late _BasinSource selection = widget.options.first;
  late DateTime month = selection.months.last;
  late Future<List<OfficialSeries>> load = _load();

  Future<List<OfficialSeries>> _load() async {
    final current = selection;
    final start = month;
    final end = DateTime.utc(start.year, start.month + 1, 0);
    final series = <OfficialSeries>[];
    for (var index = 0; index < current.reservoirs.length; index += 8) {
      final batch = current.reservoirs.skip(index).take(8);
      series.addAll(
        await Future.wait(
          batch.map(
            (reservoir) async => OfficialSeries(
              reservoir,
              await officialHistory(
                widget.api,
                reservoir.id,
                current.source.id,
                start,
                end,
              ),
            ),
          ),
        ),
      );
    }
    return series;
  }

  void _select(_BasinSource option, DateTime date) {
    setState(() {
      selection = option;
      month = date;
      load = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final basins = {
      for (final option in widget.options) option.basin.id: option.basin.name,
    };
    final sources = widget.options.where(
      (option) => option.basin.id == selection.basin.id,
    );
    final monthLabel = MaterialLocalizations.of(context).formatMonthYear(month);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const KindBadge(DataKind.official),
        SectionCard(
          title: 'Sélection des observations',
          child: Column(
            children: [
              DropdownButtonFormField<String>(
                key: ValueKey('basin-${selection.basin.id}'),
                initialValue: selection.basin.id,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Bassin'),
                items: basins.entries
                    .map(
                      (item) => DropdownMenuItem(
                        value: item.key,
                        child: Text(
                          item.value,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (id) {
                  if (id == null) return;
                  final next = widget.options.firstWhere(
                    (item) => item.basin.id == id,
                  );
                  _select(next, next.months.last);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<_BasinSource>(
                key: ValueKey(selection),
                initialValue: selection,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Source'),
                items: sources
                    .map(
                      (item) => DropdownMenuItem(
                        value: item,
                        child: Text(
                          item.source.title,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (item) {
                  if (item != null) _select(item, item.months.last);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<DateTime>(
                key: ValueKey(('month', selection, month)),
                initialValue: month,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Mois d’observation',
                ),
                items: selection.months
                    .map(
                      (date) => DropdownMenuItem(
                        value: date,
                        child: Text(
                          MaterialLocalizations.of(context)
                              .formatMonthYear(date),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (date) {
                  if (date != null) _select(selection, date);
                },
              ),
            ],
          ),
        ),
        FutureBuilder<List<OfficialSeries>>(
          future: load,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            final series = snapshot.data;
            if (snapshot.hasError || series == null) {
              return Notice(
                'Les relevés de cette période sont indisponibles.',
                warning: true,
                action: TextButton(
                  onPressed: () => setState(() => load = _load()),
                  child: const Text('Réessayer'),
                ),
              );
            }
            return widget.bulletin
                ? _MonthlyBulletin(
                    series: series,
                    selection: selection,
                    month: monthLabel,
                  )
                : _Replay(key: ValueKey((selection, month)), series: series);
          },
        ),
      ],
    );
  }
}

class _Replay extends StatefulWidget {
  final List<OfficialSeries> series;
  const _Replay({super.key, required this.series});

  @override
  State<_Replay> createState() => _ReplayState();
}

class _ReplayState extends State<_Replay> {
  late final days = observedDays(widget.series);
  int index = 0;
  Timer? timer;

  void _move(int next) {
    timer?.cancel();
    setState(() {
      timer = null;
      index = next;
    });
  }

  void _toggle() {
    if (timer != null) {
      _move(index);
      return;
    }
    setState(() {
      if (index == days.length - 1) index = 0;
      timer = Timer.periodic(const Duration(milliseconds: 900), (_) {
        if (index + 1 == days.length - 1) {
          _move(index + 1);
        } else {
          setState(() => index++);
        }
      });
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (days.isEmpty) {
      return const Notice('Aucun relevé à rejouer pour ce mois.');
    }
    final date = days[index];
    final last = days.length - 1;
    final previousDay = date.subtract(const Duration(days: 1));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionCard(
          title: 'Relevés du ${day(date)}',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${index + 1} / ${days.length} dates observées'),
              Semantics(
                label: 'Date du relevé',
                child: Slider(
                  value: index.toDouble(),
                  max: last == 0 ? 1 : last.toDouble(),
                  label: day(date),
                  divisions: last > 0 ? last : null,
                  semanticFormatterCallback: (value) =>
                      day(days[value.round().clamp(0, last)]),
                  onChanged: last == 0 ? null : (value) => _move(value.round()),
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  IconButton(
                    tooltip: 'Relevé précédent',
                    onPressed: index == 0 ? null : () => _move(index - 1),
                    icon: const Icon(Icons.skip_previous),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: last == 0 ? null : _toggle,
                    icon: Icon(timer == null ? Icons.play_arrow : Icons.pause),
                    label: Text(timer == null ? 'Lire' : 'Pause'),
                  ),
                  IconButton(
                    tooltip: 'Relevé suivant',
                    onPressed: index == last ? null : () => _move(index + 1),
                    icon: const Icon(Icons.skip_next),
                  ),
                ],
              ),
            ],
          ),
        ),
        for (final item in widget.series)
          SectionCard(
            title: item.reservoir.name,
            child: _DayReading(
              item.observations[date],
              item.observations[previousDay],
            ),
          ),
      ],
    );
  }
}

class _DayReading extends StatelessWidget {
  final Measurement? reading, previous;
  const _DayReading(this.reading, this.previous);

  @override
  Widget build(BuildContext context) {
    final item = reading;
    if (item == null) return const Text('Aucun relevé à cette date');
    final storage = item.storage, reference = previous?.storage;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Réserve · ${_volume(storage)}'),
        Text('Remplissage · ${number(item.filling, '%')}'),
        if (item.filling case final filling?)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: LinearProgressIndicator(
              value: filling / 100,
              semanticsLabel: 'Taux de remplissage',
              semanticsValue: number(filling, '%'),
            ),
          ),
        Text(
          'Écart depuis la veille · ${_volume(storage != null && reference != null ? storage - reference : null, signed: true)}',
        ),
      ],
    );
  }
}

class _MonthlyBulletin extends StatelessWidget {
  final List<OfficialSeries> series;
  final _BasinSource selection;
  final String month;
  const _MonthlyBulletin({
    required this.series,
    required this.selection,
    required this.month,
  });

  Future<void> _copy(BuildContext context, String text) async {
    var status = 'Bulletin copié';
    try {
      await Clipboard.setData(ClipboardData(text: text));
    } catch (_) {
      status = 'La copie est indisponible sur cet appareil';
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(status)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final comparison = compareMonth(series);
    final total = series.fold<int>(
      0,
      (sum, item) => sum + item.observations.length,
    );
    final title = '${selection.basin.name} · $month';
    final lines = [
      '$total relevés officiels · ${series.length} barrages suivis dans la source',
      if (comparison != null) ...[
        'Première et dernière dates communes · ${day(comparison.start)} – ${day(comparison.end)}',
        'Réserve totale finale · ${_volume(comparison.closing)}',
        'Variation totale · ${_volume(comparison.change, signed: true)}',
        '${comparison.rows.where((row) => row.change > 0).length} en hausse · ${comparison.rows.where((row) => row.change < 0).length} en baisse',
        for (final row in comparison.rows)
          '${row.reservoir.name} · ${_volume(row.opening)} → ${_volume(row.closing)} (${_volume(row.change, signed: true)})',
      ] else ...[
        'Deux dates communes avec une réserve renseignée sont nécessaires pour comparer les barrages.',
        for (final item in series)
          '${item.reservoir.name} · ${item.observations.length} relevés',
      ],
      'Source · ${selection.source.title}',
      ?selection.source.url,
      if (selection.source.producer case final producer?)
        'Producteur · $producer',
      if (selection.source.license case final licence?) 'Licence · $licence',
      'AquaMaroc AI · Synthèse indépendante',
    ];
    return SectionCard(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (total > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: FilledButton.tonalIcon(
                onPressed: () => _copy(context, [title, ...lines].join('\n')),
                icon: const Icon(Icons.copy),
                label: const Text('Copier le bulletin'),
              ),
            ),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: SelectableText(line),
            ),
        ],
      ),
    );
  }
}

String _volume(double? value, {bool signed = false}) {
  if (value == null) return 'Non disponible';
  return '${signed && value > 0 ? '+' : ''}${value.toStringAsFixed(3).replaceAll('.', ',')} Mm³';
}
