
#!/bin/bash

# ============================================================
# 06A. AGRUPAMIENTO DE SECUENCIAS: SWARM Y VSEARCH
# ============================================================
#
# Objetivo:
# Comparar dos metodos de agrupamiento de secuencias 12S:
#
# 1. SWARM: distancia d=1.
# 2. VSEARCH: identidad del 97% (iddef=2).
#
# Entrada:
# results/06_qc/chimeras/CG_nonchimeras.fasta
#
# Se conservan:
# - Abundancias globales (;size=).
# - Identificadores originales.
# - Singletons no quimericos.
#
# Se excluyen:
# - Quimeras.
# - Secuencias borderline.
#
# ============================================================

set -euo pipefail

# ------------------------------------------------------------
# 1. CONFIGURACION
# ------------------------------------------------------------

INPUT="results/06_qc/chimeras/CG_nonchimeras.fasta"

BASE="results/07_clustering"

SWARM_DIR="$BASE/SWARM"
VSEARCH_DIR="$BASE/VSEARCH_97"
SUMMARY_DIR="$BASE/summary"

THREADS=4

# SWARM
SWARM_SEEDS="$SWARM_DIR/CG_SWARM_d1_representatives.fasta"
SWARM_UCLUST="$SWARM_DIR/CG_SWARM_d1_uclust.tsv"
SWARM_STATS="$SWARM_DIR/CG_SWARM_d1_statistics.tsv"
SWARM_CLUSTERS="$SWARM_DIR/CG_SWARM_d1_clusters.txt"
SWARM_LOG="$SWARM_DIR/CG_SWARM_d1.log"

# VSEARCH
VSEARCH_CENTROIDS="$VSEARCH_DIR/CG_VSEARCH_97_centroids.fasta"
VSEARCH_UC="$VSEARCH_DIR/CG_VSEARCH_97.uc"
VSEARCH_LOG="$VSEARCH_DIR/CG_VSEARCH_97.log"

# Resumen
SUMMARY="$SUMMARY_DIR/clustering_comparison.tsv"

# ------------------------------------------------------------
# 2. COMPROBAR PROGRAMAS Y ARCHIVOS
# ------------------------------------------------------------

echo "======================================"
echo "COMPROBANDO PROGRAMAS"
echo "======================================"

for PROGRAM in swarm vsearch awk grep; do
    if ! command -v "$PROGRAM" >/dev/null 2>&1; then
        echo "ERROR: No se encuentra $PROGRAM."
        exit 1
    fi
done

if [[ ! -s "$INPUT" ]]; then
    echo "ERROR: No se encuentra el FASTA de entrada:"
    echo "$INPUT"
    exit 1
fi

echo "SWARM:"
swarm --version

echo
echo "VSEARCH:"
vsearch --version

# ------------------------------------------------------------
# 3. CREAR DIRECTORIOS
# ------------------------------------------------------------

mkdir -p "$SWARM_DIR"
mkdir -p "$VSEARCH_DIR"
mkdir -p "$SUMMARY_DIR"

# ------------------------------------------------------------
# 4. FUNCIONES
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

# Cuenta registros S, H y C de un archivo UCLUST.
# SWARM utiliza los tres tipos de registro.
count_uclust() {
    awk -F '\t' '
    NF != 10 {
        invalid++
        next
    }
    $1=="S" {s++}
    $1=="H" {h++}
    $1=="C" {c++}
    END {
        if (invalid>0) {
            print "ERROR: Hay registros UCLUST con formato incorrecto." > "/dev/stderr"
            exit 1
        }
        print s+0, h+0, c+0
    }' "$1"
}

# Cuenta registros S y H de la salida UC de VSEARCH.
count_uc() {
    awk -F '\t' '
    $1=="S" {s++}
    $1=="H" {h++}
    END {
        print s+0, h+0
    }' "$1"
}

# ------------------------------------------------------------
# 5. VALIDAR FASTA DE ENTRADA
# ------------------------------------------------------------

echo
echo "======================================"
echo "VALIDANDO FASTA DE ENTRADA"
echo "======================================"

INPUT_SEQUENCES=$(count_fasta "$INPUT")
INPUT_READS=$(sum_abundance "$INPUT")

echo "Secuencias unicas: $INPUT_SEQUENCES"
echo "Lecturas representadas: $INPUT_READS"

if [[ "$INPUT_SEQUENCES" -eq 0 || "$INPUT_READS" -eq 0 ]]; then
    echo "ERROR: El FASTA esta vacio o no contiene abundancias validas."
    exit 1
fi

