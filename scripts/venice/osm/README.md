# OpenStreetMap extracts for level 3's stages

Map data © OpenStreetMap contributors (ODbL 1.0, https://osm.org/copyright).

- `lido.json`: the outline of the Isola del Lido (OSM relation 2681475), as Nominatim returned it
  (search "Isola del Lido", `polygon_geojson=1`), kept as returned. Read by `../lido_trace.py`.

The other real anchors of the stages (the Basilica, the Doge's palace, the campanile, the campi, the
rii and San Nicolo: metres from the Basilica's centre) are listed in `docs/VENICE.md`; they were read
from OpenStreetMap the same way, and `../plan.py` lays the stages out on them. Nothing here is loaded
by the game.
