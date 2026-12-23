#!/usr/bin/env bash

# ============================================================
# 05B - DEREPLICACION GLOBAL DE SECUENCIAS
# ============================================================
#
# Objetivo:
#   Combinar las secuencias dereplicadas de las 20 muestras
#   ambientales (CG1-CG20) y realizar una segunda
#   dereplicacion a escala global.
#
# Procedimiento:
#   1. Comprobar los FASTA individuales.
#   2. Concatenar los 20 FASTA en un archivo conjunto.
#   3. Validar el numero de secuencias y las abundancias.
#   4. Realizar la dereplicacion global con VSEARCH.
#   5. Generar un archivo UC para conservar la trazabilidad
#      de las secuencias agrupadas.
#   6. Validar que se conservan todas las lecturas.
#
# Entradas:
#   results/05_dereplication/CG1_derep.fasta
#   ...
#   results/05_dereplication/CG20_derep.fasta
#
#   results/05_dereplication/dereplication_summary.tsv
#
# Salidas:
#   results/05_dereplication/global/CG_all_derep.fasta
#   results/05_dereplication/global/CG_global_derep.fasta
#   results/05_dereplication/global/CG_global_derep.uc
#   results/05_dereplication/global/global_dereplication_summary.tsv
#
# Herramienta:
#   VSEARCH
#
# Opciones principales:
#   --derep_fulllength : agrupa secuencias completamente identicas.
#   --sizein           : interpreta las abundancias de entrada.
#   --sizeout          : conserva las abundancias en la salida.
#   --uc               : genera el archivo de correspondencias.
#   --fasta_width 0    : escribe las secuencias sin saltos de linea.
#
# Importante:
#   Esta etapa no realiza agrupamiento por similitud,
#   deteccion de quimeras ni eliminacion de singletons.
#   Las muestras se mantienen identificables mediante los
#   identificadores originales y el archivo UC.
#
# ============================================================

set -euo pipefail

# ------------------------------------------------------------
# 1. RUTAS Y CONFIGURACION
# ------------------------------------------------------------

INPUT_DIR="results/05_dereplication"
OUTPUT_DIR="${INPUT_DIR}/global"

SUMMARY_INPUT="${INPUT_DIR}/dereplication_summary.tsv"
SUMMARY_OUTPUT="${OUTPUT_DIR}/global_dereplication_summary.tsv"

mkdir -p "$OUTPUT_DIR"

# ------------------------------------------------------------
# 2. COMPROBAR VSEARCH
# ------------------------------------------------------------

if ! command -v vsearch >/dev/null 2>&1; then
    echo "ERROR: VSEARCH no esta instalado o no esta disponible."
    exit 1
fi

echo "Version de VSEARCH:"
vsearch --version

# ------------------------------------------------------------
# 3. COMPROBAR ARCHIVOS DE ENTRADA
# ------------------------------------------------------------

if [[ ! -s "$SUMMARY_INPUT" ]]; then
    echo "ERROR: No se encuentra el resumen de dereplicacion:"
    echo "$SUMMARY_INPUT"
    exit 1
fi

echo
echo "Comprobando los FASTA individuales..."

for i in {1..20}; do
    SAMPLE="CG${i}"
    INPUT="${INPUT_DIR}/${SAMPLE}_derep.fasta"

    if [[ ! -s "$INPUT" ]]; then
        echo "ERROR: Falta el archivo $INPUT"
        exit 1
    fi

    if ! grep -q '^>' "$INPUT"; then
        echo "ERROR: El archivo $INPUT no contiene secuencias."
        exit 1
    fi
done

echo "Los 20 FASTA individuales estan disponibles."

# ------------------------------------------------------------
# 4. CALCULAR LOS VALORES ESPERADOS
# ------------------------------------------------------------

EXPECTED_SAMPLES=$(awk -F '\t' 'NR>1 {n++} END {print n+0}' \
    "$SUMMARY_INPUT")

