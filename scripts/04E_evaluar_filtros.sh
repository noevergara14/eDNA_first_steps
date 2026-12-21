#!/bin/bash

###############################################################################
# ETAPA 4E - EVALUACION DE CRITERIOS DE FILTRADO
#
# Proyecto: TFM eDNA - Metabarcoding 12S
# Muestras: CG1-CG20
#
# Objetivo:
# Comparar diferentes longitudes minimas y evaluar su efecto sobre
# la retencion de secuencias, aplicando tambien un filtro de EE.
#
# IMPORTANTE:
# Este script solo analiza. No modifica los archivos FASTQ.
###############################################################################

set -euo pipefail

DIR="results/04_vsearch"

# Evaluar las 20 muestras
for N in {1..20}; do

    SAMPLE="CG${N}"
    FASTQ="${DIR}/${SAMPLE}_merged.fastq"

    echo ""
    echo "========== ${SAMPLE} =========="

    if [[ ! -f "$FASTQ" ]]; then
        echo "ERROR: No se encuentra $FASTQ"
        exit 1
    fi

    awk '
    NR%4==1 {
        header=$0
    }

    NR%4==2 {

        len=length($0)
        total++

        # Extraer los errores esperados (EE) del encabezado
        if (match(header, /ee=[0-9.]+/)) {
            ee=substr(header, RSTART+3, RLENGTH-3)+0
        } else {
            print "ERROR: No se encuentra EE en un encabezado" > "/dev/stderr"
            exit 1
        }

        # Contar secuencias que cumplen EE <= 0.1
        if (ee <= 0.1) {
            ee_ok++
        }

        # Evaluar cuatro longitudes minimas
        for (i=1; i<=4; i++) {

            if (i==1) min=30
            if (i==2) min=40
            if (i==3) min=50
            if (i==4) min=60

            if (len>=min && len<=100) {
                length_ok[i]++

                if (ee<=0.1) {
                    both_ok[i]++
                }
            }
        }
    }

    END {

        printf "Total de secuencias: %d\n", total
        printf "EE <= 0.1: %d (%.2f%%)\n", ee_ok, ee_ok/total*100

        for (i=1; i<=4; i++) {

            if (i==1) min=30
            if (i==2) min=40
            if (i==3) min=50
            if (i==4) min=60

            printf "\nFiltro %d-100 bp:\n", min
            printf "  Solo longitud: %d (%.2f%%)\n", length_ok[i], length_ok[i]/total*100
            printf "  Longitud + EE: %d (%.2f%%)\n", both_ok[i], both_ok[i]/total*100
        }
    }' "$FASTQ"

done

echo ""
echo "Evaluacion de filtros terminada."
