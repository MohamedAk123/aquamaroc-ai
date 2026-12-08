const dayCount = 7;
export const weatherTimezone = "Africa/Casablanca";

interface WeatherDay {
  date: string;
  precipitationMm: number | null;
}

interface WeatherForecast {
  days: WeatherDay[];
  retrievedAt: string;
}

export async function reservoirWeather(
  latitude: number,
  longitude: number,
  signal: AbortSignal,
): Promise<WeatherForecast> {
  const url = new URL("https://api.open-meteo.com/v1/forecast");
  url.search = new URLSearchParams({
    latitude: String(latitude),
    longitude: String(longitude),
    daily: "precipitation_sum",
    precipitation_unit: "mm",
    timezone: weatherTimezone,
    forecast_days: String(dayCount),
  }).toString();

  const response = await fetch(url, {
    cache: "no-store",
    credentials: "omit",
    signal: AbortSignal.any([signal, AbortSignal.timeout(12000)]),
  });
  if (!response.ok) throw new Error("Open‑Meteo ne répond pas pour cette sélection.");

  const payload = await response.json();
  const dates: unknown = payload?.daily?.time;
  const amounts: unknown = payload?.daily?.precipitation_sum;
  if (
    payload?.daily_units?.precipitation_sum !== "mm" ||
    !Array.isArray(dates) || !Array.isArray(amounts) ||
    dates.length !== dayCount || amounts.length !== dayCount
  ) {
    throw new Error("La série de précipitations fournie par Open‑Meteo est incomplète.");
  }

  const start = typeof dates[0] === "string" ? Date.parse(dates[0]) : NaN;
  const days = dates.map((date: unknown, index: number) => {
    const value: unknown = amounts[index];
    if (
      typeof date !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(date) ||
      Date.parse(date) !== start + index * 86400000 ||
      !(value === null || (typeof value === "number" && Number.isFinite(value) && value >= 0))
    ) {
      throw new Error("La série de précipitations fournie par Open‑Meteo est invalide.");
    }
    return { date, precipitationMm: value };
  });

  return { days, retrievedAt: new Date().toISOString() };
}
