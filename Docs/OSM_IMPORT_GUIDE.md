# Importer OSM — CONGO LIFE

## Source et couverture
Le référentiel géographique du prototype est OpenStreetMap. Pour Brazzaville, les données OSM publiques recensent routes, bâtiments et points d'intérêt ; un inventaire récent de la zone municipale rapporte plus de 145 000 empreintes de bâtiments et environ 1 556 km de voies. Ces nombres sont indicatifs et dépendent de la date et du périmètre d'extraction. Source de contrôle : https://osm2cdr.com/en/map/congo/brazzaville-departement/brazzaville/

Un extrait régional gratuit est disponible chez Geofabrik : https://download.geofabrik.de/africa/congo-brazzaville/

## Procédure
1. Exécuter `python Tools/fetch_brazzaville_osm.py` dans un environnement Python avec `requests`.
2. Le GeoJSON est enregistré dans `Assets/MapData/brazzaville_osm.geojson`.
3. Dans Godot, ajouter un nœud Node3D à la scène et lui attacher `Scripts/osm_city_generator.gd`.
4. Conserver le générateur historique uniquement comme fallback si le GeoJSON n'est pas disponible.
5. Vérifier les coordonnées, l'échelle, les intersections et les collisions dans Godot avant de fusionner la branche.

## Éléments actuellement interprétés par le prototype
- Routes et pistes d'aéroport : segments 3D simples, largeur approximée selon la catégorie OSM.
- Bâtiments : volumes rectangulaires avec collision, hauteur approximée à partir des niveaux ou de la hauteur déclarée.
- Surfaces : certains polygones `natural`, `landuse`, `leisure`, `water` et `aeroway=apron` sont triangulés et colorés selon leur catégorie.
- Eau linéaire : certains `waterway=*` sont représentés par des bandes bleues simplifiées.
- Points d'intérêt : les nœuds `amenity`, `shop`, `tourism`, `place`, `healthcare` et `historic` deviennent des marqueurs temporaires.

## Limites du premier importeur
- Les routes sont dessinées comme des segments rectangulaires simples, sans trottoirs, carrefours complexes ni marquages.
- Les bâtiments sont des volumes rectangulaires basés sur l'emprise et non des façades fidèles.
- Les relations OSM complexes et les multipolygones ne sont pas encore reconstruits ; les trous dans les polygones ne sont pas pris en charge.
- Les marqueurs de points d'intérêt sont provisoires : ils ne constituent pas encore des bâtiments interactifs ni des commerces visitables.
- Les polygones sont triangulés, mais les bâtiments restent des boîtes alignées sur leurs axes et ne suivent pas précisément les contours.
- Le chargement est monolithique : le streaming par quartiers et le niveau de détail sont des étapes obligatoires avant une grande carte Android.
- L'importeur utilise un repère local centré sur 15.243° E, 4.263° S ; l'origine peut être ajustée pour le gameplay.
- Le script n'a pas encore été exécuté dans Godot : syntaxe, rendu, performances et collisions doivent être validés dans l'éditeur avant toute version jouable.

## Références
- OpenStreetMap : https://www.openstreetmap.org/
- Geofabrik Congo-Brazzaville : https://download.geofabrik.de/africa/congo-brazzaville/
- Schéma directeur d'urbanisme de Brazzaville (carte habitat) : https://www.unicongo.cg/wp-content/uploads/2024/10/Schemas-Directeurs-dUrbanisme-de-Brazzaville.pdf
- Attribution requise : © contributeurs OpenStreetMap (ODbL).
