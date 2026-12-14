
#!/bin/bash

###############################################################################
# ETAPA 3 - RECORTE DE PRIMERS CON CUTADAPT
#
# Proyecto: TFM eDNA - Metabarcoding de peces (marcador 12S)
#
# Objetivo:
# Eliminar los primers forward y reverse de las lecturas R1 y R2,
# conservando la región barcode (~69 pb).
#
# Datos de entrada:
# Archivos FASTQ originales comprimidos (.fastq.gz).
#
# Herramienta:
# Cutadapt
#
# Resultados:
# - FASTQ recortados: results/03_cutadapt/
# - Informes de filtrado: pendientes de incorporar.
#
# IMPORTANTE:
# Los archivos originales de raw/ no se modifican.
#
###############################################################################

# ---------------------------------------------------------------------------
# MUESTRA CG1
# ---------------------------------------------------------------------------

# Adaptadores enlazados:
# R1: primer Forward ... complementario inverso del Reverse.
# R2: primer Reverse ... complementario inverso del Forward.
#
# ^         : el primer inicial debe estar al principio de la lectura.
# ...       : separa los dos primers del adaptador enlazado.
# ;required : exige encontrar también el segundo primer.
# -a / -A   : adaptadores enlazados para R1 y R2.
# --discard-untrimmed: descarta lecturas que no cumplen los requisitos.
# -o / -p   : archivos de salida para R1 y R2, respectivamente.

cutadapt \
  -a '^ACACCGCCCGTCACTCT...CATGGTAAGTGTACCGGAAG;required' \
  -A '^CTTCCGGTACACTTACCATG...AGAGTGACGGGCGGTGT;required' \
  --discard-untrimmed \
  -o results/03_cutadapt/CG1_R1_cutadapt.fastq.gz \
  -p results/03_cutadapt/CG1_R2_cutadapt.fastq.gz \
  raw/CG1-12S_S1_L001_R1_001.fastq.gz \
  raw/CG1-12S_S1_L001_R2_001.fastq.gz
