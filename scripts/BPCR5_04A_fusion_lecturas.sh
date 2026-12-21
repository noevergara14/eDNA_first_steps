
#!/bin/bash

###############################################################################
# ETAPA 4A - FUSION DE LECTURAS PAIRED-END CON VSEARCH
#
# Proyecto: TFM eDNA - Metabarcoding 12S
# Muestra: BPCR5 (control negativo de PCR)
#
# Objetivo:
# Fusionar las lecturas forward (R1) y reverse (R2).
# Las lecturas que no puedan fusionarse se guardaran por separado.
#
# Resultados:
# - Secuencias fusionadas.
# - Secuencias no fusionadas (R1 y R2).
# - Informe de fusion.
# - Tabla de errores esperados.
###############################################################################

set -euo pipefail

# 1. DEFINIR DIRECTORIOS
INPUT="results/BPCR5/03_cutadapt"
OUTPUT="results/BPCR5/04_vsearch"

mkdir -p "$OUTPUT"

# 2. IDENTIFICAR LA MUESTRA
SAMPLE="BPCR5"

# 3. DEFINIR ARCHIVOS DE ENTRADA
R1="${INPUT}/${SAMPLE}_R1_cutadapt.fastq.gz"
R2="${INPUT}/${SAMPLE}_R2_cutadapt.fastq.gz"

# 4. DEFINIR ARCHIVOS DE SALIDA
MERGED="${OUTPUT}/${SAMPLE}_merged.fastq"
NOTMERGED_R1="${OUTPUT}/${SAMPLE}_notmerged_R1.fastq"
NOTMERGED_R2="${OUTPUT}/${SAMPLE}_notmerged_R2.fastq"
LOG="${OUTPUT}/${SAMPLE}_merge.log"
EE="${OUTPUT}/${SAMPLE}_expected_errors.tsv"

echo "======================================"
echo "Fusionando muestra ${SAMPLE}..."
echo "======================================"

# 5. COMPROBAR ARCHIVOS DE ENTRADA
if [[ ! -f "$R1" || ! -f "$R2" ]]; then
    echo "ERROR: No se encuentran los archivos de entrada."
    exit 1
fi

# 6. FUSIONAR R1 Y R2 CON VSEARCH
vsearch \
    --fastq_mergepairs "$R1" \
    --reverse "$R2" \
    --fastqout "$MERGED" \
    --fastqout_notmerged_fwd "$NOTMERGED_R1" \
    --fastqout_notmerged_rev "$NOTMERGED_R2" \
    --sample "$SAMPLE" \
    --fastq_eeout \
    --log "$LOG" \
    --eetabbedout "$EE"

echo "BPCR5 completada."
echo "Resultados guardados en ${OUTPUT}"

echo "======================================"
