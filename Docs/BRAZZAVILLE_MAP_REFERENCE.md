# CONGO LIFE — Référence géographique de Brazzaville

## Objectif
Remplacer le bloc urbain arbitraire par une carte jouable construite à partir de données géographiques ouvertes. La carte du jeu doit respecter les relations spatiales réelles, les axes routiers, les quartiers, le fleuve Congo et l'emplacement de l'aéroport Maya-Maya.

## Source cartographique
- OpenStreetMap (OSM) : géométrie des rues, routes, bâtiments et lieux nommés.
- Les cartes touristiques et le Schéma directeur d'urbanisme servent de contrôle visuel et de référence pour les grands axes.
- Attribution obligatoire dans le jeu : « © contributeurs OpenStreetMap ».

## Découpage administratif à représenter
1. Makélékélé
2. Bacongo
3. Poto-Poto
4. Moungali
5. Ouenzé
6. Talangaï
7. Mfilou
8. Madibou
9. Djiri

Les limites exactes seront prises dans les relations administratives OSM lorsqu'elles sont disponibles. Ne pas dessiner les limites à partir de simples centres approximatifs.

## Repères structurants à intégrer
- Fleuve Congo et berges à l'est/sud-est du tissu urbain.
- Centre-ville, port et grands équipements centraux.
- Bacongo et Makélékélé au sud/sud-ouest du centre.
- Poto-Poto et Ouenzé au nord/nord-est du centre.
- Moungali et Talangaï dans les secteurs nord et nord-est.
- Mfilou et Madibou dans les secteurs ouest et sud-ouest.
- Djiri dans le secteur nord.
- Aéroport international Maya-Maya, à son emplacement géographique réel, avec ses pistes, taxiways, terminaux et accès.

## Axes et lieux nommés à contrôler
- Avenue de la Paix
- Avenue Foch
- Boulevard Denis Sassou Nguesso
- Avenue de la Corniche
- Avenue de l'OUA
- Avenue Savorgnan de Brazza
- Rond-point Poto-Poto
- Rond-point de la Poste
- Rond-point de la Coupole
- Rond-point du CCF
- Rond-point du CMG
- Rond-point Case de Gaulle
- Tour Nabemba, Basilique Sainte-Anne, gare, port et Mémorial Marien-Ngouabi.

Les noms et tracés finaux doivent être repris des données OSM et vérifiés sur les cartes de référence, pas positionnés au jugé.

## Pipeline cartographique
1. Télécharger l'extrait OSM correspondant à l'emprise urbaine de Brazzaville.
2. Conserver les géométries réelles et leurs tags : routes, bâtiments, eau, espaces verts, lieux et limites administratives.
3. Projeter les coordonnées géographiques en mètres dans un repère local du jeu.
4. Générer les routes depuis leurs polylignes, les bâtiments depuis leurs polygones et les zones depuis leurs limites.
5. Découper la ville en secteurs chargés à la demande pour préserver les performances Android.
6. Ajouter ensuite les matériaux, façades, enseignes, mobilier urbain, circulation et PNJ.

## Règles de fidélité
- Ne pas inventer un quadrillage uniforme pour toute la ville.
- Ne pas déplacer l'aéroport pour des raisons de commodité de scène.
- Ne pas prétendre que les façades ou détails sont exacts si seules les empreintes OSM sont disponibles.
- Commencer par une carte géographique fidèle et un blockout léger, puis détailler les quartiers progressivement.
- Préserver une échelle cohérente en mètres et documenter toute simplification.

## Licence et attribution
Les données OSM sont disponibles sous ODbL. Afficher l'attribution aux contributeurs OpenStreetMap dans les crédits du jeu et respecter les conditions de partage applicables aux bases dérivées.
