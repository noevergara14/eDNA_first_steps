# TFM: Análisis bioinformático de ADN ambiental (eDNA) – Marcador 12S

Este repositorio contiene los scripts y la documentación del flujo de trabajo (*pipeline*) bioinformático desarrollado para el análisis de metabarcoding de ADN ambiental (*environmental DNA*, eDNA), orientado a la caracterización de comunidades de peces mediante el marcador mitocondrial **12S rRNA**.

El proyecto incluye el procesamiento de 20 muestras ambientales (CG1–CG20) y un control negativo de PCR (BPCR5). El objetivo es obtener secuencias de calidad para su posterior agrupación, identificación taxonómica y análisis ecológico.

## 1. Estructura del repositorio

```text
eDNA_first_steps/
├── scripts/       # Scripts del pipeline y documentación auxiliar
├── raw/           # Datos originales de secuenciación (FASTQ)
├── results/       # Informes, estadísticas y resultados
└── README.md      # Documentación general del proyecto
```

- `scripts/`: scripts Bash y Python organizados por etapas, utilizados para automatizar el procesamiento bioinformático, la evaluación de calidad y la asignación taxonómica.
- `raw/`: archivos FASTQ originales comprimidos (`.fastq.gz`). Se mantienen localmente y están excluidos del control de versiones mediante `.gitignore`.
- `results/`: informes, estadísticas y tablas generadas durante el procesamiento. Los archivos FASTQ intermedios se excluyen del control de versiones para evitar almacenar grandes volúmenes de datos.
- `README.md`: descripción del proyecto, metodología y estado del pipeline.

## 2. Preparación del entorno ✅

Configuración del entorno de trabajo mediante Ubuntu en WSL2 y Miniforge/Conda.

Se creó el entorno `edna_env`, que incluye las herramientas utilizadas en el procesamiento:

- `cutadapt`: recorte de primers.
- `vsearch`: fusión, filtrado y posterior procesamiento de secuencias.
- `swarm`: agrupación de secuencias.
- `seqkit`: inspección y estadísticas de archivos FASTQ.
- `R`: análisis estadístico y ecológico.

Script asociado: `scripts/01_instalacion_y_entorno.sh`.

## 3. Exploración inicial de los datos ✅

Inspección de los archivos originales de secuenciación y evaluación inicial de su calidad.

Se realizaron las siguientes comprobaciones:

- Inspección de la estructura de los archivos FASTQ.
- Comprobación de la correspondencia entre las lecturas forward (R1) y reverse (R2).
- Identificación de los primers del marcador 12S.
- Obtención de estadísticas de número de lecturas, longitud, calidad y contenido GC mediante SeqKit.
- Evaluación inicial de la calidad de las lecturas antes del procesamiento.

Script asociado: `scripts/02_exploracion_datos_fastq.sh`.

## 4. Recorte de primers con Cutadapt ✅

Eliminación de los primers forward y reverse de las lecturas paired-end (R1 y R2) mediante adaptadores enlazados (*linked adapters*).

Se utilizó la opción `--discard-untrimmed` para descartar los pares de lecturas en los que no se detectó el esquema de primers esperado.

El procesamiento se realizó sobre las 20 muestras ambientales (CG1–CG20), generando informes individuales de Cutadapt y estadísticas posteriores con SeqKit.

Scripts asociados:

- `scripts/03A_recorte_primers.sh`: recorte de primers en CG1–CG20.
- `scripts/03B_estadisticas_cutadapt.sh`: recopilación de estadísticas de Cutadapt.

Resultados en `results/03_cutadapt/`.

## 5. Fusión y filtrado de secuencias con VSEARCH ✅

### 5.1. Fusión de lecturas (*merging*)

Las lecturas forward y reverse se fusionaron mediante VSEARCH cuando presentaban solapamiento suficiente.

Las lecturas que no pudieron fusionarse se conservaron por separado. También se generaron registros de procesamiento y tablas de errores esperados.

### 5.2. Evaluación de longitudes y criterios de filtrado

Se analizaron las distribuciones de longitud de las secuencias fusionadas y se evaluaron distintos criterios para establecer los umbrales de filtrado.

### 5.3. Filtrado de secuencias

Se aplicaron los siguientes criterios mediante VSEARCH:

| Parámetro | Criterio |
|---|---:|
| Longitud mínima | 50 bp |
| Longitud máxima | 100 bp |
| Errores esperados máximos | 0,1 |

El filtrado se realizó con `--fastq_filter`, `--fastq_minlen 50`, `--fastq_maxlen 100` y `--fastq_maxee 0.1`.

### 5.4. Scripts asociados

