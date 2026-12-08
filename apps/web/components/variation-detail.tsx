"use client";

import { useCallback, useState } from "react";
import { api } from "../lib/api";
import { dateLabel, numberLabel } from "../lib/format";
import { offsetDay } from "../lib/observed-period";
import { emptyFilters, type VariationFinding } from "../lib/types";
import { useRemote } from "../lib/use-remote";
import { HistoryPanel } from "./history-panel";
import { ErrorState, LoadingState, Provenance } from "./status";

export function VariationDetail({ finding }: { finding: VariationFinding }) {
  const [attempt, setAttempt] = useState(0);
  const day = finding.observation_date;
  const load = useCallback(async (signal: AbortSignal) => {
    const [history, sources, imports] = await Promise.all([
      api.history(finding.reservoir_id, {
        ...emptyFilters,
        data_kind: "OFFICIAL",
        source_id: finding.source_id,
        start_date: offsetDay(day, -7),
        end_date: offsetDay(day, 7),
      }, signal),
      api.sources(signal),
      api.imports(signal),
    ]);
    const source = sources.items.find((item) =>
      item.source_id === finding.source_id && item.verification_status === "VERIFIED",
    );
    const rows = history.items.filter((row) =>
      row.data_kind === "OFFICIAL" && row.source_id === finding.source_id,
    );
    const observation = rows.find((row) => row.observation_date === day);
    const workbook = imports.items.find((item) =>
      item.id === observation?.ingestion_run_id && item.sha256 === finding.file_sha256,
    );
    return { rows, source, observation, workbook };
  }, [finding, day]);
  const detail = useRemote(`${finding.reservoir_id}:${finding.source_id}:${day}:${attempt}`, load);

  if (detail.loading) return <LoadingState />;
  if (detail.error) return <ErrorState message={detail.error.message} retry={() => setAttempt(attempt + 1)} />;

  const { observation, source, workbook, rows } = detail.data ?? {};
  return (
    <>
      <section className="panel quality-journal">
        <Provenance kind="OFFICIAL" />
        <h2>{finding.reservoir_name} · {dateLabel(day)}</h2>
        <dl className="tool-metrics">
          <div><dt>Réserve signalée</dt><dd>{numberLabel(finding.storage_mm3, 3)} Mm³</dd></div>
          <div><dt>Variation sur 1 jour</dt><dd>{numberLabel(finding.delta_1d_mm3, 3)} Mm³</dd></div>
          <div><dt>Variation sur 7 jours</dt><dd>{numberLabel(finding.delta_7d_mm3, 3)} Mm³</dd></div>
        </dl>
        <p>Isolation Forest examine les deux écarts ensemble et les compare à l’historique de ce barrage.</p>
        <p>
          <strong>Classeur d’origine </strong>
          {workbook?.resource_url ? (
            <a href={workbook.resource_url}>{workbook.filename}</a>
          ) : workbook?.filename ?? "Classeur indisponible dans le journal d’import."}
        </p>
        <p><strong>Date de publication </strong>{dateLabel(observation?.published_at)}</p>
        {source?.dataset_url && <p><a href={source.dataset_url}>Ouvrir la fiche source officielle</a></p>}
        <details className="tool-fingerprint">
          <summary>Empreinte SHA-256 du classeur</summary>
          <code>{finding.file_sha256}</code>
        </details>
      </section>
      {source && observation && rows && (
        <HistoryPanel rows={rows} name={finding.reservoir_name} sources={[source]} highlightDate={day} />
      )}
      <a href="#releves-a-verifier">Revenir à la liste des relevés</a>
    </>
  );
}
