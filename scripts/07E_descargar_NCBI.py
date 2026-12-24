#!/usr/bin/env python3

import time
import subprocess
from pathlib import Path

IDS_FILE = Path("results/09_taxonomy/NCBI/NCBI_eukaryotes_12S_ids.txt")
OUTDIR = Path("results/09_taxonomy/NCBI/genbank_batches")
LOGDIR = Path("results/09_taxonomy/NCBI/logs")

BATCH_SIZE = 500
PAUSE = 0.5
MAX_RETRIES = 4

OUTDIR.mkdir(parents=True, exist_ok=True)
LOGDIR.mkdir(parents=True, exist_ok=True)

ids = [x.strip() for x in IDS_FILE.read_text().splitlines() if x.strip()]

def valid_file(path, expected):
    if not path.exists() or path.stat().st_size == 0:
        return False
    try:
        from Bio import SeqIO
        count = sum(1 for _ in SeqIO.parse(path, "genbank"))
        return count == expected
    except Exception:
        return False

total_batches = (len(ids) + BATCH_SIZE - 1) // BATCH_SIZE
downloaded = 0
skipped = 0
failed = []

print(f"Identificadores: {len(ids)}")
print(f"Lotes previstos: {total_batches}")

for batch_index, start in enumerate(range(0, len(ids), BATCH_SIZE)):
    batch_ids = ids[start:start + BATCH_SIZE]
    expected = len(batch_ids)

    output = OUTDIR / f"batch_{batch_index:04d}.gb"

    if valid_file(output, expected):
        skipped += 1
        continue

    success = False

    for attempt in range(1, MAX_RETRIES + 1):
        temp = output.with_suffix(".tmp")

        command = [
            "curl", "--http1.1",
            "--retry", "3",
            "--retry-all-errors",
            "--max-time", "300",
            "-sS", "-X", "POST",
            "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi",
            "--data-urlencode", "db=nuccore",
            "--data-urlencode", "id=" + ",".join(batch_ids),
            "--data-urlencode", "rettype=gb",
            "--data-urlencode", "retmode=text",
            "-o", str(temp)
        ]

        result = subprocess.run(command, capture_output=True, text=True)

        if result.returncode == 0 and valid_file(temp, expected):
            temp.replace(output)
            downloaded += 1
            success = True
            break

        temp.unlink(missing_ok=True)
        print(f"Fallo lote {batch_index + 1}, intento {attempt}")
        time.sleep(2 * attempt)

    if not success:
        failed.append(batch_index + 1)
        print(f"ERROR: lote {batch_index + 1} no descargado")

    completed = downloaded + skipped + len(failed)
    if completed % 10 == 0 or completed == total_batches:
        print(
            f"Progreso: {completed}/{total_batches} lotes | "
            f"Nuevos: {downloaded} | "
            f"Ya existentes: {skipped} | "
            f"Fallidos: {len(failed)}"
        )

    time.sleep(PAUSE)

print("\nDESCARGA FINALIZADA")
print("Lotes nuevos:", downloaded)
print("Lotes ya existentes:", skipped)
print("Lotes fallidos:", failed)
