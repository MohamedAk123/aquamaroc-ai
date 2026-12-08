# Prévision conditionnée par les bulletins mensuels du Tensift

La variante proposée estime la réserve de fin du mois suivant, par barrage,
en Mm³. La prévision est datée du jour où le bulletin utilisé est disponible.
Elle peut être comparée à la valeur observée en fin de mois lorsque le bulletin
suivant paraît. Cette cible mensuelle est distincte des horizons fixes J+7 et J+30.

| Mois des relevés | Métadonnée de la ressource actuellement référencée |
|---|---|
| Août 2026 | Téléversement documenté le 6 octobre. [Journal du portail](https://www.data.gov.ma/data/dataset/changes/6e5305be-b166-4012-94ac-0e0d9b2dc426) |
| Septembre 2026 | Création de la ressource et dernière mise à jour des données le 2 octobre. [Fiche de la ressource](https://data.gov.ma/data/fr/dataset/situation-journaliere-des-barrages-dans-le-bassin-du-tensift-aout-2026/resource/57580e59-8b9c-4bde-bf9f-2a25107bbf6e?view_id=27240bf2-7196-4215-aaca-02e912307930) |
| Octobre 2026 | Création de la ressource et dernière mise à jour des données le 4 novembre. [Fiche de la ressource](https://data.gov.ma/data/dataset/situation-journaliere-des-barrages-dans-le-bassin-du-tensift/resource/aae7d44c-6170-45cf-a21a-9a6fde498c3a?inner_span=True) |

Ces métadonnées concernent les ressources du portail. Elles ne sont pas
recopiées dans le champ de publication de chacun des 460 relevés. Notamment,
le téléversement de la ressource d’août référencée aujourd’hui est postérieur
à celui de septembre. Une ancienne version d’août peut avoir été accessible
plus tôt. Sa date et ses octets doivent être vérifiés avant de l’utiliser
pour reconstituer une prévision historique.

### Protocole lorsque les archives seront disponibles

1. Archiver chaque bulletin et chaque révision avec le mois couvert, l’URL
   d’origine, l’empreinte du fichier et la date à partir de laquelle cette
   version est attestée accessible. Pour les bulletins futurs, enregistrer
   aussi la première réception observée par le projet.
2. Pour chaque date d’émission, reconstruire l’information disponible ce
   jour-là. Prendre la réserve mesurée le dernier jour du mois suivant comme
   cible. Exclure les cas où cette date est déjà passée au moment de
   l’émission, où le relevé de fin de mois manque ou où la version exacte
   n’est pas reconstituable. Fixer la version de référence utilisée pour
   évaluer les cibles révisées.
3. Séparer entraînement, validation et test final sur des mois communs à
   tous les barrages. À chaque frontière, exclure les exemples dont le bulletin
   cible n’était pas encore disponible. Comparer CatBoost, XGBoost et LightGBM
   à la dernière réserve connue sur les mêmes cas et sélectionner sur la
   validation uniquement.

### Verdict actuel

Août, septembre et octobre fournissent au plus deux transitions calendaires
adjacentes avant les contrôles de disponibilité. Répéter chaque transition
sur cinq barrages n’ajoute aucune période indépendante. Il est impossible
de constituer trois blocs non vides pour une comparaison équitable.
La variante mensuelle reste donc `insufficient_history`. Aucun modèle
n’a été entraîné et le mode officiel de l’application est inchangé.

### Rejeu à J+7 après la publication du 2 octobre 2026

La référence de persistance conserve, pour chaque barrage, le taux du
30 septembre disponible à la publication du classeur de septembre le 2 octobre.
La cible du 9 octobre provient du classeur d’octobre ajouté le 4 novembre.
Les deux éditions ont été sélectionnées par empreinte SHA-256 dans la base
locale auditée. [Publication de septembre](https://www.data.gov.ma/data/fr/dataset/changes/5743487f-9003-49f7-baea-0f31968b662f) · [Publication d’octobre](https://www.data.gov.ma/data/fr/dataset/changes/cd9229fa-1014-476c-97c6-d32e8a257798)

| Barrage | Taux estimé (%) | Taux observé le 9 octobre (%) | Écart absolu (points) |
|---|---:|---:|---:|
| Abou El Abess Sebti | 81,4931 | 80,33 | 1,1631 |
| Bge My abdrhmane | 81,7698 | 80,92 | 0,8498 |
| Lalla Takerkoust | 73,9433 | 66,00 | 7,9433 |
| Sd Mohamed Ben Slimane El Jazouli | 68,9439 | 67,72 | 1,2239 |
| Yacoub El Mansour | 72,4282 | 73,31 | 0,8818 |

L’erreur absolue moyenne est de **2,4124 points de pourcentage** sur cinq
barrages à une seule date d’émission. Ce rejeu est calculé sans entraînement.
La cible à J+30 pour cette émission est le 1er novembre et se situe hors des
classeurs audités. Les décisions d’éligibilité à J+7 et J+30 restent
`insufficient_history`.

Les bulletins nationaux Maa Dialna comportent des relevés par barrage, dont
ceux du Tensift. Les éditions repérées montrent que la collecte mérite d’être
poursuivie. Les dates imprimées documentent les observations. Il faut encore
établir quand chaque version a été mise à disposition, la continuité de la série
et la concordance des identifiants avant de l’utiliser pour un benchmark.
[Bulletin du 9 novembre](https://www.maadialna.ma/sites/default/files/barrages/2026-11-09/fr/etat_global.pdf#page=9) · [Bulletin du 18 novembre](https://maadialna.ma/sites/default/files/barrages/2026-11-18/fr/etat_global.pdf#page=9) · [Bulletin du 30 novembre](https://www.maadialna.ma/sites/default/files/barrages/2026-11-30/ar/etat_global.pdf)
