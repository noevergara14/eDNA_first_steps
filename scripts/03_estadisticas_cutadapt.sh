
#!/bin/bash

###############################################################################
# ETAPA 3 - ESTADÍSTICAS DE LAS LECTURAS TRAS EL RECORTE DE PRIMERS
#
# Proyecto: TFM eDNA - Metabarcoding de peces (marcador 12S)
#
# Objetivo:
# Obtener estadísticas de calidad y longitud de las lecturas R1 y R2
# después del recorte de primers realizado con Cutadapt.
#
# Herramienta:
# SeqKit
#
# Resultados:
# - Estadísticas generales: seqkit_stats_R1.txt y seqkit_stats_R2.txt
# - Distribución de longitudes: length_distribution_R1.tsv y
#   length_distribution_R2.tsv
#
# Las lecturas originales y los FASTQ recortados no se modifican.
###############################################################################

set -euo pipefail

DIR="results/03_cutadapt"

# Comprobar que SeqKit está instalado
if ! command -v seqkit >/dev/null 2>&1; then
    echo "ERROR: SeqKit no está instalado o no está disponible."
    exit 1
fi

# Comprobar que existen archivos R1 y R2
shopt -s nullglob
R1_FILES=("$DIR"/*_R1_cutadapt.fastq.gz)
R2_FILES=("$DIR"/*_R2_cutadapt.fastq.gz)

if [[ ${#R1_FILES[@]} -eq 0 || ${#R2_FILES[@]} -eq 0 ]]; then
    echo "ERROR: No se encuentran los FASTQ recortados."
    exit 1
fi

echo "Generando estadísticas generales..."

# Estadísticas generales de R1 y R2
seqkit stats -a "${R1_FILES[@]}" > "$DIR/seqkit_stats_R1.txt"
seqkit stats -a "${R2_FILES[@]}" > "$DIR/seqkit_stats_R2.txt"

echo "Generando distribuciones de longitud..."

# Cabeceras de los archivos TSV
printf "Muestra\tTotal\tVacias\tCortas_menor_69pb\tLongitud_69pb\tLargas_mayor_69pb\n" \
    > "$DIR/length_distribution_R1.tsv"

printf "Muestra\tTotal\tVacias\tCortas_menor_69pb\tLongitud_69pb\tLargas_mayor_69pb\n" \
    > "$DIR/length_distribution_R2.tsv"

# Distribución de longitudes para R1
for f in "${R1_FILES[@]}"; do
    muestra=$(basename "$f" _R1_cutadapt.fastq.gz)

    seqkit fx2tab -l "$f" | awk -F'\t' -v m="$muestra" '
    {
        len=$NF
        total++

        if (len == 0) vacias++
        else if (len < 69) cortas++
        else if (len == 69) esperadas++
        else largas++
    }
    END {
        printf "%s\t%d\t%d\t%d\t%d\t%d\n",
        m, total, vacias, cortas, esperadas, largas
    }' >> "$DIR/length_distribution_R1.tsv"
done

# Distribución de longitudes para R2
for f in "${R2_FILES[@]}"; do
    muestra=$(basename "$f" _R2_cutadapt.fastq.gz)

    seqkit fx2tab -l "$f" | awk -F'\t' -v m="$muestra" '
    {
        len=$NF
        total++

        if (len == 0) vacias++
        else if (len < 69) cortas++
        else if (len == 69) esperadas++
        else largas++
    }
    END {
        printf "%s\t%d\t%d\t%d\t%d\t%d\n",
        m, total, vacias, cortas, esperadas, largas
    }' >> "$DIR/length_distribution_R2.tsv"
done

echo "======================================"
echo "Estadísticas generadas correctamente."
echo "Resultados guardados en $DIR/"
echo "======================================"