- `scripts/04A_fusion_lecturas.sh`: fusión de lecturas CG1–CG20.
- `scripts/04B_resumen_fusion.sh`: resumen de los resultados de fusión.
- `scripts/04C_analisis_longitudes.sh`: análisis de las longitudes.
- `scripts/04D_resumen_longitudes.sh`: resumen de las distribuciones de longitud.
- `scripts/04E_evaluar_filtros.sh`: evaluación de los criterios de filtrado.
- `scripts/04F_filtrado.sh`: filtrado de las secuencias fusionadas.
- `scripts/04G_resumen_filtrado.sh`: resumen de los resultados del filtrado.

Resultados y estadísticas en `results/04_vsearch/`.

## 6. Procesamiento del control negativo BPCR5

**Estado: procesamiento inicial completado; evaluación complementaria pendiente.**

BPCR5 corresponde a un control negativo de PCR, que en principio no debería contener ADN molde.

Se procesó de forma independiente respecto a las muestras ambientales, utilizando los mismos parámetros de Cutadapt y VSEARCH. Esta estrategia permite comparar los resultados sin introducir diferencias en los criterios bioinformáticos aplicados.

Scripts asociados:

- `scripts/BPCR5_03A_recorte_primers.sh`: recorte de primers.
- `scripts/BPCR5_04A_fusion_lecturas.sh`: fusión de lecturas.
- `scripts/BPCR5_04F_filtrado.sh`: filtrado de secuencias.

Los resultados se almacenan separadamente en `results/BPCR5/`.

Durante el procesamiento se observó que:

- Se obtuvieron 7.679 pares de lecturas tras el recorte de primers.
- Solo 13 secuencias pudieron fusionarse.
- Una única secuencia de 69 bp superó los criterios de filtrado (50–100 bp y EE ≤ 0,1).
- Esta secuencia presentó una coincidencia del 100 % con una región del ADN mitocondrial humano (*Homo sapiens*) mediante BLAST (69/69 bp).

Estos resultados son compatibles con la presencia de ADN humano en el control negativo, aunque no permiten determinar el origen ni el momento en que pudo producirse una posible contaminación.

La dereplicación, detección de quimeras y agrupamiento del control negativo no se han realizado como parte de las etapas posteriores aplicadas a las muestras ambientales. Se realizará una evaluación complementaria del resultado de BPCR5 y se tendrá en cuenta durante la interpretación de las asignaciones taxonómicas.

La interpretación detallada y la comparación cuantitativa entre BPCR5 y CG1–CG20 se encuentran en:

`results/comparacion_procesamiento_BPCR5.md`

## 7. Dereplicación de secuencias ✅

La dereplicación permite identificar secuencias idénticas y agruparlas, conservando la abundancia de lecturas que representa cada secuencia.

### 7.1. Dereplicación por muestra

Se realizó una dereplicación independiente para cada una de las 20 muestras ambientales mediante VSEARCH.

Se obtuvieron:

- 5.124.195 lecturas representadas.
- 38.704 secuencias únicas sumando las 20 muestras.
- 19.303 secuencias con abundancia 1 en su respectiva muestra (*singletons*).

Los *singletons* se conservaron en esta etapa para evaluar posteriormente su efecto sobre los resultados del agrupamiento.

### 7.2. Dereplicación global

Posteriormente, se realizó una dereplicación global de las secuencias de las 20 muestras, identificando secuencias idénticas entre muestras y conservando su abundancia total.

Resultados:

- 16.514 secuencias únicas globales.
- 5.124.195 lecturas representadas.
- Tamaño medio de los grupos de dereplicación: aproximadamente 310 lecturas.

Los archivos de salida incluyen las secuencias dereplicadas y los archivos de asignación UC, que permiten recuperar la correspondencia entre las secuencias originales y las secuencias globales.

Scripts asociados:

- `scripts/05A_dereplicacion_por_muestra.sh`: dereplicación por muestra.
- `scripts/05B_dereplicacion_global.sh`: dereplicación global.

Resultados en `results/05_dereplication/`.

## 8. Control de calidad y agrupamiento de secuencias ✅

### 8.1. Detección de quimeras

Se realizó una detección de quimeras *de novo* mediante UCHIME integrado en VSEARCH, utilizando como entrada las 16.514 secuencias únicas de la dereplicación global.

Resultados:

| Clasificación | Secuencias | Lecturas representadas |
|---|---:|---:|
| No quiméricas | 16.313 | 5.123.772 |
| Quiméricas | 189 | 409 |
| Borderline | 12 | 14 |
| **Total** | **16.514** | **5.124.195** |

