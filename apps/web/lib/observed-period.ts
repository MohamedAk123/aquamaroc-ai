import type { Measurement, Reservoir } from "./types";

export interface ReservoirSeries {
  reservoir: Reservoir;
  observations: Map<string, Measurement>;
}

export function offsetDay(day: string, offset: number) {
  const shifted = new Date(`${day}T00:00:00Z`);
  shifted.setUTCDate(shifted.getUTCDate() + offset);
  return shifted.toISOString().slice(0, 10);
}

export function monthBounds(month: string) {
  const start = `${month}-01`;
  const next = new Date(`${start}T00:00:00Z`);
  next.setUTCMonth(next.getUTCMonth() + 1);
  return { start, end: offsetDay(next.toISOString().slice(0, 10), -1) };
}

export function measurementNumber(value: string | null | undefined) {
  if (value == null || !value.trim()) return null;
  const parsed = Number(value);
  return Number.isFinite(parsed) ? parsed : null;
}

export function observedDays(series: ReservoirSeries[]) {
  return [...new Set(series.flatMap(({ observations }) => [...observations.keys()]))].sort();
}

export function monthlyComparison(series: ReservoirSeries[]) {
  const dates = observedDays(series);
  const common = dates.filter((date) => series.every(({ observations }) =>
    measurementNumber(observations.get(date)?.storage_mm3) !== null,
  ));
  const start = common[0];
  const end = common.at(-1);
  if (!start || !end || start === end) return null;

  const rows = series.map(({ reservoir, observations }) => {
    const opening = Number(observations.get(start)!.storage_mm3);
    const closing = Number(observations.get(end)!.storage_mm3);
    return { reservoir, opening, closing, delta: closing - opening };
  });
  return {
    start,
    end,
    rows,
    opening: rows.reduce((total, row) => total + row.opening, 0),
    closing: rows.reduce((total, row) => total + row.closing, 0),
  };
}
