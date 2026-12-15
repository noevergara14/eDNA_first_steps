
#!/bin/bash

###############################################################################
# ETAPA 4A - FUSION DE LECTURAS PAIRED-END CON VSEARCH
#
# Proyecto: TFM eDNA - Metabarcoding 12S
# Muestras: CG1-CG20
#
# Objetivo:
# Fusionar las lecturas forward (R1) y reverse (R2) de cada muestra.
# Las lecturas que no puedan fusionarse se guardaran por separado.
#
# Resultados:
# - Secuencias fusionadas.
# - Secuencias no fusionadas (R1 y R2).
# - Informe de fusion.
# - Tabla de errores esperados y diferencias en el solapamiento.
###############################################################################

set -euo pipefail

# 1. DEFINIR DIRECTORIOS
INPUT="results/03_cutadapt"
OUTPUT="results/04_vsearch"

# 2. PROCESAR LAS 20 MUESTRAS
for N in {1..20}; do

    # Identificador de la muestra
    SAMPLE="CG${N}"

    # Archivos de entrada
    R1="${INPUT}/${SAMPLE}_R1_cutadapt.fastq.gz"
    R2="${INPUT}/${SAMPLE}_R2_cutadapt.fastq.gz"

    # Archivos de salida
    MERGED="${OUTPUT}/${SAMPLE}_merged.fastq"
    NOTMERGED_R1="${OUTPUT}/${SAMPLE}_notmerged_R1.fastq"
    NOTMERGED_R2="${OUTPUT}/${SAMPLE}_notmerged_R2.fastq"
    LOG="${OUTPUT}/${SAMPLE}_merge.log"
    EE="${OUTPUT}/${SAMPLE}_expected_errors.tsv"

    echo ""
    echo "Fusionando muestra ${SAMPLE}..."

    # 3. COMPROBAR QUE EXISTEN LOS ARCHIVOS DE ENTRADA
    if [[ ! -f "$R1" || ! -f "$R2" ]]; then
        echo "ERROR: No se encuentran los archivos de entrada de ${SAMPLE}"
        exit 1
    fi

    # 4. FUSIONAR R1 Y R2 CON VSEARCH
    vsearch \
        --fastq_mergepairs "$R1" \
        --reverse "$R2" \
        --fastqout "$MERGED" \
        --fastqout_notmerged_fwd "$NOTMERGED_R1" \
        --fastqout_notmerged_rev "$NOTMERGED_R2" \
        --sample "$SAMPLE" \
        --fastq_eeout \
        --log "$LOG" \
        --eetabbedout "$EE"

    echo "Muestra ${SAMPLE} terminada."

done

# 5. MENSAJE FINAL
echo ""
echo "Fusion de las 20 muestras terminada correctamente."
