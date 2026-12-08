import Link from "next/link";
import { Shell } from "../../../components/shell";
import { Provenance } from "../../../components/status";
import { readDemoForecast } from "../../../lib/demo-forecast";
import { dateLabel, numberLabel } from "../../../lib/format";
import flaml from "../../../public/experiences/flaml-demo.json";

export const dynamic = "force-dynamic";

const estimators: Record<string, string> = { catboost: "CatBoost", xgboost: "XGBoost", lgbm: "LightGBM" };
const validation = Object.entries(flaml.validation_mae_mm3).sort(([, left], [, right]) => left - right);
const flamlTestErrors = [
  { label: estimators[flaml.selected_estimator], value: flaml.test_metrics.flaml.mae_mm3 },
  { label: "Référence · apport de la veille", value: flaml.test_metrics.persistence.mae_mm3 },
];
const chartMax = Math.ceil(Math.max(...flamlTestErrors.map(({ value }) => value)) * 10) / 10 || 1;

export default async function Experiences() {
  const h2o = await readDemoForecast();
  const h2oUnit = h2o?.directFilling ? "points de pourcentage" : "Mm³";
  return (
    <Shell mode="demo">
      <div className="page-heading">
        <div>
          <h1>Carnet des expériences IA</h1>
          <p>Résultats des essais sur données synthétiques. Les deux expériences évaluent des cibles différentes.</p>
        </div>
        <Link href="/analyses-ia" className="button button-outline">Analyses IA</Link>
      </div>
      <div className="tool-grid">
        <article className="panel quality-journal experiment-card" aria-labelledby="flaml-title">
          <Provenance kind="DEMO" />
          <h2 id="flaml-title">FLAML {flaml.versions.flaml}</h2>
          <p><strong>Cible </strong>{flaml.task}.</p>
          <p><strong>Données </strong>{flaml.data_source}. Pluie, fonte et apport de la veille.</p>
          <p>{numberLabel(flaml.splits.train.rows, 0)} jours simulés pour l’entraînement, {flaml.splits.validation.rows} pour la validation et {flaml.splits.test.rows} pour le test chronologique.</p>
          <p><strong>Modèle retenu </strong>{estimators[flaml.selected_estimator]} après {flaml.max_trials} essais de validation.</p>
          <figure className="experiment-chart" aria-labelledby="flaml-test-caption">
            <figcaption id="flaml-test-caption">
              Erreur absolue moyenne sur le test synthétique (Mm³)
            </figcaption>
            <ul>
              {flamlTestErrors.map(({ label, value }) => (
                <li className="experiment-chart-row" key={label}>
                  <span>{label}</span>
                  <strong>{numberLabel(value, 3)} Mm³</strong>
                  <div className="experiment-chart-track" aria-hidden="true">
                    <span style={{ width: (100 * value) / chartMax + "%" }} />
                  </div>
                </li>
              ))}
            </ul>
            <div className="experiment-chart-scale" aria-hidden="true">
              <span>0</span>
              <span>{numberLabel(chartMax, 1)} Mm³</span>
            </div>
          </figure>
          <div className="journal-table" role="region" aria-label="Résultats de validation FLAML" tabIndex={0}>
            <table>
              <thead><tr><th scope="col">Candidat</th><th scope="col">Erreur absolue moyenne en validation (Mm³)</th></tr></thead>
              <tbody>{validation.map(([estimator, loss]) => (
                <tr key={estimator}><th scope="row">{estimators[estimator]}</th><td>{numberLabel(loss, 4)}</td></tr>
              ))}</tbody>
            </table>
          </div>
          <a href="/experiences/flaml-demo.json" download> Télécharger le rapport FLAML (JSON)</a>
        </article>
        <article className="panel quality-journal experiment-card" aria-labelledby="h2o-title">
          <Provenance kind="DEMO" />
          <h2 id="h2o-title">H2O AutoML</h2>
          {h2o ? (
            <>
              <p><strong>Cible </strong>{h2o.directFilling ? "Taux de remplissage" : "Variation de réserve"} à J+7.</p>
              <p><strong>Données </strong>Scénario hydrologique simulé pour {h2o.reservoirs.length} {h2o.reservoirs.length === 1 ? "barrage fictif" : "barrages fictifs"}.</p>
              <p>Prévision archivée du {dateLabel(h2o.issued)} au {dateLabel(h2o.target)}.</p>
              <p><strong>Modèle retenu </strong>{h2o.selected === "h2o_automl" ? "H2O AutoML" : "Persistance"}.</p>
              <dl className="tool-metrics">
                <div><dt>Erreur moyenne sur le test synthétique</dt><dd>{numberLabel(h2o.modelMae, 3)} {h2oUnit}</dd></div>
                <div><dt>Référence · dernière valeur connue</dt><dd>{numberLabel(h2o.persistenceMae, 3)} {h2oUnit}</dd></div>
              </dl>
              <details className="tool-fingerprint">
                <summary>Candidat H2O et run d’entraînement MLflow</summary>
                <p>{h2o.h2oCandidate}</p><code>{h2o.trainingRunId}</code>
              </details>
            </>
          ) : <p>Le rapport H2O du scénario hydrologique est indisponible sur cette instance.</p>}
          <Link href="/analyses-ia/prevision-demo">Consulter le scénario H2O</Link>
        </article>
      </div>
    </Shell>
  );
}
