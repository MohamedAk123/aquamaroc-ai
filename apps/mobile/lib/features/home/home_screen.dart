import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../presentation/app_controller.dart';
import '../../presentation/widgets.dart';
import '../map/map_screen.dart';

class HomeScreen extends StatelessWidget {
  final Catalog catalog;
  final AppController controller;
  final ValueChanged<Snapshot> onOpen;
  final VoidCallback onBrowse, onMap, onFavorites, onSources, onVariations;
  final VoidCallback onForecasts, onTools;
  final DateTime syncedAt;
  const HomeScreen({
    super.key,
    required this.catalog,
    required this.controller,
    required this.onOpen,
    required this.onBrowse,
    required this.onMap,
    required this.onFavorites,
    required this.onSources,
    required this.onVariations,
    required this.onForecasts,
    required this.onTools,
    required this.syncedAt,
  });

  @override
  Widget build(BuildContext context) {
    final overview = catalog.overview;
    final filling = overview.filling;
    final favorites = overview.reservoirs.where(
      (item) => controller.favorites.contains(item.reservoir.id),
    );
    final actions = <(String, IconData, VoidCallback)>[
      ('Barrages', Icons.bar_chart, onBrowse),
      ('Analyse IA', Icons.timeline, onVariations),
      ('Prévisions IA', Icons.psychology_outlined, onForecasts),
      ('Carte', Icons.location_on_outlined, onMap),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Intelligence hydrique du Maroc',
          style: TextStyle(
            color: navy,
            fontSize: 26,
            fontWeight: FontWeight.w800,
            height: 1.15,
            letterSpacing: -0.65,
          ),
        ),
        const Text(
          'Suivi des ressources en eau et analyse des relevés',
          style: TextStyle(color: navy, height: 1.45),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(19),
          child: Stack(
            children: [
              const Positioned.fill(
                child: ExcludeSemantics(
                  child: Image(
                    image: AssetImage('assets/aquamaroc-water.webp'),
                    alignment: Alignment.bottomLeft,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xea054854), Color(0xf3073441)],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    SizedBox.square(
                      dimension: 91,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Positioned.fill(
                            child: CircularProgressIndicator(
                              value: filling == null
                                  ? 0
                                  : (filling / 100).clamp(0.0, 1.0),
                              strokeWidth: 8,
                              color: const Color(0xff2be1d2),
                              backgroundColor: const Color(0xff426f78),
                              semanticsLabel: 'Remplissage pondéré',
                            ),
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Text(
                                filling == null ? '—' : number(filling, '%'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'État des ressources hydriques',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'Relevé du ${day(overview.latestDate)}',
                            style: const TextStyle(color: Color(0xffd0f7f7)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns =
                MediaQuery.textScalerOf(context).scale(14) > 19 ||
                    constraints.maxWidth < 310
                ? 2
                : 4;
            return Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final (label, icon, action) in actions)
                  SizedBox(
                    width: (constraints.maxWidth - 6 * (columns - 1)) / columns,
                    child: Card(
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: action,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 4,
                          ),
                          child: Column(
                            children: [
                              Icon(icon, color: water, size: 28),
                              const SizedBox(height: 5),
                              Text(
                                label,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 12,
                                  height: 1.25,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        OutlinedButton.icon(
          onPressed: onTools,
          style: OutlinedButton.styleFrom(foregroundColor: navy),
          icon: const Icon(Icons.insights_outlined),
          label: const Text('Outils d’analyse'),
        ),
        SectionCard(
          title: 'Situation globale',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${overview.count} barrages suivis · Relevé : ${day(overview.latestDate)}',
              ),
              const SizedBox(height: 10),
              MetricPair(
                first: MetricTile(
                  icon: Icons.water_drop_outlined,
                  label: 'Réserve totale',
                  value: number(overview.storage, 'Mm³'),
                ),
                second: MetricTile(
                  icon: Icons.waves,
                  label: 'Remplissage pondéré',
                  value: number(overview.filling, '%'),
                ),
              ),
              if (overview.storage == null)
                Text(aggregateReason(overview.storageStatus)),
              if (overview.filling == null)
                Text(aggregateReason(overview.fillingStatus)),
            ],
          ),
        ),
        if (overview.reservoirs.any(
          (item) => item.reservoir.hasVerifiedCoordinates,
        ))
          SectionCard(
            title: 'Cartographie des ressources en eau',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 215,
                  child: MapScreen(
                    catalog: catalog,
                    onOpen: onOpen,
                    preview: true,
                  ),
                ),
                TextButton.icon(
                  onPressed: onMap,
                  icon: const Icon(Icons.open_in_full),
                  label: const Text('Ouvrir la carte des barrages'),
                ),
              ],
            ),
          ),
        const SizedBox(height: 6),
        Notice(
          'Dernière synchronisation : ${instant(syncedAt)}',
          warning: true,
          action: TextButton(
            onPressed: onSources,
            child: const Text('Sources et dates'),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: Text(
                'Mes barrages favoris',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            TextButton(onPressed: onFavorites, child: const Text('Voir tout')),
          ],
        ),
        if (favorites.isEmpty)
          const Text(
            'Touchez une étoile dans la liste pour enregistrer un barrage.',
          ),
        for (final item in favorites.take(3))
          ReservoirTile(
            item: item,
            favorite: true,
            busy: controller.savingFavorite,
            onOpen: () => onOpen(item),
            onFavorite: () => controller.toggleFavorite(item.reservoir.id),
          ),
      ],
    );
  }
}
