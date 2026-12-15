#!/bin/bash

###############################################################################
# ETAPA 4D - RESUMEN ESTADISTICO DE LA FUSION DE LECTURAS
#
# Proyecto: TFM eDNA - Metabarcoding 12S
# Muestras: CG1-CG20
#
# Objetivo:
# Extraer las principales estadisticas de fusion de VSEARCH
# y reunirlas en una unica tabla.
#
# Resultado:
# results/04_vsearch/summary/merge_summary.tsv
###############################################################################

set -euo pipefail

INPUT="results/04_vsearch"
OUTPUT="results/04_vsearch/summary"

mkdir -p "$OUTPUT"

SUMMARY="${OUTPUT}/merge_summary.tsv"

# Funcion para extraer un campo concreto de una linea del informe
get_field() {
    local FILE="$1"
    local TEXT="$2"
    local FIELD="$3"

    awk -v text="$TEXT" -v field="$FIELD" \
    'index($0, text) > 0 {print $field; exit}' "$FILE"
}

# Encabezado de la tabla
printf "Sample\tPairs\tMerged\tMerged_pct\tNot_merged\tNot_merged_pct\tMean_read_length\tMean_fragment_length\tSD_fragment_length\tEE_forward\tEE_reverse\tEE_merged\n" > "$SUMMARY"

# Procesar las 20 muestras
for N in {1..20}; do

    SAMPLE="CG${N}"
    LOG="${INPUT}/${SAMPLE}_merge.log"

    if [[ ! -f "$LOG" ]]; then
        echo "ERROR: No se encuentra $LOG"
        exit 1
    fi

    PAIRS=$(get_field "$LOG" "Pairs" 1)
    MERGED=$(get_field "$LOG" "Merged (" 1)
    MERGED_PCT=$(get_field "$LOG" "Merged (" 3 | tr -d '()%')
    NOTMERGED=$(get_field "$LOG" "Not merged (" 1)
    NOTMERGED_PCT=$(awk '/Not merged/ {gsub(/[()%]/, "", $4); print $4; exit}' "$LOG")
    MEAN_READ=$(get_field "$LOG" "Mean read length" 1)
    MEAN_FRAGMENT=$(get_field "$LOG" "Mean fragment length" 1)
    SD_FRAGMENT=$(get_field "$LOG" "Standard deviation of fragment length" 1)

    EE_FORWARD=$(get_field "$LOG" "Mean expected error in forward sequences" 1)
    EE_REVERSE=$(get_field "$LOG" "Mean expected error in reverse sequences" 1)
    EE_MERGED=$(get_field "$LOG" "Mean expected error in merged sequences" 1)

    printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n" \
    "$SAMPLE" "$PAIRS" "$MERGED" "$MERGED_PCT" \
    "$NOTMERGED" "$NOTMERGED_PCT" "$MEAN_READ" \
    "$MEAN_FRAGMENT" "$SD_FRAGMENT" \
    "$EE_FORWARD" "$EE_REVERSE" "$EE_MERGED" >> "$SUMMARY"

    echo "${SAMPLE} procesada."
done

echo ""
echo "Resumen de fusion generado: $SUMMARY"
