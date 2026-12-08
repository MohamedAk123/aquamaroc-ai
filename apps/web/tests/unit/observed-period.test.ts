import assert from "node:assert/strict";
import { test } from "node:test";
import { monthBounds, monthlyComparison, observedDays } from "../../lib/observed-period.ts";
import type { Measurement } from "../../lib/types.ts";

function series(id: string, values: Record<string, string | null>) {
  const reservoir = {
    id,
    basin_id: "basin",
    name: `Barrage de test ${id}`,
    capacity_mm3: null,
    capacity_source: null,
    latitude: null,
    longitude: null,
    coordinates_source: null,
  };
  const observations = new Map<string, Measurement>();
  for (const [date, storage] of Object.entries(values)) {
    observations.set(date, {
      id: `${id}-${date}`,
      reservoir_id: id,
      source_id: "fixture",
      ingestion_run_id: "fixture",
      observation_date: date,
      storage_mm3: storage,
      filling_rate_pct: null,
      published_at: null,
      ingested_at: date,
      quality_status: "valid",
      data_kind: "OFFICIAL",
    });
  }
  return { reservoir, observations };
}

test("la fenêtre mensuelle conserve les dates civiles, y compris le 29 février", () => {
  assert.deepEqual(monthBounds("2028-02"), { start: "2028-02-01", end: "2028-02-29" });
  assert.deepEqual(monthBounds("2028-12"), { start: "2028-12-01", end: "2028-12-31" });
});

test("le rejeu conserve les dates observées et le bulletin retient les réserves communes", () => {
  const data = [
    series("A", { "2026-10-01": "1", "2026-10-03": "0", "2026-10-04": "9", "2026-10-06": "3" }),
    series("B", { "2026-10-03": "7", "2026-10-04": null, "2026-10-06": "5", "2026-10-07": "20" }),
  ];
  assert.deepEqual(observedDays(data), ["2026-10-01", "2026-10-03", "2026-10-04", "2026-10-06", "2026-10-07"]);
  const comparison = monthlyComparison(data);
  assert.ok(comparison);
  assert.equal(comparison.start, "2026-10-03");
  assert.equal(comparison.end, "2026-10-06");
  assert.equal(comparison.opening, 7);
  assert.equal(comparison.closing, 8);
  assert.deepEqual(comparison.rows.map((row) => row.delta), [3, -2]);
});

test("aucun bilan agrégé sans deux dates communes", () => {
  assert.equal(monthlyComparison([
    series("A", { "2026-10-01": "1", "2026-10-03": "4" }),
    series("B", { "2026-10-03": "7", "2026-10-07": "20" }),
  ]), null);
});
