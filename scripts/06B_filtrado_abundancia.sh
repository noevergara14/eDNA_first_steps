
#!/bin/bash

# ============================================================
# 06B. FILTRADO POR ABUNDANCIA GLOBAL
# ============================================================
#
# Objetivo:
# Crear FASTA con secuencias no quimericas cuya abundancia
# global sea >=2 y >=5.
#
# La abundancia se obtiene del campo ;size= de cada cabecera.
#
# Entrada:
# results/06_qc/chimeras/CG_nonchimeras.fasta
#
# Salidas:
# results/07_clustering/filtered_abundance/
#
# ============================================================

set -euo pipefail

# ------------------------------------------------------------
# 1. CONFIGURACION
# ------------------------------------------------------------

INPUT="results/06_qc/chimeras/CG_nonchimeras.fasta"

OUTPUT_DIR="results/07_clustering/filtered_abundance"

mkdir -p "$OUTPUT_DIR"

# ------------------------------------------------------------
# 2. COMPROBAR ENTRADA
# ------------------------------------------------------------

if [[ ! -s "$INPUT" ]]; then
    echo "ERROR: No se encuentra el FASTA de entrada."
    exit 1
fi

# ------------------------------------------------------------
# 3. FILTRAR POR ABUNDANCIA
# ------------------------------------------------------------

filter_abundance() {

    THRESHOLD="$1"
    OUTPUT="$2"

    awk -v threshold="$THRESHOLD" '
    /^>/ {
        if (match($0,/size=[0-9]+/)) {
            abundance=substr($0,RSTART+5,RLENGTH-5)
keep=((abundance+0) >= (threshold+0))
        } else {
            print "ERROR: Cabecera sin size=." > "/dev/stderr"
            exit 1
        }
    }

    {
        if (keep) {
            print
        }
    }
    ' "$INPUT" > "$OUTPUT"

    echo "Filtro >=${THRESHOLD} completado."
}

# ------------------------------------------------------------
# 4. GENERAR LOS DOS FASTA
# ------------------------------------------------------------

echo "======================================"
echo "FILTRADO POR ABUNDANCIA GLOBAL"
echo "======================================"

filter_abundance 2 "$OUTPUT_DIR/CG_nonchimeras_abund_ge2.fasta"

filter_abundance 5 "$OUTPUT_DIR/CG_nonchimeras_abund_ge5.fasta"

# ------------------------------------------------------------
# 5. RESUMEN DE RESULTADOS
# ------------------------------------------------------------

SUMMARY="$OUTPUT_DIR/abundance_filter_summary.tsv"

{
    printf "Filtro\tSecuencias\tLecturas_representadas\n"

    for THRESHOLD in 2 5; do

        FILE="$OUTPUT_DIR/CG_nonchimeras_abund_ge${THRESHOLD}.fasta"

        SEQUENCES=$(grep -c '^>' "$FILE" || true)

        READS=$(awk '
        /^>/ {
            match($0,/size=[0-9]+/)
            value=substr($0,RSTART+5,RLENGTH-5)
            total+=value
        }
        END {
            print total+0
        }' "$FILE")

        printf ">=${THRESHOLD}\t%s\t%s\n" "$SEQUENCES" "$READS"

    done

} > "$SUMMARY"

# ------------------------------------------------------------
# 6. RESULTADOS
# ------------------------------------------------------------

echo
echo "======================================"
echo "RESUMEN DE FILTRADO"
echo "======================================"

column -t -s $'\t' "$SUMMARY"

echo
echo "Archivos generados:"
echo "$OUTPUT_DIR/CG_nonchimeras_abund_ge2.fasta"
echo "$OUTPUT_DIR/CG_nonchimeras_abund_ge5.fasta"
echo "$SUMMARY"

echo
echo "Filtrado completado."
