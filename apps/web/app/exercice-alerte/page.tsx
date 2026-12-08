"use client";

import { useState } from "react";
import { Shell } from "../../components/shell";

const messages = {
  fr: {
    language: "fr",
    direction: "ltr",
    badge: "EXERCICE UNIQUEMENT",
    heading: "Simulation de montée des eaux",
    zone: ["Douar fictif A", "Quartier fictif B", "Zone fictive en aval"],
    duration: ["30 minutes", "1 heure", "2 heures"],
    instruction: ["Éloignez-vous des berges de l’oued.", "Ne traversez pas les routes inondées, même à pied.", "Évitez les zones basses."],
  },
  darija: {
    language: "ary",
    direction: "rtl",
    badge: "تمرين فقط",
    heading: "محاكاة ديال ارتفاع منسوب الما",
    zone: ["دوّار خيالي أ", "حي خيالي ب", "منطقة خيالية تحت السد"],
    duration: ["نص ساعة", "ساعة وحدة", "جوج سوايع"],
    instruction: ["بعدو على جناب الواد.", "ما تدوزوش من الطرقان اللي غمرها الما، حتى على رجليكم.", "بعدو على البلايص الواطية."],
  },
} as const;

export default function ExerciceAlerte() {
  const [language, setLanguage] = useState<keyof typeof messages>("fr");
  const [zone, setZone] = useState(0);
  const [duration, setDuration] = useState(0);
  const [instruction, setInstruction] = useState(0);
  const copy = messages[language];
  const notice = `${copy.zone[zone]} · ${copy.duration[duration]}. ${copy.instruction[instruction]}`;

  return (
    <Shell mode="demo">
      <div className="page-heading">
        <div>
          <h1>Simulateur d’annonce aux habitants</h1>
          <p>Préparez un message d’exercice pour une zone fictive. Les aperçus restent dans cette page.</p>
        </div>
      </div>
      <div className="tool-grid exercise-layout">
        <section className="panel quality-journal" aria-labelledby="scenario-title">
          <h2 id="scenario-title">Scénario de l’exercice</h2>
          <div className="tool-fields exercise-fields">
            <label>Zone fictive
              <select value={zone} onChange={(event) => setZone(Number(event.target.value))}>
                {messages.fr.zone.map((item, index) => <option key={item} value={index}>{item}</option>)}
              </select>
            </label>
            <label>Durée de l’exercice
              <select value={duration} onChange={(event) => setDuration(Number(event.target.value))}>
                {messages.fr.duration.map((item, index) => <option key={item} value={index}>{item}</option>)}
              </select>
            </label>
            <label>Consigne
              <select value={instruction} onChange={(event) => setInstruction(Number(event.target.value))}>
                {messages.fr.instruction.map((item, index) => <option key={item} value={index}>{item}</option>)}
              </select>
            </label>
            <label>Langue du message
              <select value={language} onChange={(event) => setLanguage(event.target.value === "darija" ? "darija" : "fr")}>
                <option value="fr">Français</option>
                <option value="darija">Darija</option>
              </select>
            </label>
          </div>
        </section>
        <div aria-live="polite">
          <section className="panel quality-journal" aria-labelledby="banner-title">
            <h2 id="banner-title">Aperçu de la bannière Web</h2>
            <div className="exercise-banner" lang={copy.language} dir={copy.direction}>
              <strong>{copy.badge}</strong>
              <h3>{copy.heading}</h3>
              <p>{notice}</p>
            </div>
          </section>
          <section className="panel quality-journal" aria-labelledby="sms-title">
            <h2 id="sms-title">Aperçu du SMS</h2>
            <p className="exercise-sms" lang={copy.language} dir={copy.direction}>
              <strong>{copy.badge}</strong> — {notice}
            </p>
          </section>
        </div>
      </div>
    </Shell>
  );
}
