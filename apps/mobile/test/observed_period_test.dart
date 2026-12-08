import 'package:aquamaroc_mobile/data/api_client.dart';
import 'package:aquamaroc_mobile/data/official_observations.dart';
import 'package:aquamaroc_mobile/domain/models.dart';
import 'package:aquamaroc_mobile/domain/observed_period.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support.dart';

OfficialSeries series(String id, Map<String, String?> values) => OfficialSeries(
  Reservoir.fromJson(reservoir(id: id)),
  values.entries.map(
    (item) => Measurement.fromJson({
      ...measurement(
        id: '$id-${item.key}',
        observed: item.key,
        storage: item.value,
        kind: 'OFFICIAL',
      ),
      'reservoir_id': id,
    }),
  ),
);

void main() {
  test('bulletin compares two common dates and preserves zero storage', () {
    final observations = [
      series('r1', {
        '2026-10-01': '9',
        '2026-10-02': '0',
        '2026-10-03': '4',
        '2026-10-04': '2',
      }),
      series('r2', {
        '2026-10-02': '7',
        '2026-10-03': null,
        '2026-10-04': '5',
        '2026-10-06': '8',
      }),
    ];
    expect(observedDays(observations).map(isoDay), [
      '2026-10-01',
      '2026-10-02',
      '2026-10-03',
      '2026-10-04',
      '2026-10-06',
    ]);
    final result = compareMonth(observations)!;
    expect(isoDay(result.start), '2026-10-02');
    expect(isoDay(result.end), '2026-10-04');
    expect(result.rows.map((row) => row.change), [2, -2]);
    expect(result.opening, 7);
    expect(result.closing, 7);
    expect(
      compareMonth([
        observations.first,
        series('r3', {'2026-10-01': '1'}),
      ]),
      isNull,
    );
  });

  test(
    'official drilldowns request the source and reject mixed provenance',
    () async {
      final api = ApiClient(
        baseUrl: 'https://example.test',
        mode: AppMode.official,
        client: MockClient((request) async {
          final query = request.url.queryParameters;
          expect(query['data_kind'], 'OFFICIAL');
          expect(query['source_id'], 's1');
          expect(query['start_date'], '2026-01-01');
          expect(query['end_date'], '2026-01-31');
          return response(
            page([measurement(kind: 'UNVERIFIED')], mode: 'official'),
          );
        }),
      );
      addTearDown(api.close);
      await expectLater(
        officialHistory(
          api,
          'r1',
          's1',
          DateTime.utc(2026, 1, 1),
          DateTime.utc(2026, 1, 31),
        ),
        throwsFormatException,
      );
    },
  );
}