# Comprobar que ningun archivo de salida coincide con la entrada.
for OUTPUT in \
    "$SWARM_SEEDS" "$SWARM_UCLUST" "$SWARM_STATS" \
    "$SWARM_CLUSTERS" "$SWARM_LOG" \
    "$VSEARCH_CENTROIDS" "$VSEARCH_UC" "$VSEARCH_LOG"
do
    if [[ "$OUTPUT" == "$INPUT" ]]; then
        echo "ERROR: Una salida coincide con el archivo de entrada."
        exit 1
    fi
done

# ------------------------------------------------------------
# 6. AGRUPAMIENTO CON SWARM
# ------------------------------------------------------------

echo
echo "======================================"
echo "AGRUPAMIENTO CON SWARM"
echo "======================================"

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

# ------------------------------------------------------------
# 7. VALIDAR RESULTADOS DE SWARM
# ------------------------------------------------------------

echo
echo "======================================"
echo "VALIDANDO RESULTADOS DE SWARM"
echo "======================================"

SWARM_N=$(count_fasta "$SWARM_SEEDS")
SWARM_READS=$(sum_abundance "$SWARM_SEEDS")

read -r SWARM_S SWARM_H SWARM_C <<< "$(count_uclust "$SWARM_UCLUST")"

echo "Grupos SWARM: $SWARM_N"
echo "Registros S: $SWARM_S"
echo "Registros H: $SWARM_H"
echo "Registros C: $SWARM_C"
echo "Lecturas en representantes: $SWARM_READS"

if [[ "$SWARM_N" -ne "$SWARM_S" ]]; then
    echo "ERROR: Representantes y registros S no coinciden."
    exit 1
fi

if [[ "$SWARM_N" -ne "$SWARM_C" ]]; then
    echo "ERROR: Representantes y registros C no coinciden."
    exit 1
fi

if [[ $((SWARM_S + SWARM_H)) -ne "$INPUT_SEQUENCES" ]]; then
    echo "ERROR: Las asignaciones SWARM no representan todas las secuencias."
    exit 1
fi

if [[ "$SWARM_READS" -ne "$INPUT_READS" ]]; then
    echo "ERROR: SWARM no conserva todas las abundancias."
    exit 1
fi

# ------------------------------------------------------------
# 8. AGRUPAMIENTO CON VSEARCH AL 97%
# ------------------------------------------------------------

echo
echo "======================================"
echo "AGRUPAMIENTO CON VSEARCH 97%"
echo "======================================"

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

# ------------------------------------------------------------
# 9. VALIDAR RESULTADOS DE VSEARCH
# ------------------------------------------------------------

echo
echo "======================================"
echo "VALIDANDO RESULTADOS DE VSEARCH"
echo "======================================"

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

# ------------------------------------------------------------
# 10. GENERAR RESUMEN COMPARATIVO
# ------------------------------------------------------------

echo
echo "======================================"
echo "GENERANDO RESUMEN COMPARATIVO"
echo "======================================"

{
    printf "Metodo\tParametros\tSecuencias_entrada\tLecturas_entrada\tGrupos\tRegistros_S\tRegistros_H\tLecturas_representadas\n"

    printf "SWARM\td=1\t%s\t%s\t%s\t%s\t%s\t%s\n" \
        "$INPUT_SEQUENCES" "$INPUT_READS" "$SWARM_N" \
        "$SWARM_S" "$SWARM_H" "$SWARM_READS"

    printf "VSEARCH\tid=0.97_iddef=2\t%s\t%s\t%s\t%s\t%s\t%s\n" \
        "$INPUT_SEQUENCES" "$INPUT_READS" "$VSEARCH_N" \
        "$VSEARCH_S" "$VSEARCH_H" "$VSEARCH_READS"

} > "$SUMMARY"

# ------------------------------------------------------------
# 11. RESULTADO FINAL
# ------------------------------------------------------------

echo
echo "======================================"
echo "AGRUPAMIENTOS COMPLETADOS"
echo "======================================"

echo
echo "SWARM:"
echo "Representantes: $SWARM_SEEDS"
echo "Asignaciones:   $SWARM_UCLUST"
echo "Estadisticas:   $SWARM_STATS"
echo "Clusters:       $SWARM_CLUSTERS"
echo "Log:            $SWARM_LOG"

echo
echo "VSEARCH:"
echo "Centroides:     $VSEARCH_CENTROIDS"
echo "Asignaciones:   $VSEARCH_UC"
echo "Log:            $VSEARCH_LOG"

echo
echo "Resumen comparativo: $SUMMARY"

echo
echo "======================================"
echo "COMPARACION DE AGRUPAMIENTOS"
echo "======================================"

column -t -s $'\t' "$SUMMARY"

echo
echo "Todas las comprobaciones se han superado."
echo "Las abundancias se han conservado en ambos metodos."

