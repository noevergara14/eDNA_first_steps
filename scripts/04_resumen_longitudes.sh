#!/bin/bash

###############################################################################
# ETAPA 4D - RESUMEN DE LA DISTRIBUCION DE LONGITUDES
#
# Proyecto: TFM eDNA - Metabarcoding 12S
# Muestras: CG1-CG20
#
# Objetivo:
# Calcular el numero y porcentaje de secuencias fusionadas
# en diferentes intervalos de longitud, antes del filtrado.
#
# Resultado:
# results/04_vsearch/summary/length_distribution.tsv
###############################################################################

set -euo pipefail

INPUT="results/04_vsearch"
OUTPUT="results/04_vsearch/summary"

mkdir -p "$OUTPUT"

SUMMARY="${OUTPUT}/length_distribution.tsv"

# Encabezado de la tabla
printf "Sample\tLength_category\tCount\tPercentage\n" > "$SUMMARY"

# Procesar las 20 muestras
for N in {1..20}; do

    SAMPLE="CG${N}"
    FASTQ="${INPUT}/${SAMPLE}_merged.fastq"

    if [[ ! -f "$FASTQ" ]]; then
        echo "ERROR: No se encuentra $FASTQ"
        exit 1
    fi

    echo "Analizando longitudes de ${SAMPLE}..."

    seqkit fx2tab -l "$FASTQ" | awk -v sample="$SAMPLE" '
    BEGIN {
        categorias[1] = "<50"
        categorias[2] = "50-59"
        categorias[3] = "60-68"
        categorias[4] = "69"
        categorias[5] = "70-100"
        categorias[6] = ">100"
    }

    {
        longitud = $NF

        if (longitud < 50) categoria = 1
        else if (longitud < 60) categoria = 2
        else if (longitud < 69) categoria = 3
        else if (longitud == 69) categoria = 4
        else if (longitud <= 100) categoria = 5
        else categoria = 6

        conteo[categoria]++
        total++
    }

    END {
        for (i = 1; i <= 6; i++) {
            porcentaje = (conteo[i] / total) * 100

            printf "%s\t%s\t%d\t%.2f\n", \
                sample, categorias[i], conteo[i], porcentaje
        }
    }' >> "$SUMMARY"

done

echo ""
echo "Resumen de longitudes generado: $SUMMARY"

