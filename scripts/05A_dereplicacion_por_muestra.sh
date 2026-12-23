
#!/usr/bin/env bash

# ============================================================
# 05A - Dereplicacion de secuencias por muestra
# Proyecto: TFM eDNA - Marcador 12S
#
# Objetivo:
# Identificar secuencias unicas dentro de cada muestra,
# conservando su abundancia mediante la anotacion size=.
#
# Entradas:
# results/04_vsearch/CGn_filtered.fastq
#
# Salidas:
# results/05_dereplication/CGn_derep.fasta
# results/05_dereplication/CGn_derep.uc
# results/05_dereplication/dereplication_summary.tsv
# ============================================================

set -euo pipefail

INPUT_DIR="results/04_vsearch"
OUTPUT_DIR="results/05_dereplication"

mkdir -p "$OUTPUT_DIR"

# Comprobar que VSEARCH esta instalado
if ! command -v vsearch >/dev/null 2>&1; then
    echo "ERROR: VSEARCH no esta instalado o no esta disponible."
    exit 1
fi

# Preparar tabla resumen
SUMMARY="$OUTPUT_DIR/dereplication_summary.tsv"

echo -e "Muestra\tLecturas_iniciales\tSecuencias_unicas\tSingletons\tLecturas_representadas\tAbundancia_maxima" > "$SUMMARY"

# Procesar las 20 muestras
for i in {1..20}; do

    SAMPLE="CG${i}"
    INPUT="$INPUT_DIR/${SAMPLE}_filtered.fastq"
    FASTA="$OUTPUT_DIR/${SAMPLE}_derep.fasta"
    UC="$OUTPUT_DIR/${SAMPLE}_derep.uc"

    echo
    echo "======================================"
    echo "Procesando $SAMPLE"
    echo "======================================"

    # Comprobar archivo de entrada
    if [[ ! -s "$INPUT" ]]; then
        echo "ERROR: No existe el archivo $INPUT"
        exit 1
    fi

    # Dereplicacion
    vsearch \
        --fastx_uniques "$INPUT" \
        --fastaout "$FASTA" \
        --sizeout \
        --relabel "${SAMPLE}_" \
        --uc "$UC" \
        --fasta_width 0

    # Contar registros FASTQ originales (4 lineas por registro)
    INITIAL=$(awk '
        END {
            if (NR % 4 != 0) {
                print "ERROR: FASTQ incompleto" > "/dev/stderr"
                exit 1
            }
            print NR / 4
        }
    ' "$INPUT")

    # Calcular estadisticas del FASTA dereplicado
    awk -F 'size=' -v sample="$SAMPLE" -v initial="$INITIAL" '
    /^>/ {
        split($2,a,";");
        abundance=a[1]+0;

        unique++;
        total+=abundance;

        if (abundance==1) {
            singletons++;
        }

        if (abundance>max) {
            max=abundance;
        }
    }
    END {
        print sample "\t" initial "\t" unique "\t" singletons "\t" total "\t" max;
    }' "$FASTA" >> "$SUMMARY"

    # Comprobar que se conserva el numero de lecturas
    REPRESENTED=$(awk -F 'size=' '
        /^>/ {
            split($2,a,";");
            total+=a[1];
        }
        END {print total+0}
    ' "$FASTA")

    if [[ "$INITIAL" -ne "$REPRESENTED" ]]; then
        echo "ERROR: Las abundancias de $SAMPLE no coinciden con las lecturas iniciales."
        echo "Iniciales: $INITIAL | Representadas: $REPRESENTED"
        exit 1
    fi

    echo "$SAMPLE completada correctamente."
    echo "Lecturas: $REPRESENTED"
done

echo
echo "======================================"
echo "Dereplicacion completada."
echo "Resumen: $SUMMARY"
echo "======================================"
