
#!/usr/bin/env python3

import csv
import re
from pathlib import Path
from collections import Counter

BASE = Path("results/09_taxonomy")

EXCLUDED_TAXA = {
    "root",
    "eukaryota",
    "metazoa",
    "chordata",
}
BROAD_TAXA = EXCLUDED_TAXA | {
    "craniata",
    "vertebrata",
    "euteleostomi",
    "mammalia",
    "actinopterygii",
    "actinopteri",
    "teleostei",
    "acanthomorphata",
    "ovalentaria",

}


def normalize_taxon(name):
    """Normaliza espacios, guiones bajos y mayúsculas."""
    return re.sub(
        r"\s+", " ",
        name.replace("_", " ")
    ).strip().lower()


def parse_lineage(consensus):
    """Extrae los taxones del consenso normalizados."""
    if not consensus:
        return []

    return [
        normalize_taxon(t)
        for t in consensus.split(";")
        if normalize_taxon(t)
    ]


def taxonomic_markers(consensus, rank):
    """
    Extrae especie, género y familia a partir del consenso
    y del nivel taxonómico terminal asignado.
    """

    taxa = parse_lineage(consensus)

    # Excluir niveles generales
    specific_taxa = [
        t for t in taxa
        if t not in EXCLUDED_TAXA
    ]

    species = None
    genus = None
    family = None

    if not specific_taxa:
        return species, genus, family, taxa

    terminal = specific_taxa[-1]

    # Identificar familia por su posición terminal
    # o por sufijos taxonómicos habituales.
    if rank == "Familia":
        family = terminal

    for taxon in specific_taxa:
        if taxon.endswith(("idae", "aceae")):
            family = taxon

    # Identificar especie binomial
    if rank == "Especie":
        parts = terminal.split()

        if len(parts) == 2:
            species = terminal
            genus = parts[0]

    # Identificar género terminal
    elif rank == "Género":
        if (
            terminal not in BROAD_TAXA
            and not terminal.endswith("inae")
        ):
            genus = terminal

    return species, genus, family, taxa

def compare_taxonomy(ncbi, midori):
    """
    Compara las asignaciones jerárquicamente:
    especie > género > familia > rango superior.
    """

    species_a, genus_a, family_a, taxa_a = taxonomic_markers(
        ncbi["Consenso_taxonomico"],
        ncbi["Nivel_taxonomico"]
    )

    species_b, genus_b, family_b, taxa_b = taxonomic_markers(
        midori["Consenso_taxonomico"],
        midori["Nivel_taxonomico"]
    )

    if not taxa_a and not taxa_b:
        return "Sin resolución en ambas", "Ninguna base resuelve"

    if not taxa_a:
        return "Solo MiDORI", "NCBI sin resolución"

    if not taxa_b:
        return "Solo NCBI", "MiDORI sin resolución"

    # Coincidencia de especie
    if species_a and species_b and species_a == species_b:
        return "Coincidencia de especie", "Misma especie"

    # Coincidencia de género
    if genus_a and genus_b and genus_a == genus_b:
        if species_a and species_b:
            return (
                "Discordancia de especie",
                "Especies distintas del mismo género"
            )

        return (
            "Coincidencia de género",
            "Mismo género; resolución desigual"
        )

    # Coincidencia de familia
    if family_a and family_b and family_a == family_b:
        if species_a and species_b:
            return (
                "Discordancia de especie/género",
                "Especies o géneros distintos de la misma familia"
            )

        return (
            "Coincidencia de familia",
            "Misma familia; resolución desigual"
        )

    # Buscar taxones compartidos de rango superior
    common = set(taxa_a) & set(taxa_b)
    common -= BROAD_TAXA

    if common:
        return (
            "Coincidencia de rango superior",
            "Comparten taxones, pero difieren en niveles inferiores"
        )

    # Si ambas bases tienen asignaciones específicas,
    # pero no comparten taxones, existe discordancia.
    if (
        species_a or genus_a or family_a
    ) and (
        species_b or genus_b or family_b
    ):
        return "Discordancia", "No comparten taxones específicos"

    return (
        "Sin resolución comparable",
        "No hay suficiente información para comparar"
    )


def confidence_flag(row, database):
    """Recoge advertencias de recuperación de hits."""

    flags = []

    if database == "NCBI":
        if row.get("Limite_50") == "SI":
            flags.append("Limite_50")

    else:
        if row.get("Limite_500") == "SI":
            flags.append("Limite_500")

        if row.get("Revision_flags"):
            flags.append(row["Revision_flags"])

    return ";".join(flags) if flags else "Ninguna"


