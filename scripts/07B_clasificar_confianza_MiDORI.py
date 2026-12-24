#!/usr/bin/env python3

import csv
from pathlib import Path

BASE = Path("results/09_taxonomy")

METHODS = ["SWARM", "VSEARCH"]

def classify(row):
    identity = float(row["Identidad_pct"])
    alignment = int(row["Longitud_alineamiento"])
    coverage = float(row["Cobertura_pct"])
    evalue = float(row["Evalue"])
    consensus = row["Consenso_taxonomico"].strip()

    if alignment < 30:
        return "No concluyente", "Alineamiento inferior a 30 bp"

    if evalue > 1:
        return "No concluyente", "E-value superior a 1"

    if consensus in ("", "root", "root;Eukaryota"):
        return "No concluyente", "Consenso taxonómico sin resolución útil"

    if (
        identity >= 99
        and coverage >= 90
        and alignment >= 60
        and evalue <= 1e-20
    ):
        return "Alta", "Cumple todos los criterios de confianza alta"

    if (
        identity >= 95
        and coverage >= 80
        and alignment >= 50
        and evalue <= 1e-10
    ):
        return "Media", "Cumple todos los criterios de confianza media"

    return "Baja", "No cumple los criterios de confianza media"

for method in METHODS:
    source = BASE / f"{method}_MiDORI_taxonomy_complete.tsv"
    output = BASE / f"{method}_MiDORI_classified.tsv"

    with source.open(encoding="utf-8", newline="") as inp:
        reader = csv.DictReader(inp, delimiter="\t")

        required = {
            "Identidad_pct",
            "Longitud_alineamiento",
            "Cobertura_pct",
            "Evalue",
            "Consenso_taxonomico",
        }

        missing = required - set(reader.fieldnames or [])
        if missing:
            raise ValueError(f"{method}: faltan columnas {missing}")

        fieldnames = list(reader.fieldnames) + [
            "Confianza_asignacion",
            "Motivo_confianza",
        ]

        counts = {
            "Alta": 0,
            "Media": 0,
            "Baja": 0,
            "No concluyente": 0,
        }

        with output.open("w", encoding="utf-8", newline="") as out:
            writer = csv.DictWriter(
                out,
                fieldnames=fieldnames,
                delimiter="\t",
                lineterminator="\n",
            )
            writer.writeheader()

            for row in reader:
                confidence, reason = classify(row)
                row["Confianza_asignacion"] = confidence
                row["Motivo_confianza"] = reason
                writer.writerow(row)
                counts[confidence] += 1

    print(f"\n{method}: {output}")
    for category, number in counts.items():
        print(f"  {category}: {number}")
    print(f"  Total: {sum(counts.values())}")

print("\nClasificación terminada.")
