# TFM: Análisis bioinformático de ADN ambiental (eDNA) – Marcador 12S

Este repositorio contiene los scripts y la documentación del flujo de trabajo (*pipeline*) bioinformático para el análisis de metabarcoding de ADN ambiental (eDNA), enfocado a la identificación de comunidades de peces mediante el marcador mitocondrial **12S rRNA**.

## Estructura del repositorio

- `scripts/`: Scripts documentados para reproducir cada etapa del análisis.
- `raw/`: Carpeta local con los datos crudos de secuenciación (`.fastq.gz`). Excluida del control de versiones mediante `.gitignore`.
- `results/`: Resultados generados durante el procesamiento. Incluye informes y estadísticas, mientras que los archivos FASTQ procesados se excluyen del control de versiones.

## Etapas del proyecto

1. **Preparación del entorno (`scripts/01_instalacion_y_entorno.sh`)** ✅

   - Configuración de Ubuntu mediante WSL2 y del gestor de paquetes Miniforge/Conda.
   - Creación del entorno `edna_env` con las herramientas necesarias: `cutadapt`, `vsearch`, `swarm`, `seqkit` y `R`.

2. **Exploración inicial y control de calidad de los datos** ✅

   - Inspección de la estructura de las lecturas FASTQ y de las secuencias de primers.
   - Obtención y revisión de estadísticas de secuenciación y calidad con `seqkit`.
   - Revisión de la calidad de las lecturas antes de su procesamiento.

3. **Recorte de primers con Cutadapt** ✅

   - Eliminación de los primers de las lecturas paired-end (R1 y R2) mediante adaptadores enlazados (*linked adapters*).
   - Procesamiento de las 20 muestras, conservando únicamente los pares de lecturas que cumplen los requisitos de reconocimiento de ambos primers.
   - Generación de informes individuales de Cutadapt y estadísticas de longitud y calidad con SeqKit.
   - Resultados en `results/03_cutadapt/`.

4. **Fusión de lecturas y filtrado de secuencias con VSEARCH** ✅

   - Fusión de las lecturas paired-end (R1 y R2) mediante `vsearch`, conservando también las lecturas que no pudieron fusionarse.
   - Evaluación exploratoria de la distribución de longitudes y de distintos criterios de filtrado.
   - Filtrado de las secuencias fusionadas según su longitud (50–100 bp) y errores esperados (EE ≤ 0.1).
   - Generación de estadísticas e informes por muestra y resúmenes globales del proceso.
   - Resultados y estadísticas en `results/04_vsearch/`.

5. **Desreplicación, agrupación de secuencias y asignación taxonómica** ⏳

   - Desreplicación de las secuencias y agrupación en unidades taxonómicas moleculares (MOTUs) mediante herramientas como `vsearch` y `swarm`.
   - Asignación taxonómica frente a bases de datos de referencia del marcador 12S.
   - Evaluación y filtrado de posibles contaminaciones mediante los controles negativos (blancos).

6. **Análisis ecológico en R** ⏳

   - Análisis de biodiversidad y composición de las comunidades de peces.
   - Comparación de las comunidades entre muestras y zonas de estudio.
