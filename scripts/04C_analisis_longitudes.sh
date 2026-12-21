#!/bin/bash

###############################################################################
# ETAPA 4B - ANALISIS DE LONGITUDES DE LAS SECUENCIAS FUSIONADAS
#
# Proyecto: TFM eDNA - Metabarcoding 12S
# Muestras: CG1-CG20
#
# Objetivo:
# Evaluar la distribucion de longitudes de las secuencias fusionadas
# antes de establecer los filtros de calidad y longitud.
###############################################################################

set -euo pipefail

DIR="results/04_vsearch"

# Procesar las 20 muestras
for N in {1..20}; do

    SAMPLE="CG${N}"
    FASTQ="${DIR}/${SAMPLE}_merged.fastq"

    echo ""
    echo "========== ${SAMPLE} =========="

    if [[ ! -f "$FASTQ" ]]; then
        echo "ERROR: No se encuentra $FASTQ"
        exit 1
    fi

    # Obtener la longitud de cada secuencia y clasificarla
    seqkit fx2tab -l "$FASTQ" | awk -F'\t' '
    {
        len=$NF
        total++

        if (len < 50) a++
        else if (len < 60) b++
        else if (len < 69) c++
        else if (len == 69) d++
        else if (len <= 100) e++
        else f++
    }

    END {
        printf "Total: %d\n", total
        printf "<50 bp: %d (%.2f%%)\n", a, a/total*100
        printf "50-59 bp: %d (%.2f%%)\n", b, b/total*100
        printf "60-68 bp: %d (%.2f%%)\n", c, c/total*100
        printf "69 bp: %d (%.2f%%)\n", d, d/total*100
        printf "70-100 bp: %d (%.2f%%)\n", e, e/total*100
        printf ">100 bp: %d (%.2f%%)\n", f, f/total*100
    }'

done

echo ""
echo "Analisis de longitudes terminado."
