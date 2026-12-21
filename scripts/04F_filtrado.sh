
#!/bin/bash

###############################################################################
# ETAPA 4F - FILTRADO DE SECUENCIAS FUSIONADAS
#
# Proyecto: TFM eDNA - Metabarcoding 12S
# Muestras: CG1-CG20
#
# Objetivo:
# Filtrar las secuencias fusionadas mediante VSEARCH, aplicando criterios
# de longitud y errores esperados (EE).
#
# Parametros:
# - Longitud minima: 50 bp
# - Longitud maxima: 100 bp
# - Errores esperados maximos: 0.1
###############################################################################

set -euo pipefail

# 1. DEFINIR DIRECTORIO DE TRABAJO
DIR="results/04_vsearch"

# 2. PROCESAR LAS 20 MUESTRAS
for N in {1..20}; do

    # Identificador de la muestra
    SAMPLE="CG${N}"

    # Archivos de entrada, salida e informe
    FASTQ="${DIR}/${SAMPLE}_merged.fastq"
    OUT="${DIR}/${SAMPLE}_filtered.fastq"
    LOG="${DIR}/${SAMPLE}_filter_report.txt"

    echo ""
    echo "Procesando muestra ${SAMPLE}..."

    # 3. COMPROBAR QUE EXISTE EL ARCHIVO DE ENTRADA
    if [[ ! -f "$FASTQ" ]]; then
        echo "ERROR: No se encuentra $FASTQ"
        exit 1
    fi

    # 4. APLICAR FILTROS CON VSEARCH
    vsearch \
        --fastq_filter "$FASTQ" \
        --fastq_minlen 50 \
        --fastq_maxlen 100 \
        --fastq_maxee 0.1 \
        --fastqout "$OUT" \
        > "$LOG" 2>&1

    echo "Muestra ${SAMPLE} terminada."

done

# 5. MENSAJE FINAL
echo ""
echo "Filtrado de las 20 muestras terminado correctamente."
