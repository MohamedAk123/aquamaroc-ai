"""Repères cartographiques documentés des barrages du catalogue officiel Tensift.

Chaque triplet donne la latitude, la longitude (WGS 84) et la source du point.
Les repères géographiques sont indépendants des mesures hydrologiques de l'ABHT.
"""

TENSIFT_LOCATIONS = {
    "Yacoub El Mansour": (
        "31.1899028",
        "-8.0882333",
        "https://en.wikipedia.org/wiki/Yacoub_el_Mansour_Dam",
    ),
    "Lalla Takerkoust": (
        "31.3548",
        "-8.13603",
        "https://mapcarta.com/fr/17452876",
    ),
    "Sd Mohamed Ben Slimane El Jazouli": (
        "31.1002651",
        "-9.6367714",
        "https://www.openstreetmap.org/way/100597520",
    ),
    "Abou El Abess Sebti": (
        "31.1802929",
        "-8.4775783",
        "https://www.openstreetmap.org/way/197833109",
    ),
    "Bge My abdrhmane": (
        "31.3514979",
        "-9.5739662",
        "https://www.openstreetmap.org/relation/9846279",
    ),
}