def read_table(path):
    """Lee una tabla TSV y comprueba que no haya consultas duplicadas."""

    with open(path, newline="") as f:
        rows = list(csv.DictReader(f, delimiter="\t"))

    result = {row["Consulta"]: row for row in rows}

    if len(result) != len(rows):
        raise ValueError(f"Consultas duplicadas en {path}")

    return result


for method in ("SWARM", "VSEARCH"):

    ncbi_file = (
        BASE / "NCBI" /
        f"{method}_NCBI_classified_ranked.tsv"
    )

    midori_file = (
        BASE /
        f"{method}_MiDORI_classified_ranked.tsv"
    )

    ncbi = read_table(ncbi_file)
    midori = read_table(midori_file)

    if set(ncbi) != set(midori):
        raise ValueError(
            f"Las consultas no coinciden para {method}"
        )

    output = (
        BASE /
        f"{method}_comparacion_NCBI_MiDORI.tsv"
    )

    fields = [
        "Consulta",
        "Consenso_NCBI",
        "Consenso_MiDORI",
        "Nivel_NCBI",
        "Nivel_MiDORI",
        "Confianza_NCBI",
        "Confianza_MiDORI",
        "Identidad_NCBI",
        "Identidad_MiDORI",
        "Cobertura_NCBI",
        "Cobertura_MiDORI",
        "Longitud_NCBI",
        "Longitud_MiDORI",
        "Organismos_distintos_NCBI",
        "Rutas_distintas_NCBI",
        "Rutas_distintas_MiDORI",
        "Hits_NCBI",
        "Hits_MiDORI",
        "Advertencias_NCBI",
        "Advertencias_MiDORI",
        "Comparacion_taxonomica",
        "Interpretacion"
    ]

    counts = Counter()

    with open(output, "w", newline="") as f:

        writer = csv.DictWriter(
            f,
            fieldnames=fields,
            delimiter="\t"
        )

        writer.writeheader()

        for query in sorted(ncbi):

            n = ncbi[query]
            m = midori[query]

            comparison, interpretation = compare_taxonomy(
                n,
                m
            )

            counts[comparison] += 1

            writer.writerow({
                "Consulta": query,
                "Consenso_NCBI": n["Consenso_taxonomico"],
                "Consenso_MiDORI": m["Consenso_taxonomico"],
                "Nivel_NCBI": n["Nivel_taxonomico"],
                "Nivel_MiDORI": m["Nivel_taxonomico"],
                "Confianza_NCBI": n["Confianza_asignacion"],
                "Confianza_MiDORI": m["Confianza_asignacion"],
                "Identidad_NCBI": n["Identidad_pct"],
                "Identidad_MiDORI": m["Identidad_pct"],
                "Cobertura_NCBI": n["Cobertura_pct"],
                "Cobertura_MiDORI": m["Cobertura_pct"],
                "Longitud_NCBI": n["Longitud_alineamiento"],
                "Longitud_MiDORI": m["Longitud_alineamiento"],
                "Organismos_distintos_NCBI": n.get(
                    "Organismos_distintos", ""
                ),
                "Rutas_distintas_NCBI": n.get(
                    "Rutas_taxonomicas_distintas", ""
                ),
                "Rutas_distintas_MiDORI": m.get(
                    "Rutas_taxonomicas_distintas", ""
                ),
                "Hits_NCBI": n["Hits_recuperados"],
                "Hits_MiDORI": m["Hits_recuperados"],
                "Advertencias_NCBI": confidence_flag(n, "NCBI"),
                "Advertencias_MiDORI": confidence_flag(m, "MiDORI"),
                "Comparacion_taxonomica": comparison,
                "Interpretacion": interpretation
            })

    summary = (
        BASE /
        f"{method}_resumen_comparacion_NCBI_MiDORI.tsv"
    )

    with open(summary, "w", newline="") as f:

        writer = csv.writer(f, delimiter="\t")

        writer.writerow([
            "Comparacion_taxonomica",
            "MOTUs",
            "Porcentaje"
        ])

        total = len(ncbi)

        for category, number in counts.most_common():

            writer.writerow([
                category,
                number,
                round(number / total * 100, 2)
            ])

        writer.writerow(["TOTAL", total, 100.0])

    print(f"\n{method}: {len(ncbi)} MOTUs comparadas")

    for category, number in counts.most_common():
        print(
            f"  {category}: {number} "
            f"({number / len(ncbi) * 100:.1f}%)"
        )

    print(f"  Tabla: {output}")
    print(f"  Resumen: {summary}")
