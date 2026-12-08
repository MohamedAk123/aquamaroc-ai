"use client";

import Link from "next/link";
import { useCallback, useState } from "react";
import { Shell } from "../../../components/shell";
import { ErrorState, LoadingState, Provenance } from "../../../components/status";
import { api } from "../../../lib/api";
import { downstreamReferences, type DownstreamReference } from "../../../lib/downstream-references";
import { dateLabel, numberLabel } from "../../../lib/format";
import { coordinates } from "../../../lib/reservoir-coordinates";
import { reservoirWeather, weatherTimezone } from "../../../lib/reservoir-weather";
import { riverForecast } from "../../../lib/river-forecast";
import { emptyFilters } from "../../../lib/types";
import { useRemote } from "../../../lib/use-remote";

const officialOverview = (signal: AbortSignal) => api.overview({ ...emptyFilters, data_kind: "OFFICIAL" }, signal);
const localTimestamp = new Intl.DateTimeFormat("fr-MA", {
  dateStyle: "medium",
  timeStyle: "short",
  timeZone: weatherTimezone,
});

export default function RisqueInondation() {
  const [catalogueAttempt, setCatalogueAttempt] = useState(0);
  const [selectedId, setSelectedId] = useState("");
  const catalogue = useRemote(`inondation:${catalogueAttempt}`, officialOverview);
  const rows = catalogue.data?.mode === "official"
    ? catalogue.data.reservoirs.filter((row) => row.basin_name === "Bassin du Tensift")
    : [];
  const selected = rows.find((row) => row.reservoir.id === selectedId) ?? rows[0];
  const point = selected ? coordinates(selected) : null;
  const observation = selected?.latest;
  const downstream = selected ? downstreamReferences[selected.reservoir.name] : undefined;

  return (
    <Shell mode={catalogue.data?.mode}>
      <div className="page-heading">
        <div>
          <h1>Pluie et risque d’inondation en aval</h1>
          <p>Précipitations, débits prévus en aval et relevés officiels des barrages suivis.</p>
        </div>
        <Link href="/analyses-ia" className="button button-outline">Analyses IA</Link>
      </div>

      <section className="panel quality-journal flood-status" aria-labelledby="flood-status-title">
        <h2 id="flood-status-title">Risque d’inondation en aval <span>Non évalué</span></h2>
        <p>GloFAS prévoit le débit de l’oued. Pour évaluer le risque pour les habitants, il faut aussi les consignes de lâcher du barrage, les seuils locaux de débordement et un modèle des zones inondables.</p>
        <a href="https://www.marocmeteo.ma/fr/vigilance/generale">Voir la vigilance météo officielle du Maroc</a>
      </section>

      {catalogue.loading ? (
        <LoadingState />
      ) : catalogue.error ? (
        <ErrorState message="Le catalogue officiel des barrages est indisponible." retry={() => setCatalogueAttempt((attempt) => attempt + 1)} />
      ) : !selected ? (
        <section className="panel quality-journal">
          <h2>Aucun barrage du Tensift disponible</h2>
          <p>Cette page nécessite les relevés du mode officiel.</p>
        </section>
      ) : (
        <>
          <div className="panel tool-fields flood-selector">
            <label htmlFor="flood-reservoir">
              Barrage du Tensift
              <select id="flood-reservoir" value={selected.reservoir.id} onChange={(event) => setSelectedId(event.target.value)}>
                {rows.map(({ reservoir }) => <option key={reservoir.id} value={reservoir.id}>{reservoir.name}</option>)}
              </select>
            </label>
          </div>
          <section className="panel quality-journal" aria-labelledby="river-forecast-title">
            <h2 id="river-forecast-title">Débit prévu en aval sur 7 jours</h2>
            {downstream ? <DownstreamForecast key={downstream.name} reference={downstream} /> : (
              <p>Aucun point de référence en aval n’est documenté pour ce barrage.</p>
            )}
          </section>
          <div className="tool-grid flood-grid">
            <section className="panel quality-journal" aria-labelledby="flood-weather-title">
              <h2 id="flood-weather-title">Précipitations prévues sur 7 jours</h2>
              <p>Prévision au point du barrage. Elle ne couvre pas l’ensemble du bassin versant.</p>
              {point ? (
                <ReservoirForecast key={selected.reservoir.id} longitude={point[0]} latitude={point[1]} />
              ) : (
                <p>La météo est indisponible pour ce barrage faute de coordonnées sourcées.</p>
              )}
              <p>Données météo par <a href="https://open-meteo.com/">Open‑Meteo</a>.</p>
            </section>

            <section className="panel quality-journal" aria-labelledby="flood-survey-title">
              <h2 id="flood-survey-title">Dernier relevé de {selected.reservoir.name}</h2>
              {observation?.data_kind === "OFFICIAL" ? (
                <>
                  <Provenance kind={observation.data_kind} />
                  <dl className="tool-metrics">
                    <div><dt>Date du relevé</dt><dd><time dateTime={observation.observation_date}>{dateLabel(observation.observation_date)}</time></dd></div>
                    <div><dt>Taux de remplissage</dt><dd>{observation.filling_rate_pct === null ? "Indisponible" : `${numberLabel(observation.filling_rate_pct)} %`}</dd></div>
                    <div><dt>Volume de réserve</dt><dd>{observation.storage_mm3 === null ? "Indisponible" : `${numberLabel(observation.storage_mm3, 3)} Mm³`}</dd></div>
                  </dl>
                </>
              ) : <p>Aucun relevé officiel unique à afficher pour la dernière date connue.</p>}
              <Link href={`/barrages/${selected.reservoir.id}`}>Voir l’historique et la source du relevé</Link>
            </section>
          </div>
        </>
      )}
    </Shell>
  );
}

