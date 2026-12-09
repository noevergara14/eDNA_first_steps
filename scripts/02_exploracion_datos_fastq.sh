#!/bin/bash
# ==============================================================================
# ETAPA 2. EXPLORACIÓN INICIAL DE DATOS FASTQ
# TFM: Análisis bioinformático de eDNA - Marcador 12S
# Nota: Documento de consulta y práctica. No es un script automático.
# ==============================================================================

# --- 1. COMPROBAR LOS ARCHIVOS FASTQ ---
ls -lh raw/
# Lista los archivos FASTQ y muestra sus tamaños en formato legible.

du -sh raw/
# Muestra el tamaño total ocupado por la carpeta raw/.

# --- 2. CONTAR READS QUE EMPIEZAN POR LOS PRIMERS ---
# Cada registro FASTQ contiene 4 líneas:
# 1. Identificador de la lectura (@...)
# 2. Secuencia nucleotídica
# 3. Separador (+)
# 4. Calidad de cada base
#
# zcat: lee archivos comprimidos .gz sin descomprimirlos manualmente.
# |: envía la salida del primer comando al siguiente.
# grep: busca patrones en el texto.
# -c: cuenta las líneas coincidentes.
# ^: indica que el patrón debe aparecer al principio de la línea.

# Primer forward en R1:
zcat raw/CG1-12S_S1_L001_R1_001.fastq.gz | grep -c '^ACACCGCCCGTCACTCT'

# Primer reverse en R2:
zcat raw/CG1-12S_S1_L001_R2_001.fastq.gz | grep -c '^CTTCCGGTACACTTACCATG'

# IMPORTANTE:
# Estos comandos cuentan las secuencias que empiezan exactamente por
# el primer indicado. No cuentan necesariamente todas las lecturas
# que contienen el primer en cualquier posición.

# --- 3. ESTADÍSTICAS GENERALES CON SEQKIT ---
seqkit stats raw/*.fastq.gz
# Resume los archivos FASTQ:
# - num_seqs: número de lecturas.
# - sum_len: suma de las longitudes de todas las lecturas.
# - min_len / max_len: longitud mínima y máxima.
# - avg_len: longitud media.
# - Q1 / Q2 / Q3: cuartiles de longitud.

# --- 4. COMPROBAR LA CORRESPONDENCIA ENTRE R1 Y R2 ---
# En una secuenciación paired-end, cada fragmento se lee desde dos extremos:
# R1 (Read 1) y R2 (Read 2).
# Por tanto, los archivos de una misma muestra deberían contener
# el mismo número de lecturas emparejadas.
#
# Comparar num_seqs de los archivos R1 y R2 de cada muestra.
# Si los números no coinciden, investigar antes de continuar.
