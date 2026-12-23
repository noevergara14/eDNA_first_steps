
#!/bin/bash

# ============================================================
# 06C. AGRUPAMIENTO SEGUN UMBRAL DE ABUNDANCIA
# ============================================================
#
# Objetivo:
# Evaluar el efecto de eliminar secuencias de baja abundancia
# sobre el agrupamiento de las secuencias 12S.
#
# ORIGEN DE LOS DATOS:
# - Secuencias filtradas por calidad.
# - Dereplicacion por muestra y global.
# - Deteccion de quimeras mediante VSEARCH.
#
# Se excluyen:
# - Secuencias quimericas.
# - Secuencias borderline.
#
# Se comparan dos escenarios adicionales:
#
# 1. Abundancia global >= 2.
# 2. Abundancia global >= 5.
#
# La abundancia global se obtiene del campo ;size=
# de cada cabecera FASTA.
#
# El umbral se aplica sobre secuencias exactas antes
# del agrupamiento, no sobre los MOTUs resultantes.
#
# ALGORITMOS:
# - SWARM: distancia d=1.
# - VSEARCH: identidad 97%, iddef=2.
#
# El escenario sin umbral ya se ha procesado previamente.
# Sus resultados se incorporan al resumen comparativo.
#
# ============================================================

set -euo pipefail

# ------------------------------------------------------------
# 1. CONFIGURACION
# ------------------------------------------------------------

BASE="results/07_clustering"

FILTER_DIR="$BASE/filtered_abundance"
SUMMARY_DIR="$BASE/summary"

BASELINE_SUMMARY="$SUMMARY_DIR/clustering_comparison.tsv"
FINAL_SUMMARY="$SUMMARY_DIR/clustering_sensitivity_comparison.tsv"

THREADS=4

# ------------------------------------------------------------
# 2. COMPROBAR PROGRAMAS Y ARCHIVOS
# ------------------------------------------------------------

echo "======================================"
echo "COMPROBANDO PROGRAMAS Y ARCHIVOS"
echo "======================================"

for PROGRAM in swarm vsearch awk grep; do
    if ! command -v "$PROGRAM" >/dev/null 2>&1; then
        echo "ERROR: No se encuentra $PROGRAM."
        exit 1
    fi
done

if [[ ! -s "$BASELINE_SUMMARY" ]]; then
    echo "ERROR: No se encuentra el resumen del escenario sin umbral:"
    echo "$BASELINE_SUMMARY"
    exit 1
fi

for THRESHOLD in 2 5; do
    INPUT="$FILTER_DIR/CG_nonchimeras_abund_ge${THRESHOLD}.fasta"

    if [[ ! -s "$INPUT" ]]; then
        echo "ERROR: No se encuentra el FASTA:"
        echo "$INPUT"
        exit 1
    fi
done

# ------------------------------------------------------------
# 3. FUNCIONES DE VALIDACION
# ------------------------------------------------------------

count_fasta() {
    grep -c '^>' "$1" || true
}

sum_abundance() {
    awk '
    /^>/ {
        if (match($0,/size=[0-9]+/)) {
            value=substr($0,RSTART+5,RLENGTH-5)
            total+=value
        } else {
            invalid++
        }
    }
    END {
        if (invalid>0) {
            print "ERROR: Cabeceras sin size=" > "/dev/stderr"
            exit 1
        }
        print total+0
    }' "$1"
}

# Cuenta registros S, H y C del archivo UCLUST de SWARM.
count_uclust() {
    awk -F '\t' '
    $1=="S" {s++}
    $1=="H" {h++}
    $1=="C" {c++}
    END {
        print s+0, h+0, c+0
    }' "$1"
}

# Suma secuencias unicas y abundancias de las estadisticas SWARM.
sum_swarm_stats() {
    awk '
    {
        sequences+=$1
        reads+=$2
        clusters++
    }
    END {
        print sequences+0, reads+0, clusters+0
    }' "$1"
}

# Cuenta registros S y H del archivo UC de VSEARCH.
count_uc() {
    awk -F '\t' '
    $1=="S" {s++}
    $1=="H" {h++}
    END {
        print s+0, h+0
    }' "$1"
}

# ------------------------------------------------------------
# 4. PREPARAR RESUMEN COMPARATIVO
# ------------------------------------------------------------

