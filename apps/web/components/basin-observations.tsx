"use client";

import Link from "next/link";
import { useCallback, useEffect, useMemo, useState } from "react";
import { api } from "../lib/api";
import { dateLabel, numberLabel } from "../lib/format";
import { measurementNumber, monthBounds, monthlyComparison, observedDays, offsetDay, type ReservoirSeries } from "../lib/observed-period";
import { emptyFilters, type Source } from "../lib/types";
import { useRemote } from "../lib/use-remote";
import { Shell } from "./shell";
import { EmptyState, ErrorState, LoadingState, Provenance } from "./status";
import { Button } from "./ui/button";

async function loadCatalog(signal: AbortSignal) {
  const [basins, reservoirs, sources, coverage] = await Promise.all([
    api.basins(signal), api.reservoirs(signal), api.sources(signal), api.coverage(signal),
  ]);
  return {
    mode: coverage.mode,
    basins: basins.items,
    reservoirs: reservoirs.items,
    sources: sources.items.filter((source) => source.verification_status === "VERIFIED"),
    coverage: coverage.items.filter((row) => row.data_kind === "OFFICIAL"),
  };
}

const signed = new Intl.NumberFormat("fr-MA", { maximumFractionDigits: 3, signDisplay: "exceptZero" });
const bulletinMonth = new Intl.DateTimeFormat("fr-MA", { month: "long", year: "numeric", timeZone: "UTC" });

export function BasinObservations({ view }: { view: "replay" | "bulletin" }) {
  const [attempt, setAttempt] = useState(0);
  const [selectedBasin, setBasin] = useState("");
  const [selectedSource, setSource] = useState("");
  const [selectedMonth, setMonth] = useState("");
  const catalog = useRemote(`catalog:${attempt}`, loadCatalog);
  const available = useMemo(() => {
    const data = catalog.data;
    if (!data || data.mode !== "official") return [];
    const officialReservoirs = new Set(data.coverage.map((row) => row.reservoir_id));
    const basinIds = new Set(data.reservoirs.filter((row) => officialReservoirs.has(row.id)).map((row) => row.basin_id));
    return data.basins.filter((basin) => basinIds.has(basin.id));
  }, [catalog.data]);
  const basin = available.find((item) => item.id === selectedBasin) ?? available[0];
  const options = useMemo(() => {
    const data = catalog.data;
    if (!data || !basin) return [];
    const reservoirs = data.reservoirs.filter((item) => item.basin_id === basin.id);
    const byReservoir = new Set(reservoirs.map((item) => item.id));
    return data.sources.flatMap((source) => {
      const coverage = data.coverage.filter((row) => row.source_id === source.source_id && byReservoir.has(row.reservoir_id));
      if (!coverage.length) return [];
      const covered = new Set(coverage.map((item) => item.reservoir_id));
      return [{
        source,
        reservoirs: reservoirs.filter((item) => covered.has(item.id)),
        firstMonth: coverage.map((row) => row.first_date.slice(0, 7)).sort()[0],
        lastMonth: coverage.map((row) => row.last_date.slice(0, 7)).sort().at(-1)!,
      }];
    });
  }, [catalog.data, basin]);
  const option = options.find((item) => item.source.source_id === selectedSource) ?? options[0];
  const month = !option ? "" : selectedMonth >= option.firstMonth && selectedMonth <= option.lastMonth
    ? selectedMonth : option.lastMonth;
  const periodKey = `${basin?.id}:${option?.source.source_id}:${month}`;
  const loadHistory = useCallback(async (signal: AbortSignal): Promise<ReservoirSeries[]> => {
    if (!option || !month) return [];
    const { start, end } = monthBounds(month);
    const sourceId = option.source.source_id;
    const results: ReservoirSeries[] = [];
    for (let index = 0; index < option.reservoirs.length; index += 8) {
      const batch = option.reservoirs.slice(index, index + 8);
      const loaded = await Promise.all(batch.map(async (reservoir) => {
        const history = await api.history(reservoir.id, {
          ...emptyFilters,
          source_id: sourceId,
          data_kind: "OFFICIAL",
          start_date: start,
          end_date: end,
        }, signal);
        const rows = history.mode === "official" ? history.items : [];
        return {
          reservoir,
          observations: new Map(rows.filter((row) =>
            row.source_id === sourceId && row.data_kind === "OFFICIAL" &&
            row.observation_date >= start && row.observation_date <= end,
          ).map((row) => [row.observation_date, row] as const)),
        };
      }));
      results.push(...loaded);
    }
    return results;
  }, [option, month]);
  const history = useRemote(`${periodKey}:${attempt}`, loadHistory, Boolean(month && option));
  const error = catalog.error ?? history.error;
  const bulletin = view === "bulletin";

  return (
    <Shell mode={catalog.data?.mode}>
      <div className="page-heading basin-tool-heading">
        <div>
          <h1>{bulletin ? "Bulletin mensuel" : "Rejouer un épisode hydrologique"}</h1>
          <p>{bulletin ? "Comparez les réserves du bassin sur des dates communes." : "Suivez les barrages du bassin à la même date de relevé."}</p>
        </div>
        <Link className="button button-outline" href={bulletin ? "/rapports" : "/analyses"}>
          {bulletin ? "Tous les rapports" : "Analyses et tendances"}
        </Link>
      </div>
      {catalog.loading ? <LoadingState /> : catalog.error ? (
        <ErrorState message={catalog.error.message} retry={() => setAttempt(attempt + 1)} />
      ) : catalog.data?.mode !== "official" ? (
        <p className="panel quality-journal">Cette vue utilise les relevés du mode officiel.</p>
      ) : !option || !basin ? <EmptyState /> : (
        <>
          <div className="panel tool-fields basin-tool-toolbar" role="group" aria-label="Sélection des observations">
            <label>Bassin
              <select value={basin.id} onChange={(event) => {
                setBasin(event.target.value);
                setSource("");
                setMonth("");
              }}>
                {available.map((item) => <option key={item.id} value={item.id}>{item.name}</option>)}
              </select>
            </label>
            <label>Source
              <select value={option.source.source_id} onChange={(event) => {
                setSource(event.target.value);
                setMonth("");
              }}>
                {options.map(({ source }) => <option key={source.source_id} value={source.source_id}>{source.title}</option>)}
              </select>
            </label>
            <label>Mois d’observation
              <input type="month" value={month} min={option.firstMonth} max={option.lastMonth}
                onChange={(event) => setMonth(event.target.value)} />
            </label>
          </div>
          {history.loading ? <LoadingState /> : error ? (
            <ErrorState message={error.message} retry={() => setAttempt(attempt + 1)} />
          ) : history.data && (bulletin ? (
            <MonthlyBulletin series={history.data} basin={basin.name} month={month} source={option.source} />
          ) : (
            <ObservationReplay key={periodKey} series={history.data} source={option.source} />
          ))}
        </>
      )}
    </Shell>
  );
}