EXPECTED_READS=$(awk -F '\t' '
NR>1 {total+=$2}
END {print total+0}
' "$SUMMARY_INPUT")

EXPECTED_UNIQUE=$(awk -F '\t' '
NR>1 {total+=$3}
END {print total+0}
' "$SUMMARY_INPUT")

if [[ "$EXPECTED_SAMPLES" -ne 20 ]]; then
    echo "ERROR: El resumen no contiene exactamente 20 muestras."
    exit 1
fi

echo
echo "Valores esperados segun el resumen individual:"
echo "Muestras: $EXPECTED_SAMPLES"
echo "Lecturas: $EXPECTED_READS"
echo "Secuencias unicas por muestra (suma): $EXPECTED_UNIQUE"

# ------------------------------------------------------------
# 5. CONCATENAR LOS FASTA INDIVIDUALES
# ------------------------------------------------------------

GLOBAL_INPUT="${OUTPUT_DIR}/CG_all_derep.fasta"

echo
echo "======================================"
echo "Concatenando los FASTA individuales"
echo "======================================"

: > "$GLOBAL_INPUT"

for i in {1..20}; do
    SAMPLE="CG${i}"
    INPUT="${INPUT_DIR}/${SAMPLE}_derep.fasta"

    cat "$INPUT" >> "$GLOBAL_INPUT"
done

# Contar secuencias del FASTA conjunto
CONCAT_UNIQUE=$(grep -c '^>' "$GLOBAL_INPUT")

# Sumar abundancias del FASTA conjunto
CONCAT_READS=$(awk -F 'size=' '
/^>/ {
    split($2,a,";");
    total+=a[1];
}
END {print total+0}
' "$GLOBAL_INPUT")

echo "Secuencias concatenadas: $CONCAT_UNIQUE"
echo "Lecturas representadas: $CONCAT_READS"

if [[ "$CONCAT_UNIQUE" -ne "$EXPECTED_UNIQUE" ]]; then
    echo "ERROR: El numero de secuencias concatenadas no coincide."
    exit 1
fi

if [[ "$CONCAT_READS" -ne "$EXPECTED_READS" ]]; then
    echo "ERROR: Las abundancias del FASTA conjunto no coinciden."
    exit 1
fi

echo "Concatenacion validada correctamente."

# ------------------------------------------------------------
# 6. DEREPLICACION GLOBAL CON VSEARCH
# ------------------------------------------------------------

GLOBAL_FASTA="${OUTPUT_DIR}/CG_global_derep.fasta"
GLOBAL_UC="${OUTPUT_DIR}/CG_global_derep.uc"

echo
echo "======================================"
echo "Realizando dereplicacion global"
echo "======================================"

vsearch \
    --derep_fulllength "$GLOBAL_INPUT" \
    --output "$GLOBAL_FASTA" \
    --sizein \
    --sizeout \
    --uc "$GLOBAL_UC" \
    --fasta_width 0

# ------------------------------------------------------------
# 7. VALIDAR EL FASTA GLOBAL
# ------------------------------------------------------------

echo
echo "======================================"
echo "Validando resultados globales"
echo "======================================"

GLOBAL_UNIQUE=$(grep -c '^>' "$GLOBAL_FASTA")

GLOBAL_READS=$(awk -F 'size=' '
/^>/ {
    split($2,a,";");
    total+=a[1];
}
END {print total+0}
' "$GLOBAL_FASTA")

UC_SEEDS=$(awk -F '\t' '$1=="S" {n++} END {print n+0}' \
    "$GLOBAL_UC")

UC_HITS=$(awk -F '\t' '$1=="H" {n++} END {print n+0}' \
    "$GLOBAL_UC")

MAX_ABUNDANCE=$(awk -F 'size=' '
/^>/ {
    split($2,a,";");
    if (a[1]>max) max=a[1];
}
END {print max+0}
' "$GLOBAL_FASTA")

echo "Secuencias globales: $GLOBAL_UNIQUE"
echo "Lecturas representadas: $GLOBAL_READS"
echo "Registros S en UC: $UC_SEEDS"
echo "Registros H en UC: $UC_HITS"
echo "Abundancia maxima: $MAX_ABUNDANCE"

# ------------------------------------------------------------
# 8. COMPROBACIONES DE CONSISTENCIA
# ------------------------------------------------------------

if [[ "$GLOBAL_READS" -ne "$EXPECTED_READS" ]]; then
    echo "ERROR: Se han perdido o alterado abundancias."
    exit 1
fi

if [[ "$GLOBAL_UNIQUE" -ne "$UC_SEEDS" ]]; then
    echo "ERROR: El numero de secuencias globales y registros S no coincide."
    exit 1
fi

if [[ ! -s "$GLOBAL_UC" ]]; then
    echo "ERROR: El archivo UC esta vacio."
    exit 1
fi

# ------------------------------------------------------------
# 9. GENERAR RESUMEN FINAL
# ------------------------------------------------------------

{
    printf "Muestras\tLecturas_iniciales\tSecuencias_antes_global\tSecuencias_globales\tLecturas_representadas\tRegistros_S\tRegistros_H\tAbundancia_maxima\n"

    printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n" \
        "$EXPECTED_SAMPLES" \
        "$EXPECTED_READS" \
        "$CONCAT_UNIQUE" \
        "$GLOBAL_UNIQUE" \
        "$GLOBAL_READS" \
        "$UC_SEEDS" \
        "$UC_HITS" \
        "$MAX_ABUNDANCE"

} > "$SUMMARY_OUTPUT"

# ------------------------------------------------------------
# 10. RESULTADO FINAL
# ------------------------------------------------------------

echo
echo "======================================"
echo "Dereplicacion global completada."
echo "======================================"

echo "FASTA conjunto: $GLOBAL_INPUT"
echo "FASTA global:   $GLOBAL_FASTA"
echo "Archivo UC:     $GLOBAL_UC"
echo "Resumen:        $SUMMARY_OUTPUT"

echo
echo "Todas las comprobaciones se han superado."
echo "Las abundancias se han conservado correctamente."

