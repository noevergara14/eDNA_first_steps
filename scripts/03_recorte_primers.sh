#!/bin/bash

###############################################################################
# ETAPA 3 - RECORTE DE PRIMERS CON CUTADAPT
#
# Proyecto: TFM eDNA - Metabarcoding de peces (marcador 12S)
#
# Objetivo:
# Eliminar los primers forward y reverse de las lecturas R1 y R2,
# conservando la región barcode (~69 pb).
#
# Datos de entrada:
# Archivos FASTQ originales comprimidos (.fastq.gz).
#
# Herramienta:
# Cutadapt
#
# Resultados:
# - FASTQ recortados: results/03_cutadapt/
# - Informes estadísticos: ressults/03_cutadapt/.
#
# IMPORTANTE:
# Los archivos originales de raw/ no se modifican.
#
# ---------------------------------------------------------------------------

# Adaptadores enlazados:
# R1: primer Forward ... complementario inverso del Reverse.
# R2: primer Reverse ... complementario inverso del Forward.
#
# ^         : el primer inicial debe estar al principio de la lectura.
# ...       : separa los dos primers del adaptador enlazado.
# ;required : exige encontrar también el segundo primer.
# -a / -A   : adaptadores enlazados para R1 y R2.
# --discard-untrimmed: descarta lecturas que no cumplen los requisitos.
# -o / -p   : archivos de salida para R1 y R2, respectivamente.

###############################################################################

# Procesamiento de CG1 a CG20
###############################################################################

set -euo pipefail

mkdir -p results/03_cutadapt

for n in {1..20}; do

    muestra="CG${n}"

    echo "======================================"
    echo "Procesando ${muestra}"
    echo "======================================"

    R1="raw/${muestra}-12S_S1_L001_R1_001.fastq.gz"
    R2="raw/${muestra}-12S_S1_L001_R2_001.fastq.gz"

    OUT_R1="results/03_cutadapt/${muestra}_R1_cutadapt.fastq.gz"
    OUT_R2="results/03_cutadapt/${muestra}_R2_cutadapt.fastq.gz"
    REPORT="results/03_cutadapt/${muestra}_cutadapt_report.txt"

    if [[ ! -f "$R1" || ! -f "$R2" ]]; then
        echo "ERROR: No se encuentran los archivos de ${muestra}"
        exit 1
    fi

    cutadapt \
      -a '^ACACCGCCCGTCACTCT...CATGGTAAGTGTACCGGAAG;required' \
      -A '^CTTCCGGTACACTTACCATG...AGAGTGACGGGCGGTGT;required' \
      --discard-untrimmed \
      -o "$OUT_R1" \
      -p "$OUT_R2" \
      "$R1" \
      "$R2" \
      > "$REPORT" 2>&1

    echo "${muestra} completada."

done

echo "======================================"
echo "Todas las muestras han terminado."
echo "======================================"
