#!/bin/bash

set -euo pipefail

DB="$HOME/databases/MIDORI2/srRNA_UNIQ/database/MIDORI2_UNIQ_NUC_GB274_srRNA_BLAST"
OUTDIR="results/09_taxonomy"
QUERYDIR="$OUTDIR/queries"
LOGDIR="$OUTDIR/logs"
THREADS=4

mkdir -p "$OUTDIR" "$LOGDIR"

echo "======================================"
echo "IDENTIFICACION TAXONOMICA - MiDORI2"
echo "======================================"

# Comprobar programas
for program in blastn; do
    if ! command -v "$program" >/dev/null 2>&1; then
        echo "ERROR: no se encuentra $program"
        exit 1
    fi
done

# Comprobar base de datos
if ! blastdbcmd -db "$DB" -info >/dev/null 2>&1; then
    echo "ERROR: no se puede acceder a la base de datos"
    exit 1
fi

# Función para ejecutar BLAST
run_blast() {
    local METHOD="$1"
    local QUERY="$2"
    local OUTPUT="$3"
    local LOG="$4"

    if [[ ! -s "$QUERY" ]]; then
        echo "ERROR: FASTA vacío o inexistente: $QUERY"
        exit 1
    fi

    echo
    echo "Procesando: $METHOD"
    echo "Consultas: $QUERY"

    blastn \
        -task blastn-short \
        -query "$QUERY" \
        -db "$DB" \
        -num_threads "$THREADS" \
        -max_target_seqs 50 \
        -max_hsps 1 \
        -outfmt "6 qseqid saccver pident length qlen qcovhsp qstart qend sstart send evalue bitscore stitle" \
        -out "$OUTPUT" \
        2> "$LOG"

    echo "Finalizado: $METHOD"
    echo "Resultados: $OUTPUT"
    echo "Alineamientos: $(wc -l < "$OUTPUT")"
    echo "Consultas con resultados: $(cut -f1 "$OUTPUT" | sort -u | wc -l)"
}

run_blast \
    "SWARM" \
    "$QUERYDIR/SWARM_queries.fasta" \
    "$OUTDIR/SWARM_MiDORI.tsv" \
    "$LOGDIR/SWARM_MiDORI.log"

run_blast \
    "VSEARCH" \
    "$QUERYDIR/VSEARCH_queries.fasta" \
    "$OUTDIR/VSEARCH_MiDORI.tsv" \
    "$LOGDIR/VSEARCH_MiDORI.log"

echo
echo "======================================"
echo "AMBOS ANALISIS COMPLETADOS"
echo "======================================"
