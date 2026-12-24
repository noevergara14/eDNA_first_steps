#!/usr/bin/env python3

import csv
from collections import defaultdict
from pathlib import Path

BASE = Path("results/09_taxonomy/NCBI")
METADATA = BASE / "reference/NCBI_eukaryotes_12S_ge50_metadata.tsv"

metadata = {}

with open(METADATA) as f:
    for row in csv.DictReader(f, delimiter="\t"):
        metadata[row["Sequence_ID"]] = row

def normalize_id(sseqid):
    parts = sseqid.split("|")
    for part in parts:
        if part.startswith("NCBI"):
            return part
    return sseqid

def clean_taxon(name):
    return name.strip()

def consensus_path(paths):
    if not paths:
        return ""

    split_paths = [p.split(";") for p in paths]
    common = []

    for taxa in zip(*split_paths):
        if len(set(taxa)) == 1:
            common.append(taxa[0])
        else:
            break

    return ";".join(common)

for method in ("SWARM", "VSEARCH"):

    infile = BASE / f"{method}_NCBI.tsv"
    outfile = BASE / f"{method}_NCBI_taxonomy.tsv"

    queries = defaultdict(list)

    with open(infile) as f:
        for line in f:
            fields = line.rstrip("\n").split("\t")

            qseqid = fields[0]
            sseqid = normalize_id(fields[1])

            if sseqid not in metadata:
                raise ValueError(f"ID no encontrado en metadatos: {sseqid}")

            queries[qseqid].append({
                "pident": float(fields[2]),
                "length": int(fields[3]),
                "qlen": int(fields[4]),
                "qcov": float(fields[5]),
                "evalue": float(fields[10]),
                "bitscore": float(fields[11]),
                "metadata": metadata[sseqid]
            })

    with open(outfile, "w", newline="") as f:
        writer = csv.writer(f, delimiter="\t")

        writer.writerow([
            "Consulta",
            "Identidad_pct",
            "Longitud_alineamiento",
            "Longitud_consulta",
            "Cobertura_pct",
            "Evalue",
            "Bitscore",
            "Mejores_hits_empatados",
            "Organismos_distintos",
            "Rutas_taxonomicas_distintas",
            "Consenso_taxonomico",
            "Hits_recuperados",
            "Limite_50"
        ])

        for query in sorted(queries):
            hits = queries[query]

            best_score = max(h["bitscore"] for h in hits)
            best_hits = [
                h for h in hits
                if h["bitscore"] == best_score
            ]

            representative = max(
                best_hits,
                key=lambda h: (
                    h["pident"],
                    h["qcov"],
                    h["length"]
                )
            )

            paths = []
            organisms = set()

            for hit in best_hits:
                row = hit["metadata"]
                organism = clean_taxon(row["Organismo"])
                taxonomy = row["Taxonomia"].strip()

                path = taxonomy.split(";") if taxonomy else []

                if organism and (not path or path[-1] != organism):
                    path.append(organism)

                paths.append(";".join(path))
                organisms.add(organism)

            distinct_paths = set(paths)
            consensus = consensus_path(paths)

            writer.writerow([
                query,
                representative["pident"],
                representative["length"],
                representative["qlen"],
                representative["qcov"],
                representative["evalue"],
                representative["bitscore"],
                len(best_hits),
                len(organisms),
                len(distinct_paths),
                consensus,
                len(hits),
                "SI" if len(hits) >= 50 and
                hits[-1]["bitscore"] == best_score else "NO"
            ])

    print(
        f"{method}: {len(queries)} consultas procesadas -> {outfile}"
    )
