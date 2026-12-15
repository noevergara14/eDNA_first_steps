#!/bin/bash

###############################################################################
# ETAPA 4D - RESUMEN ESTADISTICO DEL FILTRADO
#
# Proyecto: TFM eDNA - Metabarcoding 12S
# Muestras: CG1-CG20
#
# Objetivo:
# Extraer los resultados del filtrado de VSEARCH y calcular
# los porcentajes de retencion y descarte por muestra.
#
# Resultado:
# results/04_vsearch/summary/filter_summary.tsv
###############################################################################

set -euo pipefail

INPUT="results/04_vsearch"
OUTPUT="results/04_vsearch/summary"

mkdir -p "$OUTPUT"

SUMMARY="${OUTPUT}/filter_summary.tsv"

# Encabezado de la tabla
printf "Sample\tInput_sequences\tRetained\tDiscarded\tRetention_pct\tDiscard_pct\n" > "$SUMMARY"

# Procesar las 20 muestras
for N in {1..20}; do

    SAMPLE="CG${N}"
    REPORT="${INPUT}/${SAMPLE}_filter_report.txt"

    if [[ ! -f "$REPORT" ]]; then
        echo "ERROR: No se encuentra $REPORT"
        exit 1
    fi

    # Extraer secuencias conservadas y descartadas
      RETAINED=$(awk '/sequences kept/ {print $1; exit}' "$REPORT")
      DISCARDED=$(awk '/sequences kept/ {print $8; exit}' "$REPORT")
    # Calcular total y porcentajes
    read -r TOTAL RETENTION DISCARD <<< "$(awk \
        -v kept="$RETAINED" -v discarded="$DISCARDED" '
        BEGIN {
            total = kept + discarded
            retention = kept / total * 100
            discard = discarded / total * 100
            printf "%d %.2f %.2f", total, retention, discard
        }')"

    # Guardar resultados
    printf "%s\t%s\t%s\t%s\t%s\t%s\n" \
        "$SAMPLE" "$TOTAL" "$RETAINED" "$DISCARDED" \
        "$RETENTION" "$DISCARD" >> "$SUMMARY"

    echo "${SAMPLE} procesada."

done

echo ""
echo "Resumen del filtrado generado: $SUMMARY"