function DownstreamForecast({ reference }: { reference: DownstreamReference }) {
  const { latitude, longitude, name, positionSource, riverSource } = reference;
  const [attempt, setAttempt] = useState(0);
  const load = useCallback((signal: AbortSignal) => riverForecast(latitude, longitude, signal), [latitude, longitude]);
  const state = useRemote(`glofas:${latitude}:${longitude}:${attempt}`, load);
  const forecast = state.data;

  return (
    <>
      <p><strong>{name}</strong></p>
      <p>Le modèle représente le débit journalier dans une maille d’environ 5 km. Les valeurs concernent l’oued au repère indiqué. Les débits de lâcher et les pics de crue de courte durée demandent des données locales.</p>
      {state.loading && <p role="status">Chargement de la prévision de débit…</p>}
      {state.error && (
        <div>
          <p role="alert">La prévision GloFAS est momentanément indisponible.</p>
          <button type="button" className="button button-outline" onClick={() => setAttempt((count) => count + 1)}>Réessayer le débit</button>
        </div>
      )}
      {forecast && (
        <>
          <div className="journal-table flood-discharge" role="region" aria-label="Débits journaliers GloFAS" tabIndex={0}>
            <table>
              <thead><tr><th scope="col">Jour (UTC)</th><th scope="col">Débit médian (m³/s)</th><th scope="col">50 % centraux des scénarios (m³/s)</th></tr></thead>
              <tbody>
                {forecast.days.map(({ date, median, lower, upper }) => (
                  <tr key={date}>
                    <th scope="row"><time dateTime={date}>{dateLabel(date)}</time></th>
                    <td>{numberLabel(median, 3)}</td>
                    <td>{lower === null || upper === null ? "Non disponible" : `${numberLabel(lower, 3)} à ${numberLabel(upper, 3)}`}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          <p className="tool-muted"><time dateTime={forecast.retrievedAt}>Consultée le {localTimestamp.format(new Date(forecast.retrievedAt))}</time> · Heure du Maroc</p>
        </>
      )}
      <p>Modèle <a href="https://global-flood.emergency.copernicus.eu/general-information/about-glofas">GloFAS v4 de Copernicus EMS</a> via <a href="https://open-meteo.com/en/docs/flood-api">Open‑Meteo</a>.</p>
      <div className="tool-actions">
        <a href={positionSource}>Coordonnées du repère</a>
        <a href={riverSource}>Étude du réseau hydrographique</a>
      </div>
    </>
  );
}

function ReservoirForecast({ latitude, longitude }: { latitude: number; longitude: number }) {
  const [attempt, setAttempt] = useState(0);
  const load = useCallback((signal: AbortSignal) => reservoirWeather(latitude, longitude, signal), [latitude, longitude]);
  const weather = useRemote(`meteo:${latitude}:${longitude}:${attempt}`, load);
  if (weather.loading) return <p role="status">Chargement de la prévision météo…</p>;
  if (weather.error) return (
    <div>
      <p role="alert">La prévision Open‑Meteo est momentanément indisponible.</p>
      <button type="button" className="button button-outline" onClick={() => setAttempt((value) => value + 1)}>
        Réessayer la météo
      </button>
    </div>
  );
  const forecast = weather.data;
  if (!forecast) return null;
  const chartMaximum = Math.max(1, ...forecast.days.map((day) => day.precipitationMm ?? 0));

  return (
    <>
      <figure className="experiment-chart" aria-labelledby="flood-weather-caption">
        <figcaption id="flood-weather-caption">Total prévu par jour (mm)</figcaption>
        <ul>
          {forecast.days.map(({ date, precipitationMm }) => (
            <li key={date} className="experiment-chart-row">
              <time dateTime={date}>{dateLabel(date)}</time>
              <strong>{precipitationMm === null ? "Indisponible" : `${numberLabel(precipitationMm, 2)} mm`}</strong>
              {precipitationMm !== null && (
                <div className="experiment-chart-track" aria-hidden="true">
                  <span style={{ width: `${(precipitationMm / chartMaximum) * 100}%` }} />
                </div>
              )}
            </li>
          ))}
        </ul>
      </figure>
      <p className="tool-muted"><time dateTime={forecast.retrievedAt}>Consultée le {localTimestamp.format(new Date(forecast.retrievedAt))}</time> · Heure du Maroc</p>
    </>
  );
}
