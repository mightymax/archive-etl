# archive-etl

Maps IISG's OAI-PMH-harvested MARCXML archival descriptions to RDF: mostly
schema.org plus the [RiC-O](https://www.ica.org/standards/RiC/ontology)
`rico:RecordSet` type for what an archival unit actually is, and a small
`iisgv:` vocabulary for fields with no natural schema.org home. Aims at the
[NDE Schema.org Application Profile](https://docs.nde.nl/schema-profile/)
(SCHEMA-AP-NDE) -- persistent item URIs, `sdo:sdDatePublished` (typed
`xsd:dateTime`), `sdo:isPartOf` a dataset. See `archive_etl/nde_ap.py`'s
docstring for what's covered and what's deliberately left open.

**`sdo:name`/`sdo:description` are not language-tagged.** MARC 041 records
the language(s) of the *archival materials* (e.g. foreign correspondence),
not the language the finding-aid text is written in -- those routinely
differ (a Russian anarchist's papers, described in English). Tagging from
041 was tried and produced visibly wrong results (an English title tagged
`@rus`), so it was removed rather than shipped; see `datafields/f245.py`.

**Known gap:** MARC 100 (the archive's creator) currently only produces raw
`marc:100-1--a`/`marc:100-1--e` predicates, not a semantic `sdo:creator`
link -- that mapping was never built here (this mirrors how the source
TypeScript pipeline behaves too).

## Public instance

This pipeline's output is merged with six others into a single public
knowledge graph, browsable at **https://kb.zijdeman.nl** and queryable
directly at **https://sparql.zijdeman.nl** (or via QLever's own query UI
at **https://kg.zijdeman.nl**) -- see
[iisg-kb-viewer](https://github.com/knaw-iisg/iisg-kb-viewer) and
[triplestore](https://github.com/knaw-iisg/triplestore).

## Install

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -e ".[test]"
```

## Run

```bash
# Activate virtual environment:
source .venv/bin/activate

# All sample records under static/archive/sourceData/:
python -m archive_etl.cli --source fixtures --out archive.ttl

# Just one record, printed to stdout:
python -m archive_etl.cli --source fixtures --record-id ARCH00018

# Live OAI-PMH harvest of the full iish.archieven set (slow -- add --limit):
python -m archive_etl.cli --source oai --limit 50 --out archive.ttl
```

## Test

```bash
python -m pytest
```

## Docker

```bash
# Build and run the tests, then build the runtime image (Linux ARM64):
docker build --platform linux/arm64 --target test .
docker build --platform linux/arm64 -t archive-etl .

# Run the sample records and save the output in the current directory:
docker run --rm --user "$(id -u):$(id -g)" -v "$PWD:/data" \
  archive-etl --source fixtures --out /data/archive.ttl
```

After merging to `main`, push a version tag such as `v0.1.0`. GitHub Actions
builds and tests the ARM64 image, then publishes it to
`ghcr.io/knaw-iisg/archive-etl` with the version tag, a `sha-<commit>` tag,
and `latest`. The workflow uses `GITHUB_TOKEN`; no extra secret is needed.
Set the GHCR package visibility to public to allow pulls without credentials.

Pushing an `ldmax/...` branch also builds and tests the image, without publishing.
Once the workflow is on `main`, use **Actions → Build and publish container image
→ Run workflow** and select a branch to run it manually. Manual runs never publish.

```bash
# After the changes have been merged, tag the latest main (use a new version):
git fetch origin
git tag v0.1.0 origin/main
git push origin v0.1.0
```

## Layout

Mirrors [biblio-etl](https://github.com/knaw-iisg/biblio-etl)'s structure:

- `archive_etl/datafields/f<tag>.py` -- one MARC datafield tag per module.
- `archive_etl/pipeline.py` -- per-record orchestration: leader -> type,
  raw `marc:leader---`/`marc:NNN---` preservation for the leader and
  controlfields, then dispatches each datafield by tag.
- `archive_etl/nde_ap.py` -- record-level NDE AP enrichment (dataset link,
  `sdDatePublished`), applied after field mapping.
- `archive_etl/harvest.py` -- OAI-PMH client; `static/archive/sourceData/`
  fixtures are interchangeable inputs with it for `pipeline.process_record`.