function ObservationReplay({ series, source }: { series: ReservoirSeries[]; source: Source }) {
  const days = useMemo(() => observedDays(series), [series]);
  const [index, setIndex] = useState(0);
  const [playing, setPlaying] = useState(false);
  const last = days.length - 1;
  const day = days[index];
  const advancing = playing && index < last;
  useEffect(() => {
    if (!advancing) return;
    const timeout = window.setTimeout(() => setIndex(index + 1), 900);
    return () => window.clearTimeout(timeout);
  }, [advancing, index]);

  if (!day) return <EmptyState />;
  const previousDay = offsetDay(day, -1);

  function select(index: number) {
    setPlaying(false);
    setIndex(index);
  }

  return (
    <section className="panel quality-journal tool-replay">
      <Provenance kind="OFFICIAL" />
      <h2>Relevés du {dateLabel(day)}</h2>
      <div className="replay-control">
        <label className="sr-only" htmlFor="replay-date">Date du relevé</label>
        <input id="replay-date" type="range" min={0} max={last} value={index}
          disabled={last === 0} aria-valuetext={dateLabel(day)} onChange={(event) => select(Number(event.target.value))} />
        <div className="replay-dates" aria-hidden="true"><span>{dateLabel(days[0])}</span><span>{dateLabel(days[last])}</span></div>
      </div>
      <div className="tool-actions">
        <Button variant="outline" disabled={index === 0} onClick={() => select(index - 1)}>Relevé précédent</Button>
        <Button disabled={last < 1} onClick={() => {
          if (index === last) setIndex(0);
          setPlaying(!advancing);
        }}>{advancing ? "Pause" : "Lire la chronologie"}</Button>
        <Button variant="outline" disabled={index === last} onClick={() => select(index + 1)}>Relevé suivant</Button>
        <span className="tool-muted">{index + 1} / {days.length} dates observées</span>
      </div>
      <div className="journal-table" role="region" aria-label="Observations à la date choisie" tabIndex={0}>
        <table>
          <thead><tr><th scope="col">Barrage</th><th scope="col">Réserve (Mm³)</th><th scope="col">Remplissage</th><th scope="col">Écart depuis la veille (Mm³)</th></tr></thead>
          <tbody>
            {series.map(({ reservoir, observations }) => {
              const row = observations.get(day);
              const storage = measurementNumber(row?.storage_mm3);
              const previous = measurementNumber(observations.get(previousDay)?.storage_mm3);
              const filling = measurementNumber(row?.filling_rate_pct);
              return (
                <tr key={reservoir.id}>
                  <th scope="row"><Link href={`/barrages/${reservoir.id}`}>{reservoir.name}</Link></th>
                  {row ? <>
                    <td>{numberLabel(storage, 3)}</td>
                    <td>{filling === null ? "Non disponible" : (
                      <span className="tool-filling">
                        <meter min={0} max={100} value={filling} aria-hidden="true" />
                        {numberLabel(filling)} %
                      </span>
                    )}</td>
                    <td>{storage === null || previous === null ? "Non disponible" : signed.format(storage - previous)}</td>
                  </> : <td colSpan={3}>Aucun relevé à cette date</td>}
                </tr>
              );
            })}
          </tbody>
        </table>
      </div>
      <p className="tool-muted">Source — {source.title}. La chronologie affiche les dates présentes dans les relevés du mois.</p>
    </section>
  );
}

