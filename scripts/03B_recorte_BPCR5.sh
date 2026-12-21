
#!/bin/bash

###############################################################################
# ETAPA 3B - RECORTE DE PRIMERS CON CUTADAPT
#
# Proyecto: TFM eDNA - Metabarcoding de peces (marcador 12S)
# Muestra: BPCR5 (control de PCR)
#
# Objetivo:
# Eliminar los primers forward y reverse de las lecturas R1 y R2.
#
# Resultados:
# - FASTQ recortados: results/BPCR5/03_cutadapt/
# - Informe estadístico: results/BPCR5/03_cutadapt/
#
# IMPORTANTE:
# Los archivos originales de raw/ no se modifican.
###############################################################################

set -euo pipefail

# Directorio de salida
mkdir -p results/BPCR5/03_cutadapt

# Archivos de entrada
R1="raw/BPCR5-12S_S1_L001_R1_001.fastq.gz"
R2="raw/BPCR5-12S_S1_L001_R2_001.fastq.gz"

# Archivos de salida
OUT_R1="results/BPCR5/03_cutadapt/BPCR5_R1_cutadapt.fastq.gz"
OUT_R2="results/BPCR5/03_cutadapt/BPCR5_R2_cutadapt.fastq.gz"
REPORT="results/BPCR5/03_cutadapt/BPCR5_cutadapt_report.txt"

echo "======================================"
echo "Procesando BPCR5 (control de PCR)"
echo "======================================"

# Comprobar que existen los archivos originales
if [[ ! -f "$R1" || ! -f "$R2" ]]; then
    echo "ERROR: No se encuentran los archivos de BPCR5"
    exit 1
fi

# Recorte de primers
cutadapt \
  -a '^ACACCGCCCGTCACTCT...CATGGTAAGTGTACCGGAAG;required' \
  -A '^CTTCCGGTACACTTACCATG...AGAGTGACGGGCGGTGT;required' \
  --discard-untrimmed \
  -o "$OUT_R1" \
  -p "$OUT_R2" \
  "$R1" \
  "$R2" \
  > "$REPORT" 2>&1

echo "BPCR5 completada."
echo "Informe: $REPORT"

echo "======================================"
