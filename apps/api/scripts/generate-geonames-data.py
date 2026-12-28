#!/usr/bin/env python3
"""Generate the mobile GeoNames catalog and its initial PostgreSQL migration."""

import argparse
import csv
import json
import unicodedata
import zipfile
from pathlib import Path


ARABIC_FOLD = str.maketrans(
    {
        "\u0622": "\u0627",
        "\u0623": "\u0627",
        "\u0625": "\u0627",
        "\u0671": "\u0627",
        "\u0624": "\u0648",
        "\u0626": "\u064a",
        "\u0649": "\u064a",
        "\u0629": "\u0647",
        "\u0640": "",
    }
)
PUNCTUATION = " \t\r\n,.;:!?()[]{}<>/\\-'\"_+&"


def fold_character(character: str) -> str:
    if character.isspace():
        return " "
    if unicodedata.category(character).startswith("M"):
        return ""
    if unicodedata.category(character).startswith(("P", "S")):
        return " "

    decomposed = unicodedata.normalize("NFKD", character)
    without_marks = "".join(
        value
        for value in decomposed
        if not unicodedata.category(value).startswith("M")
    )
    return without_marks.translate(ARABIC_FOLD).lower()


def normalize(value: str) -> str:
    return " ".join("".join(fold_character(char) for char in value).split())


def preferred_name(current, candidate):
    if current is None or candidate[0] < current[0]:
        return candidate
    return current


def load_countries(path: Path):
    countries = {}
    country_ids = set()
    with path.open(encoding="utf-8") as source:
        for row in csv.reader(
            (line for line in source if not line.startswith("#")), delimiter="\t"
        ):
            if len(row) < 17:
                continue
            country_id = int(row[16])
            country_ids.add(country_id)
            countries[row[0]] = {
                "id": country_id,
                "code": row[0],
                "name": row[4],
                "nameFr": None,
                "nameAr": None,
            }
    return countries, country_ids


def load_cities(path: Path, countries):
    cities = []
    city_ids = set()
    with zipfile.ZipFile(path) as archive:
        member = next(name for name in archive.namelist() if name.endswith(".txt"))
        with archive.open(member) as source:
            for raw_line in source:
                row = raw_line.decode("utf-8").rstrip("\r\n").split("\t")
                if len(row) < 19:
                    continue
                geoname_id = int(row[0])
                country_code = row[8]
                if country_code not in countries:
                    continue
                city_ids.add(geoname_id)
                cities.append(
                    {
                        "id": geoname_id,
                        "name": row[1],
                        "country": country_code,
                        "nameFr": None,
                        "nameAr": None,
                        "population": int(row[14] or 0),
                        "timeZoneId": row[17],
                    }
                )
    return cities, city_ids


def attach_localized_names(path: Path, names, relevant_ids):
    with zipfile.ZipFile(path) as archive:
        member = next(
            name for name in archive.namelist() if name.endswith("alternateNamesV2.txt")
        )
        with archive.open(member) as source:
            for raw_line in source:
                row = raw_line.decode("utf-8").rstrip("\r\n").split("\t")
                if len(row) < 8 or row[2] not in ("fr", "ar"):
                    continue
                geoname_id = int(row[1])
                if geoname_id not in relevant_ids or not row[3]:
                    continue
                is_preferred = row[4] == "1"
                is_historic = row[7] == "1"
                is_short = len(row) > 5 and row[5] == "1"
                rank = (is_historic, not is_preferred, is_short, len(row[3]), int(row[0]))
                current = names.setdefault(geoname_id, {}).get(row[2])
                names[geoname_id][row[2]] = preferred_name(
                    current, (rank, row[3])
                )


def add_names(records, names_by_id):
    for record in records:
        localized = names_by_id.get(record["id"], {})
        record["nameFr"] = localized.get("fr", (None, None))[1]
        record["nameAr"] = localized.get("ar", (None, None))[1]


def sql_string(value: str) -> str:
    return "'" + value.replace("'", "''") + "'"


def build_migration(cities, output: Path):
    statements = [
        'CREATE TABLE "cities" (',
        '  "id" INTEGER NOT NULL,',
        '  "name" VARCHAR(200) NOT NULL,',
        '  "country_code" CHAR(2) NOT NULL,',
        '  "population" INTEGER NOT NULL,',
        '  CONSTRAINT "cities_pkey" PRIMARY KEY ("id")',
        ");",
        'CREATE INDEX "cities_country_code_name_idx" ON "cities"("country_code", "name");',
    ]
    for start in range(0, len(cities), 500):
        rows = cities[start : start + 500]
        values = ",\n".join(
            "  ({}, {}, {}, {})".format(
                city["id"],
                sql_string(city["name"]),
                sql_string(city["country"]),
                city["population"],
            )
            for city in rows
        )
        statements.append(
            'INSERT INTO "cities" ("id", "name", "country_code", "population")\n'
            f"VALUES\n{values};"
        )
    statements.extend(
        [
            'ALTER TABLE "trips" ADD COLUMN "origin_city_id" INTEGER, '
            'ADD COLUMN "destination_city_id" INTEGER;',
            'UPDATE "trips" AS trip SET "origin_city_id" = ('
            'SELECT CASE WHEN COUNT(*) = 1 THEN MIN(city."id") END '
            'FROM "cities" AS city '
            'WHERE LOWER(BTRIM(city."name")) = LOWER(BTRIM(trip."origin_city")) '
            ');',
            'UPDATE "trips" AS trip SET "destination_city_id" = ('
            'SELECT CASE WHEN COUNT(*) = 1 THEN MIN(city."id") END '
            'FROM "cities" AS city '
            'WHERE LOWER(BTRIM(city."name")) = LOWER(BTRIM(trip."destination_city")) '
            ');',
            'ALTER TABLE "trips" ADD CONSTRAINT "trips_origin_city_id_fkey" '
            'FOREIGN KEY ("origin_city_id") REFERENCES "cities"("id") '
            'ON DELETE RESTRICT ON UPDATE CASCADE, '
            'ADD CONSTRAINT "trips_destination_city_id_fkey" '
            'FOREIGN KEY ("destination_city_id") REFERENCES "cities"("id") '
            'ON DELETE RESTRICT ON UPDATE CASCADE;',
            'CREATE INDEX "trips_origin_city_id_destination_city_id_departure_at_idx" '
            'ON "trips"("origin_city_id", "destination_city_id", "departure_at");',
        ]
    )
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text("\n\n".join(statements) + "\n", encoding="utf-8")


