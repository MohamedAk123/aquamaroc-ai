import 'models.dart';

DateTime civilDay(DateTime value) =>
    DateTime.utc(value.year, value.month, value.day);

String isoDay(DateTime value) =>
    civilDay(value).toIso8601String().substring(0, 10);

class OfficialSeries {
  final Reservoir reservoir;
  final Map<DateTime, Measurement> observations;

  OfficialSeries(this.reservoir, Iterable<Measurement> rows)
    : observations = {for (final row in rows) civilDay(row.observedAt): row};
}

List<DateTime> observedDays(Iterable<OfficialSeries> series) =>
    series.expand((item) => item.observations.keys).toSet().toList()..sort();

class BulletinRow {
  final Reservoir reservoir;
  final double opening, closing;
  const BulletinRow(this.reservoir, this.opening, this.closing);
  double get change => closing - opening;
}

class MonthlyComparison {
  final DateTime start, end;
  final List<BulletinRow> rows;
  const MonthlyComparison(this.start, this.end, this.rows);

  double get opening => rows.fold(0, (sum, row) => sum + row.opening);
  double get closing => rows.fold(0, (sum, row) => sum + row.closing);
  double get change => closing - opening;
}

MonthlyComparison? compareMonth(List<OfficialSeries> series) {
  final common = observedDays(series)
      .where(
        (date) =>
            series.every((item) => item.observations[date]?.storage != null),
      )
      .toList();
  if (common.length < 2) return null;
  final start = common.first;
  final end = common.last;
  return MonthlyComparison(start, end, [
    for (final item in series)
      BulletinRow(
        item.reservoir,
        item.observations[start]!.storage!,
        item.observations[end]!.storage!,
      ),
  ]);
}