Las 189 secuencias clasificadas como quiméricas se excluyeron del conjunto principal de análisis. Las 12 secuencias *borderline* se conservaron separadamente para evitar incorporarlas automáticamente al conjunto principal sin una evaluación adicional.

El conjunto principal utilizado para el agrupamiento estuvo formado por 16.313 secuencias no quiméricas, incluyendo los *singletons*.

VSEARCH indicó que algunas secuencias no generaron k-mers válidos para la selección de candidatos. Esta advertencia no implica que dichas secuencias sean quiméricas.

Resultados en `results/06_qc/chimeras/`.

### 8.2. Agrupamiento mediante SWARM y VSEARCH

Las secuencias no quiméricas se agruparon mediante dos aproximaciones:

- **SWARM (d = 1):** agrupamiento basado en diferencias locales entre secuencias, utilizando una distancia máxima de una diferencia nucleotídica por paso.
- **VSEARCH (97 % de identidad):** agrupamiento mediante un umbral de identidad del 97 %, utilizando `--iddef 2`.

Resultados del conjunto principal:

| Método | Secuencias de entrada | MOTUs obtenidos |
|---|---:|---:|
| SWARM (d = 1) | 16.313 | 485 |
| VSEARCH (97 %) | 16.313 | 4.279 |

Ambos métodos asignaron todas las secuencias de entrada y conservaron las 5.123.772 lecturas representadas.

El número de grupos obtenido difiere considerablemente entre ambos métodos debido a sus diferentes algoritmos y criterios de agrupamiento. Por tanto, los resultados no representan definiciones equivalentes de MOTU y se conservarán ambas aproximaciones para su comparación posterior.

### 8.3. Análisis de sensibilidad a la abundancia

Se evaluó el efecto de eliminar secuencias de baja abundancia antes del agrupamiento, utilizando dos umbrales adicionales:

- Abundancia global ≥ 2.
- Abundancia global ≥ 5.

Estos umbrales se aplicaron sobre las secuencias únicas globales no quiméricas, antes del agrupamiento.

| Conjunto | Secuencias | Lecturas representadas |
|---|---:|---:|
| Sin umbral adicional | 16.313 | 5.123.772 |
| Abundancia ≥ 2 | 8.550 | 5.116.009 |
| Abundancia ≥ 5 | 4.117 | 5.104.628 |

El filtrado por abundancia reduce considerablemente el número de secuencias únicas, pero elimina una proporción muy pequeña de las lecturas representadas.

Los resultados del agrupamiento bajo los diferentes escenarios fueron:

| Escenario | SWARM (d = 1) | VSEARCH (97 %) |
|---|---:|---:|
| Sin umbral adicional | 485 | 4.279 |
| Abundancia ≥ 2 | 243 | 1.705 |
| Abundancia ≥ 5 | 133 | 350 |

El conjunto sin umbral adicional se mantiene como referencia para el análisis principal. Los escenarios ≥ 2 y ≥ 5 se utilizarán como análisis de sensibilidad para evaluar cómo afecta la eliminación de secuencias de baja abundancia a la delimitación de MOTUs.

Scripts asociados:

- `scripts/06A_agrupamiento_SWARM_VSEARCH.sh`: agrupamiento del conjunto principal.
- `scripts/06B_filtrado_abundancia.sh`: filtrado por umbrales de abundancia.
- `scripts/06C_agrupamiento_umbral_abundancia.sh`: agrupamiento de los escenarios de sensibilidad.

Resultados en `results/06_qc/` y `results/07_clustering/`.

### 8.4. Construcción de matrices de abundancia por muestra

Se construyeron matrices de abundancia para los agrupamientos del conjunto principal, utilizando la información de asignación de los archivos UC y la abundancia de las secuencias originales de cada muestra.

Cada matriz contiene:

- Filas: MOTUs.
- Columnas: muestras ambientales (CG1–CG20).
- Valores: número de lecturas representadas por las secuencias asignadas a cada MOTU en cada muestra.

Se obtuvieron dos matrices independientes:

| Método | MOTUs | Muestras |
|---|---:|---:|
| SWARM (d = 1) | 485 | 20 |
| VSEARCH (97 %) | 4.279 | 20 |

Ambas matrices conservan un total de 5.123.772 lecturas y fueron validadas, comprobando que todas las filas contienen 21 columnas (identificador del MOTU y 20 muestras) y que los valores de abundancia son numéricos.

La distribución de lecturas entre muestras es desigual, por lo que las diferencias de profundidad de secuenciación deberán tenerse en cuenta en los análisis ecológicos posteriores.

Script asociado:

