#!/usr/bin/env python3

import csv
from pathlib import Path
from collections import defaultdict
from statistics import median

BASE = Path("results/09_taxonomy/NCBI")

def classify(row):
    identity = float(row["Identidad_pct"])
    length = int(row["Longitud_alineamiento"])
    coverage = float(row["Cobertura_pct"])
    evalue = float(row["Evalue"])
    consensus = row["Consenso_taxonomico"]

    if length < 30 or evalue > 1 or not consensus:
        return "No concluyente", "Alineamiento muy corto, E-value débil o sin consenso"

    if identity >= 99 and coverage >= 90 and length >= 60 and evalue <= 1e-20:
        return "Alta", "Identidad, cobertura, longitud y E-value elevados"

    if identity >= 95 and coverage >= 80 and length >= 50 and evalue <= 1e-10:
        return "Media", "Alineamiento con identidad y cobertura adecuadas"

    return "Baja", "No cumple todos los criterios de confianza media"

def taxonomic_rank(consensus):
    if not consensus:
        return "Sin resolución", "Sin consenso taxonómico"

    taxa = consensus.split(";")
    terminal = taxa[-1]

    if terminal in ("Eukaryota", "Metazoa", "Chordata", "root"):
        return "Sin resolución", "Consenso demasiado amplio"

    if " " in terminal:
        return "Especie", "Consenso con nombre binomial"

    if terminal.endswith(("idae", "aceae")):
        return "Familia", "Nombre compatible con familia"

    if len(taxa) >= 2 and taxa[-2].endswith(("idae", "aceae")):
        return "Género", "Género situado bajo una familia"

    if terminal and terminal[0].isupper():
        return "Género", "Nombre terminal interpretado provisionalmente como género"

    return "Rango superior no determinado", "Rango no identificable con esta heurística"

for method in ("SWARM", "VSEARCH"):

    infile = BASE / f"{method}_NCBI_taxonomy.tsv"
    classified = BASE / f"{method}_NCBI_classified_ranked.tsv"
    summary = BASE / f"{method}_NCBI_summary_updated.tsv"

    groups = defaultdict(list)

    with open(infile) as f, open(classified, "w", newline="") as out:
        reader = csv.DictReader(f, delimiter="\t")
        fields = reader.fieldnames + [
            "Confianza_asignacion",
            "Motivo_confianza",
            "Nivel_taxonomico",
            "Motivo_nivel_taxonomico"
        ]

        writer = csv.DictWriter(out, fieldnames=fields, delimiter="\t")
        writer.writeheader()

        for row in reader:
            confidence, confidence_reason = classify(row)
            rank, rank_reason = taxonomic_rank(row["Consenso_taxonomico"])

            row["Confianza_asignacion"] = confidence
            row["Motivo_confianza"] = confidence_reason
            row["Nivel_taxonomico"] = rank
            row["Motivo_nivel_taxonomico"] = rank_reason

            writer.writerow(row)
            groups[row["Consenso_taxonomico"]].append(row)

    with open(summary, "w", newline="") as out:
        fields = [
            "Consenso_taxonomico",
            "Nivel_taxonomico",
            "MOTUs",
            "Confianza_alta",
            "Confianza_media",
            "Confianza_baja",
            "No_concluyentes",
            "Identidad_mediana",
            "Cobertura_mediana",
            "Longitud_mediana",
            "Evalue_minimo",
            "Evalue_maximo",
            "Limite_50"
        ]

        writer = csv.DictWriter(out, fieldnames=fields, delimiter="\t")
        writer.writeheader()

        for consensus, rows in sorted(
            groups.items(), key=lambda item: len(item[1]), reverse=True
        ):
            ranks = {
                taxonomic_rank(consensus)[0]
            }

            confidences = [
                classify(row)[0] for row in rows
            ]

            evalues = [float(r["Evalue"]) for r in rows]

            writer.writerow({
                "Consenso_taxonomico": consensus or "Sin consenso",
                "Nivel_taxonomico": next(iter(ranks)),
                "MOTUs": len(rows),
                "Confianza_alta": confidences.count("Alta"),
                "Confianza_media": confidences.count("Media"),
                "Confianza_baja": confidences.count("Baja"),
                "No_concluyentes": confidences.count("No concluyente"),
                "Identidad_mediana": median(float(r["Identidad_pct"]) for r in rows),
                "Cobertura_mediana": median(float(r["Cobertura_pct"]) for r in rows),
                "Longitud_mediana": median(int(r["Longitud_alineamiento"]) for r in rows),
                "Evalue_minimo": min(evalues),
                "Evalue_maximo": max(evalues),
                "Limite_50": sum(r["Limite_50"] == "SI" for r in rows)
            })

    print(f"{method}:")
    print(f"  Detallada: {classified}")
    print(f"  Resumen:   {summary}")
