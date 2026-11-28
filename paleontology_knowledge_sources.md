# Paleontology Knowledge Base Sources
### Research notes for building a paleontology AI agent skill (multi-agent)

Compiled: November 2026

---

## 1. Core fossil occurrence & taxonomy databases

### Paleobiology Database (PBDB) — the spine
- URL: https://paleobiodb.org | API: https://paleobiodb.org/data1.2/
- The single best general-purpose source. After nearly 20 years of collaborative effort involving more than 150 members and their students, the PBDB stands as one of the most scientifically productive geoinformatics initiatives in the sample-based Earth sciences.
- Scale: over 1.26 million fossil occurrences and over 570,000 taxonomic opinions, drawn from tens of thousands of references.
- Clean REST API covering occurrences, collections, taxa, references, and geologic time intervals. The API lets users develop custom, independently managed web, mobile, and desktop applications that leverage public PBDB data in near real-time.
- Taxonomy is dynamically generated (not static/fiat) from separately managed taxonomic authority and opinion data — important to model correctly in a taxonomy agent.
- Open-source core: the Perl code implementing the taxonomic algorithm is accessible at **github.com/paleobiodb/pbdb-new**.
- Paleogeographic reconstruction: PBDB collections are assigned paleogeographic coordinates based on present-day lat/long and geologic age using rotation models from Christopher Scotese and the GPlates API.

### paleobioDB (R package)
- CRAN package wrapping essentially every PBDB API endpoint, plus visualization/mapping helpers (`pbdb_occurrences`, `pbdb_map`, `pbdb_collections`, etc.).
- Good reference implementation for generating PBDB queries programmatically.

---

## 2. Geological / temporal context layer

### Macrostrat
- The geology/stratigraphy counterpart to PBDB — rock units, lithology, age models. PBDB occurrences are routinely cross-referenced against it for stratigraphic context.

### GPlates / Scotese rotation models
- Used for tectonic plate reconstruction — "what did the map look like when this organism was alive." Already integrated into PBDB's own geolocation pipeline and into the Earth Life Consortium API (supports reconstruction back to 580 Ma).

---

## 3. Paleoecology / Quaternary-focused

### Neotoma Paleoecology Database
- URL: https://www.neotomadb.org
- A community-curated data resource that supports interdisciplinary global change research by enabling broad-scale studies of taxon and community diversity, distributions, and dynamics, launched in 2009.
- Covers fossil pollen, diatoms, marine foraminifera, and fossil mammal data (includes legacy datasets like FAUNMAP and the Mexican Quaternary Mammal Database).
- Access via: map-based "Explorer" interface, a REST API, the `neotoma` R package, and DOIs for individual datasets.
- Best suited to Pleistocene–Holocene ecology/climate questions rather than deep time.

---

## 4. Specimen & collections aggregators

Useful for grounding occurrence data in actual vouchered specimens, images, and media.

### iDigBio
- Integrated Digitized Biocollections — started in 2012; as of mid-2016 contained 64.6 million vouchered specimen records and 14.5 million media records, including photos, 3D images, and sound.
- Aggregates museum and university collections (including iDigPaleo, the paleontology-specific portal).

### GBIF (Global Biodiversity Information Facility)
- The broadest biodiversity aggregator, spanning both extant and fossil records.
- GBIF aggregates data that are both Darwin Core (DwC) compliant and non-compliant, so expect some data-quality/schema inconsistency — plan for a reconciliation/cleaning step.

### Comparative note
A direct comparison study (mining the genus *Equus* across six databases — iDigBio, PBDB, VertNet, BISON, Neotoma, GBIF) found that of the six, **iDigBio, Paleobiology Database, and GBIF** were judged to be the most useful for fully understanding a taxon's spatiotemporal record. This is a solid basis for a "cross-database reconciliation" sub-agent that checks exactly these three sources.

---

## 5. Federation / interoperability layer

### Earth Life Consortium (ELC) / ePANDDA
- Provides an easy-to-use framework for the automated search and retrieval of paleobiodiversity data across several community-curated data resources.
- Currently integrates the Paleobiology Database and the Neotoma Paleoecology Database (with a test extension to the Strategic Environmental Archaeology Database).
- Returns data as JSON or CSV; supports tectonic-driven geographic reconstruction back to 580 Ma via Macrostrat and GPlates services.
- ePANDDA specifically builds the API bridge between PBDB (publication-derived) and iDigBio/iDigPaleo (specimen-derived) data.
- Good architectural model if you want one "meta-query" agent that fans out to multiple databases instead of hard-coding each source separately.

---

## 6. Code / tooling repositories