- `scripts/06D_tabla_abundancia_MOTUs.sh`: construcción y validación de las matrices de abundancia.

Matrices y resúmenes en `results/08_motu_tables/`.

## 9. Asignación taxonómica y comparación de bases de datos

**Estado: procesamiento bioinformático completado; interpretación ecológica pendiente.**

Se realizó la identificación taxonómica de los MOTUs obtenidos mediante SWARM y VSEARCH, utilizando dos aproximaciones basadas en BLAST:

### 9.1. Identificación mediante MiDORI2

Se utilizó la base de datos de referencia mitocondrial MiDORI2, orientada a la identificación de organismos mediante secuencias de ADN mitocondrial.

Se realizaron búsquedas independientes para los conjuntos de MOTUs obtenidos mediante SWARM y VSEARCH.

Posteriormente, se evaluaron las asignaciones taxonómicas considerando:

- Identidad y cobertura del alineamiento.
- Número de organismos y rutas taxonómicas diferentes entre los mejores hits.
- Consenso taxonómico.
- Nivel taxonómico alcanzado.
- Confianza de la asignación.

### 9.2. Identificación mediante NCBI

Se construyó una base de referencia a partir de secuencias de la región 12S disponibles en NCBI, recuperando los registros correspondientes y extrayendo las secuencias de interés.

Se realizaron búsquedas BLAST para los MOTUs de SWARM y VSEARCH y se evaluaron las asignaciones taxonómicas mediante criterios de identidad, cobertura, consenso y confianza.

### 9.3. Comparación entre MiDORI2 y NCBI

Se compararon las asignaciones obtenidas con ambas bases de datos para evaluar su concordancia y detectar posibles discrepancias taxonómicas.

La comparación se realizó independientemente para SWARM y VSEARCH, considerando:

- Coincidencias a nivel de especie, género y familia.
- Coincidencias en rangos taxonómicos superiores.
- Discordancias entre las asignaciones.
- Casos sin resolución taxonómica comparable.

La coincidencia entre bases de datos no constituye por sí misma una validación de la identificación, sino una medida de concordancia entre dos fuentes de referencia.

### 9.4. Resultados y scripts asociados

Scripts:

- `scripts/07A_blast_MiDORI.sh`: búsquedas BLAST contra MiDORI2 para SWARM y VSEARCH.
- `scripts/07B_clasificar_confianza_MiDORI.py`: evaluación de confianza de las asignaciones MiDORI2.
- `scripts/07C_nivel_taxonomico_resumen_MiDORI.py`: asignación de niveles taxonómicos y elaboración de resúmenes.
- `scripts/07D_extraer_12S_NCBI.py`: extracción de secuencias 12S de los registros GenBank.
- `scripts/07E_descargar_NCBI.py`: descarga de registros de NCBI.
- `scripts/07F_asignar_taxonomia_NCBI.py`: asignación taxonómica de los resultados BLAST contra NCBI.
- `scripts/07G_clasificar_resumir_NCBI.py`: evaluación de confianza y elaboración de resúmenes NCBI.
- `scripts/07H_comparar_NCBI_MiDORI.py`: comparación de las asignaciones obtenidas con ambas bases de datos.

Los principales resultados se encuentran en `results/09_taxonomy/`, incluyendo las tablas de clasificación de ambas bases de datos, las comparaciones detalladas y sus resúmenes.

La interpretación de las asignaciones, la revisión de posibles contaminaciones y la selección de los resultados taxonómicos que se utilizarán en los análisis ecológicos quedan pendientes de evaluación.

## 10. Reproducibilidad y organización del trabajo

Los scripts están organizados por etapas del pipeline y contienen comentarios sobre los comandos, parámetros y archivos de entrada y salida.

Se utilizan scripts Bash (`.sh`) y Python (`.py`) para automatizar el procesamiento, la evaluación de resultados y la asignación taxonómica.

Los scripts específicos del control negativo llevan el prefijo `BPCR5_` para diferenciarlos de los utilizados en las muestras ambientales.

El repositorio incluye los scripts, la documentación y una selección de resultados representativos de las distintas etapas del procesamiento.

Los datos originales de secuenciación, los FASTQ intermedios, las bases de datos de referencia, los índices BLAST y los archivos temporales se mantienen localmente y están excluidos del control de versiones para evitar almacenar grandes volúmenes de datos.

Para reproducir el análisis es necesario disponer de los datos originales en `raw/`, instalar las herramientas y dependencias correspondientes y obtener las bases de datos de referencia utilizadas.

Los cambios en los scripts y la documentación se gestionan mediante Git y se sincronizan con el repositorio remoto de GitHub.