def build_timezone_migration(cities, output: Path):
    statements = ['ALTER TABLE "cities" ADD COLUMN "time_zone_id" VARCHAR(64);']
    for start in range(0, len(cities), 500):
        rows = cities[start : start + 500]
        values = ",\n".join(
            "  ({}, {})".format(city["id"], sql_string(city["timeZoneId"]))
            for city in rows
        )
        statements.append(
            'UPDATE "cities" AS city SET "time_zone_id" = source."time_zone_id" '
            "FROM (VALUES\n"
            f'{values}\n) AS source("id", "time_zone_id") '
            'WHERE city."id" = source."id";'
        )
    statements.append(
        'ALTER TABLE "cities" ALTER COLUMN "time_zone_id" SET NOT NULL;'
    )
    statements.append(
        'UPDATE "trips" AS trip SET "departure_local_at" = '
        "to_char(trip.\"departure_at\" AT TIME ZONE city.\"time_zone_id\", "
        "'YYYY-MM-DD\"T\"HH24:MI') "
        'FROM "cities" AS city '
        'WHERE trip."origin_city_id" = city."id" '
        'AND trip."departure_local_at" IS NULL;'
    )
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text("\n\n".join(statements) + "\n", encoding="utf-8")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--cities", type=Path, required=True)
    parser.add_argument("--alternate-names", type=Path, required=True)
    parser.add_argument("--country-info", type=Path, required=True)
    parser.add_argument("--mobile-output", type=Path, required=True)
    parser.add_argument("--migration-output", type=Path, required=True)
    parser.add_argument("--time-zone-migration-output", type=Path, required=True)
    parser.add_argument("--dataset-date", required=True)
    args = parser.parse_args()

    countries, country_ids = load_countries(args.country_info)
    cities, city_ids = load_cities(args.cities, countries)
    localized_names = {}
    attach_localized_names(
        args.alternate_names, localized_names, city_ids.union(country_ids)
    )
    add_names(cities, localized_names)
    for country in countries.values():
        localized = localized_names.get(country["id"], {})
        country["nameFr"] = localized.get("fr", (None, None))[1]
        country["nameAr"] = localized.get("ar", (None, None))[1]

    fold_characters = set(PUNCTUATION).union(
        chr(code_point) for code_point in ARABIC_FOLD.keys()
    )
    records_for_search = []
    for city in cities:
        country = countries[city["country"]]
        values = [
            city["name"],
            city["nameFr"],
            city["nameAr"],
            country["name"],
            country["nameFr"],
            country["nameAr"],
        ]
        values = [value for value in values if value]
        values.extend(
            [
                f'{city["name"]} {country["name"]}',
                f'{city["nameFr"] or city["name"]} '
                f'{country["nameFr"] or country["name"]}',
                f'{city["nameAr"] or city["nameFr"] or city["name"]} '
                f'{country["nameAr"] or country["nameFr"] or country["name"]}',
            ]
        )
        fold_characters.update(values_char for value in values for values_char in value)
        records_for_search.append((city, values))
    for character in tuple(fold_characters):
        fold_characters.update(unicodedata.normalize("NFKD", character))

    normalization = {
        str(ord(character)): fold_character(character)
        for character in fold_characters
    }
    for city, values in records_for_search:
        city["searchText"] = "\n".join(
            dict.fromkeys(normalize(value) for value in values)
        )

    catalog = {
        "source": "GeoNames cities15000",
        "sourceUrl": "https://www.geonames.org/",
        "license": "Creative Commons Attribution (CC-BY)",
        "datasetDate": args.dataset_date,
        "normalization": normalization,
        "countries": sorted(countries.values(), key=lambda item: item["code"]),
        "cities": [
            {key: value for key, value in city.items() if key != "timeZoneId"}
            for city in cities
        ],
    }
    args.mobile_output.parent.mkdir(parents=True, exist_ok=True)
    args.mobile_output.write_text(
        json.dumps(catalog, ensure_ascii=False, separators=(",", ":")) + "\n",
        encoding="utf-8",
    )
    build_migration(cities, args.migration_output)
    build_timezone_migration(cities, args.time_zone_migration_output)
    print(
        f"Generated {len(cities)} cities for "
        f"{len(countries)} countries: {args.mobile_output} and {args.migration_output}"
    )


if __name__ == "__main__":
    main()