| Repo | What it does | Use as base for |
|---|---|---|
| `paleobiodb/pbdb-new` | The actual PBDB API & taxonomy-algorithm source (Perl) | Core data-access agent |
| `dsilvestro/PyRate` | Bayesian estimation of speciation, extinction, and preservation rates from fossil occurrence data | Macroevolution / diversification-rates agent |
| `brpetrucci/paleobuddy` | R package for simulating diversification dynamics, fossil records, and phylogenies | Simulation / teaching agent |
| `NESCent/FossilCalibrations` | Supports entry, sharing, and retrieval of structured data associated with fossil calibration dates, used for molecular-clock divergence dating, built around best practices from *Palaeontologia Electronica* | Phylogenetic calibration agent |
| CRAN `paleobioDB` | Full R wrapper for PBDB endpoints | Query-generation reference |

Also worth periodically browsing for newer/active projects:
- https://repos.ecosyste.ms/hosts/GitHub/topics/paleontology
- https://repos.ecosyste.ms/hosts/GitHub/topics/palaeontology

(These topic pages currently surface things like Dinopedia, dyno-globe, and fossil-image-segmentation tools — a good source of smaller, narrower agents: e.g., a fossil-image-ID agent.)

---

## 7. Meta-resource for prioritizing sources

A very recent systematic review is directly useful for deciding which databases to prioritize and for understanding sustainability/risk:

- A survey of **118 paleontological and Earth science databases** was conducted to assess database longevity, funding models, and interoperability, distinguishing "fundamental data" (direct observations/specimens) from "processed data" (interpreted/derived records) — a distinction worth encoding into your agents' data-provenance logic.
- Associated paper: *"Fossils for Future: the billion dollar case for palaeontology's digital infrastructure"* (Nature Ecology & Evolution, 2025/2026).
- **The underlying database inventory is published as open data on GitHub: `dowdingem/IRAL`** — essentially a spreadsheet cataloguing and rating most existing paleo databases (`Data/IRAL.csv`). This could directly seed the routing logic for "which database should I query for this question."

---

## Suggested agent breakdown

1. **Occurrence/taxonomy agent** → PBDB API
2. **Stratigraphy/geologic-age agent** → Macrostrat
3. **Paleoecology (Quaternary) agent** → Neotoma
4. **Specimen/media lookup agent** → iDigBio + GBIF
5. **Cross-database reconciliation agent** → ELC/ePANDDA-style fan-out query
6. **Macroevolution/diversification-rates agent** → PyRate-based methods
7. **Phylogenetic calibration agent** → NESCent Fossil Calibrations DB
8. **Meta-router agent** → IRAL database inventory, to pick the right source(s) per user question

---

## Sources
- [The Paleobiology Database application programming interface (Cambridge/Paleobiology)](https://www.cambridge.org/core/journals/paleobiology/article/paleobiology-database-application-programming-interface/4D20F5CAFA1B0AC7033975418668D82B)
- [paleobioDB CRAN package documentation](https://archive.linux.duke.edu/cran/web/packages/paleobioDB/refman/paleobioDB.html)
- [The Earth Life Consortium API (eScholarship)](https://escholarship.org/content/qt7gs0h1w1/qt7gs0h1w1.pdf)
- [Ecosyste.ms: GitHub topic "paleontology"](https://repos.ecosyste.ms/hosts/GitHub/topics/paleontology)
- [Ecosyste.ms: GitHub topic "palaeontology"](https://repos.ecosyste.ms/hosts/GitHub/topics/palaeontology)
- [NESCent/FossilCalibrations (GitHub)](https://github.com/NESCent/FossilCalibrations)
- [Fossils for Future: palaeontology database review (EcoEvoRxiv preprint)](https://ecoevorxiv.org/repository/object/10176/download/18815)
- [Fossils for Future supplementary data / IRAL GitHub repo](https://github.com/dowdingem/IRAL)
- [Horses in the Cloud: big data exploration of fossil and extant Equus (Cambridge/Paleobiology)](https://www.cambridge.org/core/product/36ACE4D162FB9876515B1B48B1501D88)
- [The Neotoma Paleoecology Database (Cambridge/Quaternary Research)](https://www.cambridge.org/core/product/1E1C9EB07ADFF01182BCB69A08E1C755)
- [Neotoma Paleoecology Database GBIF listing](https://gbif.org/publisher/97ed485e-17cf-4159-918f-1224026d2e6c)
- [Uhen — Integrating Paleontological and Neontological Data (iDigBio wiki)](https://idigbio.org/wiki/images/1/1c/Uhen_Berkeley_2017.pdf)
