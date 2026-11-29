# Third-party data

## GeoNames

`Packages/LumiCore/Sources/LumiCore/Resources/cities.tsv` is derived from the GeoNames geographical database (https://www.geonames.org), the `cities15000` set of places with a population of 15,000 or more. GeoNames data is licensed under the [Creative Commons Attribution 4.0 License](https://creativecommons.org/licenses/by/4.0/).

The table keeps seven columns per city: GeoNames id, name, country code, first-level administrative code, latitude, longitude and population. It is produced by `tools/build_cities.py`. The current file holds 34,006 cities and was generated on 29 November 2026 from the copy of `cities15000` shipped in version 3.0.2 of the `geonamescache` Python package.

The app must credit GeoNames on its About screen.
