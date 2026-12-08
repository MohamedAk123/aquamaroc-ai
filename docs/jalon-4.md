# Jalon 4 — Cartographie et qualité

Sur le Web, la page [Carte](http://127.0.0.1:3000/carte) propose la recherche,
les filtres par bassin, période, source et tranche de remplissage. Le taux est
celui du dernier relevé disponible dans la période choisie. Un panneau textuel
donne accès aux relevés des barrages, y compris en l’absence de coordonnées.
Le même fond MapLibre GL JS est utilisé sur le tableau de bord.

Les cinq barrages du catalogue Tensift ont un repère WGS 84 et une source
géographique consultable. Les relevés restent attribués à l’ABHT.

| Nom dans les relevés | Repère cartographique et rapprochement |
| --- | --- |
| Yacoub El Mansour | [Localisation à Ouirgane](https://en.wikipedia.org/wiki/Yacoub_el_Mansour_Dam) et [objet OpenStreetMap](https://www.openstreetmap.org/relation/2815662) |
| Lalla Takerkoust | [Barrage Cavagnac, aussi appelé Lalla Takerkoust](https://mapcarta.com/fr/17452876) |
| Sd Mohamed Ben Slimane El Jazouli | [Ouvrage cartographié près de Targante](https://www.openstreetmap.org/way/100597520) et [situation sur l’Igouzoulen](https://saidi.ma/memoires/bougrine-gouahi.pdf#page=14) |
| Abou El Abess Sebti | [Ouvrage de Taskourt](https://www.openstreetmap.org/way/197833109) et [changement de nom documenté par le LPEE](https://www.lpee.ma/sites/default/files/documents_publications/LPEE%20Mag%2067_0.pdf#page=20) |
| Bge My abdrhmane | [Ouvrage de Zerrar](https://www.openstreetmap.org/relation/9846279) recoupé avec [l’inauguration de Moulay Abderrahmane sur l’oued Ksoub](https://www.fedenerg.ma/2020/01/29/essaouira-des-projets-hydrauliques-consacrant-la-vision-royale-dun-developpement-durable-et-integre/) |

Les trois repères OpenStreetMap d’El Jazouli, Taskourt et Zerrar correspondent
au centre de l’emprise de l’ouvrage. La commande locale
`python -m pipelines.ingestion.import_tensift --catalog-only` en mode
`APP_MODE=official` renseigne les coordonnées manquantes du catalogue.
Elle journalise les divergences et conserve les coordonnées déjà présentes.

Le fond de repérage est fourni par [OpenStreetMap](https://www.openstreetmap.org/copyright).
Son chargement dépend du réseau et d’un navigateur compatible WebGL.

Sur la page [Qualité](http://127.0.0.1:3000/qualite), le journal affiche le
fichier, son empreinte, sa source, la date de vérification de celle-ci, la date
d’import, l’état et le ratio de lignes acceptées. Le tableau de couverture
compte les jours observés entre les deux dates extrêmes de chaque série
(barrage, source, statut), sans extrapoler au-delà de la période observée. Le
journal des anomalies affiche les motifs de rejet enregistrés, avec filtres
par import et par statut ouvert. L’export CSV porte sur la sélection entière.
Les valeurs brutes rejetées et les chemins d’archives restent internes.

Les trois points d’accès paginés sont `GET /api/v1/data/quality/imports`,
`GET /api/v1/data/quality/coverage` et `GET /api/v1/data/quality/issues`.
Ils respectent le mode configuré. Le mode officiel contient trois imports,
460 observations, cinq séries de 92 jours chacune et aucun rejet enregistré.
Ces contrôles portent sur les données et ne valent pas alerte hydrologique.

La compilation Docker, Ruff, ESLint et TypeScript ont réussi. Pytest a exécuté
44 tests avec une base PostgreSQL isolée et `APP_MODE=demo` pour les fixtures.
Les six parcours Playwright ont réussi sur le Web officiel, sur ordinateur et
mobile. Ils se lancent depuis `apps/web` avec le Web et l’API
démarrés, via `E2E_EXTERNAL_SERVER=1` et
`npm run test -- geographic.spec.ts map-markers.spec.ts`. Le marqueur et
l’anomalie utilisés par ces tests sont injectés uniquement dans le navigateur
de test. Le mode officiel reste actif sur les services locaux.
