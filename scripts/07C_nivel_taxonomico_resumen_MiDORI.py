#!/usr/bin/env python3

import csv
import re
import statistics
from collections import defaultdict
from pathlib import Path

BASE = Path("results/09_taxonomy")
METHODS = ["SWARM", "VSEARCH"]

def clean_taxon(name):
    return re.sub(r"_\d+$", "", name.strip())

def infer_rank(consensus):
    if not consensus or consensus in ("root", "root;Eukaryota"):
        return "Sin resolución", "No determinado"

    nodes = [clean_taxon(x) for x in consensus.split(";")]
    terminal = nodes[-1]

    if terminal.startswith("order_"):
        return "Orden", "Estimado por prefijo taxonómico"

    if terminal.startswith("class_"):
        return "Clase", "Estimado por prefijo taxonómico"

    # Especie: nombre binomial, por ejemplo Homo_sapiens
    if "_" in terminal and len(terminal.split("_")) >= 2:
        return "Especie", "Estimado por nombre binomial"

    # Familia: nomenclatura habitual
    if terminal.endswith(("idae", "aceae")):
        return "Familia", "Estimado por terminación taxonómica"

    # Género: nombre terminal único precedido por una familia reconocible
    if len(nodes) >= 2 and nodes[-2].endswith(("idae", "aceae")):
        return "Género", "Estimado por posición bajo una familia"

    return "Rango superior no determinado", "Pendiente de validar con taxonomía NCBI"


def median_field(rows, field):
    values = [float(r[field]) for r in rows if r.get(field, "") not in ("", None)]
    return round(statistics.median(values), 3) if values else ""

for method in METHODS:
    source = BASE / f"{method}_MiDORI_classified.tsv"
    detailed = BASE / f"{method}_MiDORI_classified_ranked.tsv"
    summary = BASE / f"{method}_MiDORI_summary_updated.tsv"

    with source.open(encoding="utf-8", newline="") as f:
        rows = list(csv.DictReader(f, delimiter="\t"))

    groups = defaultdict(list)

    for row in rows:
        rank, rank_reason = infer_rank(row["Consenso_taxonomico"])
        row["Nivel_taxonomico"] = rank
        row["Motivo_nivel_taxonomico"] = rank_reason

        key = (row["Consenso_taxonomico"], rank)
        groups[key].append(row)

    fields = list(rows[0].keys())

    with detailed.open("w", encoding="utf-8", newline="") as f:
        writer = csv.DictWriter(
            f, fieldnames=fields, delimiter="\t",
            lineterminator="\n"
        )
        writer.writeheader()
        writer.writerows(rows)

    summary_fields = [
        "Consenso_taxonomico",
        "Nivel_taxonomico",
        "MOTUs",
        "Confianza_alta",
        "Confianza_media",
        "Confianza_baja",
        "No_concluyentes",
        "Identidad_mediana",
        "Cobertura_mediana",
        "Alineamiento_mediano_bp",
        "Evalue_min",
        "Evalue_max",
        "MOTUs_con_varias_rutas",
        "MOTUs_limite_500",
        "Rangos_pendientes_validacion",
    ]

    summary_rows = []

    for (taxon, rank), group in groups.items():
        confidences = [r["Confianza_asignacion"] for r in group]

        evalues = [
            float(r["Evalue"]) for r in group
            if r.get("Evalue", "") not in ("", None)
        ]

        summary_rows.append({
            "Consenso_taxonomico": taxon,
            "Nivel_taxonomico": rank,
            "MOTUs": len(group),
            "Confianza_alta": confidences.count("Alta"),
            "Confianza_media": confidences.count("Media"),
            "Confianza_baja": confidences.count("Baja"),
            "No_concluyentes": confidences.count("No concluyente"),
            "Identidad_mediana": median_field(group, "Identidad_pct"),
            "Cobertura_mediana": median_field(group, "Cobertura_pct"),
            "Alineamiento_mediano_bp": median_field(group, "Longitud_alineamiento"),
            "Evalue_min": min(evalues) if evalues else "",
            "Evalue_max": max(evalues) if evalues else "",
            "MOTUs_con_varias_rutas": sum(
                int(r["Rutas_taxonomicas_distintas"]) > 1 for r in group
            ),
            "MOTUs_limite_500": sum(r["Limite_500"] == "SI" for r in group),
            "Rangos_pendientes_validacion": sum(
                r["Nivel_taxonomico"] == "Rango superior no determinado"
                for r in group
            ),
        })

    summary_rows.sort(key=lambda r: int(r["MOTUs"]), reverse=True)

    with summary.open("w", encoding="utf-8", newline="") as f:
        writer = csv.DictWriter(
            f, fieldnames=summary_fields, delimiter="\t",
            lineterminator="\n"
        )
        writer.writeheader()
        writer.writerows(summary_rows)

    print(f"\n{method}")
    print(f"Tabla completa: {detailed}")
    print(f"Resumen: {summary}")
    print(f"MOTUs procesados: {len(rows)}")
    print(f"Grupos taxonómicos: {len(summary_rows)}")
    print("Niveles taxonómicos:")
    for rank in sorted(set(r["Nivel_taxonomico"] for r in rows)):
        print(f"  {rank}: {sum(r['Nivel_taxonomico'] == rank for r in rows)}")

print("\nProceso terminado.")
