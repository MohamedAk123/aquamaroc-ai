import '../domain/models.dart';
import '../domain/observed_period.dart';
import 'api_client.dart';

Future<List<Measurement>> officialHistory(
  ApiClient api,
  String reservoirId,
  String sourceId,
  DateTime start,
  DateTime end,
) async {
  if (api.mode != AppMode.official) {
    throw const FormatException('Le mode officiel est requis.');
  }
  final raw = await api.history(reservoirId, {
    'data_kind': DataKind.official.label,
    'source_id': sourceId,
    'start_date': isoDay(start),
    'end_date': isoDay(end),
  });
  final rows = raw.map((value) => Measurement.fromJson(value as Json)).toList();
  if (rows.any(
    (row) =>
        row.kind != DataKind.official ||
        row.sourceId != sourceId ||
        civilDay(row.observedAt).isBefore(start) ||
        civilDay(row.observedAt).isAfter(end),
  )) {
    throw const FormatException(
      'La période ou la provenance des relevés diffère de la sélection.',
    );
  }
  return rows
    ..sort((left, right) => left.observedAt.compareTo(right.observedAt));
}