echo
echo "======================================"
echo "PREPARANDO COMPARACION"
echo "======================================"

# Se conserva el escenario sin umbral ya calculado.
cp "$BASELINE_SUMMARY" "$FINAL_SUMMARY"

echo "Escenario sin umbral incorporado."

# ------------------------------------------------------------
# 5. FUNCION DE AGRUPAMIENTO
# ------------------------------------------------------------

run_clustering() {

    THRESHOLD="$1"

    INPUT="$FILTER_DIR/CG_nonchimeras_abund_ge${THRESHOLD}.fasta"

    SCENARIO_DIR="$BASE/abundance_ge${THRESHOLD}"

    SWARM_DIR="$SCENARIO_DIR/SWARM"
    VSEARCH_DIR="$SCENARIO_DIR/VSEARCH_97"

    mkdir -p "$SWARM_DIR" "$VSEARCH_DIR"

    echo
    echo "======================================"
    echo "ESCENARIO: ABUNDANCIA >= ${THRESHOLD}"
    echo "======================================"

    INPUT_SEQUENCES=$(count_fasta "$INPUT")
    INPUT_READS=$(sum_abundance "$INPUT")

    echo "Secuencias de entrada: $INPUT_SEQUENCES"
    echo "Lecturas representadas: $INPUT_READS"

    if [[ "$INPUT_SEQUENCES" -eq 0 || "$INPUT_READS" -eq 0 ]]; then
        echo "ERROR: El FASTA filtrado esta vacio."
        exit 1
    fi

    # ========================================================
    # 5A. SWARM
    # ========================================================

    echo
    echo "--------------------------------------"
    echo "SWARM d=1"
    echo "--------------------------------------"

    SWARM_SEEDS="$SWARM_DIR/CG_SWARM_d1_representatives.fasta"
    SWARM_UCLUST="$SWARM_DIR/CG_SWARM_d1_uclust.tsv"
    SWARM_STATS="$SWARM_DIR/CG_SWARM_d1_statistics.tsv"
    SWARM_CLUSTERS="$SWARM_DIR/CG_SWARM_d1_clusters.txt"
    SWARM_LOG="$SWARM_DIR/CG_SWARM_d1.log"

    # Comprobar que ninguna salida coincide con la entrada.
    for OUTPUT in "$SWARM_SEEDS" "$SWARM_UCLUST" "$SWARM_STATS" "$SWARM_CLUSTERS" "$SWARM_LOG"; do
        if [[ "$OUTPUT" == "$INPUT" ]]; then
            echo "ERROR: Una salida coincide con la entrada."
            exit 1
        fi
    done

    swarm \
        -d 1 \
        -z \
        -t "$THREADS" \
        -o "$SWARM_CLUSTERS" \
        -w "$SWARM_SEEDS" \
        -u "$SWARM_UCLUST" \
        -s "$SWARM_STATS" \
        -l "$SWARM_LOG" \
        "$INPUT"

    if [[ ! -s "$SWARM_SEEDS" || ! -s "$SWARM_UCLUST" || ! -s "$SWARM_STATS" ]]; then
        echo "ERROR: SWARM no ha generado todos los archivos esperados."
        exit 1
    fi

    SWARM_N=$(count_fasta "$SWARM_SEEDS")

    read -r SWARM_S SWARM_H SWARM_C <<< "$(count_uclust "$SWARM_UCLUST")"

    read -r STATS_SEQUENCES STATS_READS STATS_CLUSTERS <<< "$(sum_swarm_stats "$SWARM_STATS")"

    echo "Grupos SWARM: $SWARM_N"
    echo "Registros S: $SWARM_S"
    echo "Registros H: $SWARM_H"
    echo "Registros C: $SWARM_C"
    echo "Secuencias en estadisticas: $STATS_SEQUENCES"
    echo "Lecturas en estadisticas: $STATS_READS"

    if [[ "$SWARM_N" -ne "$SWARM_S" || "$SWARM_N" -ne "$SWARM_C" || "$SWARM_N" -ne "$STATS_CLUSTERS" ]]; then
        echo "ERROR: Los numeros de grupos de SWARM no coinciden."
        exit 1
    fi

    if [[ $((SWARM_S + SWARM_H)) -ne "$INPUT_SEQUENCES" ]]; then
        echo "ERROR: Las asignaciones SWARM no representan todas las secuencias."
        exit 1
    fi

    if [[ "$STATS_SEQUENCES" -ne "$INPUT_SEQUENCES" ]]; then
        echo "ERROR: Las estadisticas SWARM no representan todas las secuencias."
        exit 1
    fi

    if [[ "$STATS_READS" -ne "$INPUT_READS" ]]; then
        echo "ERROR: SWARM no conserva todas las abundancias."
        exit 1
    fi

    # Añadir resultado SWARM al resumen.
    printf "SWARM\tabundancia_ge${THRESHOLD}_d=1\t%s\t%s\t%s\t%s\t%s\t%s\n" \
        "$INPUT_SEQUENCES" "$INPUT_READS" "$SWARM_N" \
        "$SWARM_S" "$SWARM_H" "$STATS_READS" >> "$FINAL_SUMMARY"

    # ========================================================
    # 5B. VSEARCH
    # ========================================================

    echo
    echo "--------------------------------------"
    echo "VSEARCH 97%"
    echo "--------------------------------------"

    VSEARCH_CENTROIDS="$VSEARCH_DIR/CG_VSEARCH_97_centroids.fasta"
    VSEARCH_UC="$VSEARCH_DIR/CG_VSEARCH_97.uc"
    VSEARCH_LOG="$VSEARCH_DIR/CG_VSEARCH_97.log"

    vsearch \
        --cluster_size "$INPUT" \
        --id 0.97 \
        --iddef 2 \
        --sizein \
        --sizeout \
        --centroids "$VSEARCH_CENTROIDS" \
        --uc "$VSEARCH_UC" \
        --threads "$THREADS" \
        --log "$VSEARCH_LOG"

    if [[ ! -s "$VSEARCH_CENTROIDS" || ! -s "$VSEARCH_UC" ]]; then
        echo "ERROR: VSEARCH no ha generado todos los archivos esperados."
        exit 1
    fi

    VSEARCH_N=$(count_fasta "$VSEARCH_CENTROIDS")
    VSEARCH_READS=$(sum_abundance "$VSEARCH_CENTROIDS")

    read -r VSEARCH_S VSEARCH_H <<< "$(count_uc "$VSEARCH_UC")"

    echo "Grupos VSEARCH: $VSEARCH_N"
    echo "Registros S: $VSEARCH_S"
    echo "Registros H: $VSEARCH_H"
    echo "Lecturas en centroides: $VSEARCH_READS"

    if [[ "$VSEARCH_N" -ne "$VSEARCH_S" ]]; then
        echo "ERROR: Centroides y registros S no coinciden."
        exit 1
    fi

    if [[ $((VSEARCH_S + VSEARCH_H)) -ne "$INPUT_SEQUENCES" ]]; then
        echo "ERROR: Las asignaciones VSEARCH no representan todas las secuencias."
        exit 1
    fi

    if [[ "$VSEARCH_READS" -ne "$INPUT_READS" ]]; then
        echo "ERROR: VSEARCH no conserva todas las abundancias."
        exit 1
    fi

    # Añadir resultado VSEARCH al resumen.
    printf "VSEARCH\tabundancia_ge${THRESHOLD}_id=0.97_iddef=2\t%s\t%s\t%s\t%s\t%s\t%s\n" \
        "$INPUT_SEQUENCES" "$INPUT_READS" "$VSEARCH_N" \
        "$VSEARCH_S" "$VSEARCH_H" "$VSEARCH_READS" >> "$FINAL_SUMMARY"

    echo
    echo "Escenario >=${THRESHOLD} completado correctamente."
}

# ------------------------------------------------------------
# 6. EJECUTAR LOS DOS ESCENARIOS
# ------------------------------------------------------------

run_clustering 2

run_clustering 5

# ------------------------------------------------------------
# 7. RESUMEN FINAL
# ------------------------------------------------------------

echo
echo "======================================"
echo "COMPARACION DE LOS SEIS AGRUPAMIENTOS"
echo "======================================"

column -t -s $'\t' "$FINAL_SUMMARY"

echo
echo "Resumen guardado en:"
echo "$FINAL_SUMMARY"

echo
echo "Todos los escenarios han superado las validaciones."
