#!/usr/bin/env python3

import csv
from pathlib import Path
from Bio import SeqIO

INPUT_DIR = Path("results/09_taxonomy/NCBI/genbank_batches")
OUTDIR = Path("results/09_taxonomy/NCBI/reference")

OUTDIR.mkdir(parents=True, exist_ok=True)

FASTA = OUTDIR / "NCBI_eukaryotes_12S.fasta"
METADATA = OUTDIR / "NCBI_eukaryotes_12S_metadata.tsv"
LOG = OUTDIR / "NCBI_extraction_summary.txt"

batches = sorted(INPUT_DIR.glob("batch_*.gb"))

total_records = 0
total_sequences = 0
total_batches = 0

with open(FASTA, "w") as fasta, open(
    METADATA, "w", newline=""
) as metadata:

    writer = csv.writer(metadata, delimiter="\t")
    writer.writerow([
        "Sequence_ID",
        "Accession",
        "Organismo",
        "TaxID",
        "Taxonomia",
        "Producto",
        "Longitud",
        "Coordenadas"
    ])

    for batch in batches:
        batch_records = 0
        batch_sequences = 0

        for record in SeqIO.parse(batch, "genbank"):
            total_records += 1
            batch_records += 1

            organism = record.annotations.get("organism", "Unknown")
            taxonomy = ";".join(record.annotations.get("taxonomy", []))
            accession = record.id

            taxid = ""
            for feature in record.features:
                if feature.type == "source":
                    for value in feature.qualifiers.get("db_xref", []):
                        if value.startswith("taxon:"):
                            taxid = value.replace("taxon:", "")
                            break

            for feature in record.features:
                if feature.type != "rRNA":
                    continue

                products = feature.qualifiers.get("product", [])
                product = " ".join(products)

                if "12S" not in product.upper() or "RIBOSOMAL RNA" not in product.upper():
                    continue

                sequence = feature.extract(record.seq)

                if len(sequence) == 0:
                    continue

                sequence_id = f"NCBI{total_sequences + 1:09d}"

                fasta.write(f">{sequence_id}\n")
                fasta.write(f"{sequence}\n")

                writer.writerow([
                    sequence_id,
                    accession,
                    organism,
                    taxid,
                    taxonomy,
                    product,
                    len(sequence),
                    str(feature.location)
                ])

                total_sequences += 1
                batch_sequences += 1

        total_batches += 1

        if total_batches % 25 == 0 or total_batches == len(batches):
            print(
                f"Lotes: {total_batches}/{len(batches)} | "
                f"Registros: {total_records} | "
                f"Secuencias 12S: {total_sequences}",
                flush=True
            )

summary = [
    f"Lotes procesados: {total_batches}",
    f"Registros GenBank analizados: {total_records}",
    f"Secuencias 12S extraídas: {total_sequences}",
    f"FASTA: {FASTA}",
    f"Metadatos: {METADATA}"
]

LOG.write_text("\n".join(summary) + "\n")

print("\nEXTRACCIÓN FINALIZADA")
print("\n".join(summary))