function MonthlyBulletin({ series, basin, month, source }: {
  series: ReservoirSeries[];
  basin: string;
  month: string;
  source: Source;
}) {
  const comparison = monthlyComparison(series);
  const observations = series.reduce((total, item) => total + item.observations.size, 0);
  const monthLabel = bulletinMonth.format(new Date(`${month}-01T00:00:00Z`));
  const rises = comparison?.rows.filter((item) => item.delta > 0).length;
  const falls = comparison?.rows.filter((item) => item.delta < 0).length;
  return (
    <>
      <div className="tool-actions bulletin-print-toolbar">
        <Button disabled={!observations} onClick={() => window.print()}>Imprimer ou enregistrer en PDF</Button>
      </div>
      <article className="panel quality-journal monthly-bulletin" aria-labelledby="bulletin-title">
        <header className="bulletin-header">
          <Provenance kind="OFFICIAL" />
          <h2 id="bulletin-title">{basin} · {monthLabel}</h2>
          <p>Bulletin des réserves · {observations} relevés · {series.length} barrages suivis dans la source</p>
        </header>
        {comparison ? (
          <>
            <p>Comparaison du {dateLabel(comparison.start)} au {dateLabel(comparison.end)}, première et dernière dates du mois avec une réserve renseignée pour chaque barrage de la sélection.</p>
            <dl className="tool-metrics">
              <div><dt>Réserve totale à la dernière date</dt><dd>{numberLabel(comparison.closing, 3)} Mm³</dd></div>
              <div><dt>Variation totale</dt><dd>{signed.format(comparison.closing - comparison.opening)} Mm³</dd></div>
              <div><dt>Barrages en hausse / en baisse</dt><dd>{rises} / {falls}</dd></div>
            </dl>
            <div className="journal-table" role="region" aria-label="Réserves comparées par barrage" tabIndex={0}>
              <table>
                <thead><tr><th scope="col">Barrage</th><th scope="col">Réserve initiale (Mm³)</th><th scope="col">Réserve finale (Mm³)</th><th scope="col">Écart (Mm³)</th></tr></thead>
                <tbody>
                  {comparison.rows.map(({ reservoir, opening, closing, delta }) => (
                    <tr key={reservoir.id}><th scope="row">{reservoir.name}</th><td>{numberLabel(opening, 3)}</td><td>{numberLabel(closing, 3)}</td><td>{signed.format(delta)}</td></tr>
                  ))}
                </tbody>
              </table>
            </div>
          </>
        ) : (
          <>
            <h3>Couverture du mois</h3>
            <p>Le bilan des réserves nécessite deux dates communes avec des valeurs pour tous les barrages de la sélection.</p>
            <ul>{series.map(({ reservoir, observations }) => <li key={reservoir.id}>{reservoir.name} · {observations.size} relevés</li>)}</ul>
          </>
        )}
        <footer className="bulletin-source">
          <p>Source — {source.dataset_url ? <a href={source.dataset_url}>{source.title}</a> : source.title}.</p>
          {source.producer && <p>Producteur — {source.producer}.</p>}
          {source.license && <p>Licence — {source.license}.</p>}
          <p>AquaMaroc AI · Synthèse indépendante des relevés de la période.</p>
        </footer>
      </article>
    </>
  );
}
