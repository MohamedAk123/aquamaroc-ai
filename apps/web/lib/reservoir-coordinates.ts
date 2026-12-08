import type { Snapshot } from "./types";

export function coordinates(row: Snapshot): [number, number] | null {
  const { latitude, longitude, coordinates_source: source } = row.reservoir;
  if (
    !source?.trim() ||
    latitude == null ||
    longitude == null ||
    !String(latitude).trim() ||
    !String(longitude).trim()
  ) {
    return null;
  }
  const lat = Number(latitude),
    lng = Number(longitude);
  return Number.isFinite(lat) &&
    Number.isFinite(lng) &&
    Math.abs(lat) <= 90 &&
    Math.abs(lng) <= 180
    ? [lng, lat]
    : null;
}
