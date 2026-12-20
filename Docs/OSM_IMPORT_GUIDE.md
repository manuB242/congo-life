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

## Limites du premier importeur
- Les routes sont dessinées comme des segments rectangulaires simples, sans trottoirs, carrefours complexes ni marquages.
- Les bâtiments sont des volumes rectangulaires basés sur l'emprise et non des façades fidèles.
- Les relations OSM complexes et les multipolygones ne sont pas encore reconstruits.
- Le chargement est monolithique : le streaming par quartiers et le niveau de détail sont des étapes obligatoires avant une grande carte Android.
- L'importeur utilise un repère local centré sur 15.243° E, 4.263° S ; l'origine peut être ajustée pour le gameplay.

## Références
- OpenStreetMap : https://www.openstreetmap.org/
- Geofabrik Congo-Brazzaville : https://download.geofabrik.de/africa/congo-brazzaville/
- Schéma directeur d'urbanisme de Brazzaville (carte habitat) : https://www.unicongo.cg/wp-content/uploads/2024/10/Schemas-Directeurs-dUrbanisme-de-Brazzaville.pdf
- Attribution requise : © contributeurs OpenStreetMap (ODbL).
