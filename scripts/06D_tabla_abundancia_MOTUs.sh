#!/usr/bin/env bash
set -euo pipefail

SWARM_UC="results/07_clustering/SWARM/CG_SWARM_d1_uclust.tsv"
VSEARCH_UC="results/07_clustering/VSEARCH_97/CG_VSEARCH_97.uc"

OUTDIR="results/08_motu_tables"
mkdir -p "$OUTDIR"

EXPECTED_SEQUENCES=16313
EXPECTED_READS=5123772

build_matrix() {

    METHOD="$1"
    INPUT="$2"
    MATRIX="$3"
    SUMMARY="$4"

    echo
    echo "======================================"
    echo "CONSTRUYENDO MATRIZ: $METHOD"
    echo "======================================"

    awk \
        -v method="$METHOD" \
        -v matrix="$MATRIX" \
        -v summary="$SUMMARY" \
        -v expected_sequences="$EXPECTED_SEQUENCES" \
        -v expected_reads="$EXPECTED_READS" '
    BEGIN {
        FS = "[[:space:]]+"

        for (i=1; i<=20; i++) {
            samples[i] = "CG" i
            valid_samples[samples[i]] = 1
        }
    }

    /^[SH][[:space:]]/ {

        group = $2

        # Extraer el primer identificador de secuencia.
        if (!match($0, /CG[0-9]+_[0-9]+;size=[0-9]+/)) {
            print "ERROR: No se pudo extraer el identificador:" $0 > "/dev/stderr"
            errors++
            next
        }

        identifier = substr($0, RSTART, RLENGTH)

        # Extraer muestra y abundancia.
        split(identifier, parts, "_")
        sample = parts[1]

        abundance = identifier
        sub(/^.*;size=/, "", abundance)
        abundance += 0

        if (!(sample in valid_samples)) {
            print "ERROR: Muestra no reconocida: " sample > "/dev/stderr"
            errors++
            next
        }

        if (abundance < 1) {
            print "ERROR: Abundancia no válida: " identifier > "/dev/stderr"
            errors++
            next
        }

        if (seen[identifier]++) {
            print "ERROR: Secuencia asignada más de una vez: " identifier > "/dev/stderr"
            errors++
            next
        }

        groups[group] = 1
        abundance_by_group[group, sample] += abundance

        sequence_count++
        read_count += abundance
    }

    END {

        if (errors > 0) {
            print "ERROR: Se encontraron problemas. No se valida la matriz." > "/dev/stderr"
            exit 1
        }

        # Construir matriz.
        printf "MOTU" > matrix

        for (i=1; i<=20; i++) {
            printf "\t%s", samples[i] > matrix
        }
        printf "\n" > matrix

        PROCINFO["sorted_in"] = "@ind_num_asc"

        for (group in groups) {
            printf "%s_%s", method, group > matrix

            for (i=1; i<=20; i++) {
                sample = samples[i]
                value = abundance_by_group[group, sample] + 0
                printf "\t%.0f", value > matrix
            }

            printf "\n" > matrix
            group_count++
        }

        close(matrix)

        # Resumen de validación.
        print "Metodo\tSecuencias_asignadas\tLecturas_representadas\tMOTUs" > summary
        printf "%s\t%d\t%.0f\t%d\n", method, sequence_count, read_count, group_count >> summary
        close(summary)

        print "Secuencias asignadas:", sequence_count
        print "Lecturas representadas:", read_count
        print "MOTUs:", group_count

        if (sequence_count != expected_sequences) {
            print "ERROR: El número de secuencias no coincide." > "/dev/stderr"
            exit 1
        }

        if (read_count != expected_reads) {
            print "ERROR: La abundancia total no coincide." > "/dev/stderr"
            exit 1
        }

        print "Validación correcta."
    }
    ' "$INPUT"
}

build_matrix \
    "SWARM" \
    "$SWARM_UC" \
    "$OUTDIR/SWARM_d1_abundance.tsv" \
    "$OUTDIR/SWARM_d1_summary.tsv"

build_matrix \
    "VSEARCH97" \
    "$VSEARCH_UC" \
    "$OUTDIR/VSEARCH97_abundance.tsv" \
    "$OUTDIR/VSEARCH97_summary.tsv"

# Resumen conjunto.
{
    head -n 1 "$OUTDIR/SWARM_d1_summary.tsv"
    tail -n 1 "$OUTDIR/SWARM_d1_summary.tsv"
    tail -n 1 "$OUTDIR/VSEARCH97_summary.tsv"
} > "$OUTDIR/abundance_matrix_validation.tsv"

echo
echo "======================================"
echo "MATRICES GENERADAS"
echo "======================================"
cat "$OUTDIR/abundance_matrix_validation.tsv"

echo
echo "Archivos guardados en: $OUTDIR"
