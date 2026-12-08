const variables = ["river_discharge_p25", "river_discharge_median", "river_discharge_p75"] as const;
const forecastDays = 7;
const millisecondsPerDay = 86_400_000;

function dischargeValue(value: unknown): number | null {
  if (value === null) return null;
  if (typeof value === "number" && Number.isFinite(value) && value >= 0) return value;
  throw new Error("Débit GloFAS invalide.");
}

export async function riverForecast(latitude: number, longitude: number, signal: AbortSignal) {
  const url = new URL("https://flood-api.open-meteo.com/v1/flood");
  url.search = new URLSearchParams({
    latitude: String(latitude),
    longitude: String(longitude),
    daily: variables.join(","),
    models: "forecast_v4",
    forecast_days: String(forecastDays),
    timezone: "GMT",
  }).toString();

  const response = await fetch(url, {
    cache: "no-store",
    credentials: "omit",
    signal: AbortSignal.any([signal, AbortSignal.timeout(12000)]),
  });
  if (!response.ok) throw new Error("GloFAS indisponible.");

  const payload = await response.json();
  const dates: unknown = payload?.daily?.time;
  const series = variables.map((variable): unknown => payload?.daily?.[variable]);
  if (
    !Array.isArray(dates) || dates.length !== forecastDays ||
    !series.every((values): values is unknown[] => Array.isArray(values) && values.length === forecastDays) ||
    !variables.every((variable) => payload?.daily_units?.[variable] === "m³/s")
  ) {
    throw new Error("La série de débits fournie par GloFAS est incomplète.");
  }

  const start = typeof dates[0] === "string" ? Date.parse(dates[0]) : NaN;
  const days = dates.map((date: unknown, index: number) => {
    if (typeof date !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(date) || Date.parse(date) !== start + index * millisecondsPerDay) {
      throw new Error("Dates de prévision GloFAS invalides.");
    }
    const [lower, median, upper] = series.map((values) => dischargeValue(values[index]));
    if (lower !== null && median !== null && upper !== null && (lower > median || median > upper)) {
      throw new Error("Intervalles de débit GloFAS incohérents.");
    }
    return { date, median, lower, upper };
  });

  return { days, retrievedAt: new Date().toISOString() };
}
