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

- `scripts/`: scripts Bash documentados para reproducir las distintas etapas del procesamiento.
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

| Parámetro                 | Criterio |
| ------------------------- | -------- |
| Longitud mínima           | 50 bp    |
| Longitud máxima           | 100 bp   |
| Errores esperados máximos | 0,1      |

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

**Estado: procesamiento inicial completado**

BPCR5 corresponde a un control negativo de PCR, que en principio no debería contener ADN molde.

Se procesó de forma independiente respecto a las muestras ambientales, pero utilizando los mismos parámetros de Cutadapt y VSEARCH. Esta estrategia permite comparar los resultados sin introducir diferencias en los criterios bioinformáticos aplicados.

Scripts asociados:

- `scripts/BPCR5_03A_recorte_primers.sh`: recorte de primers.
- `scripts/BPCR5_04A_fusion_lecturas.sh`: fusión de lecturas.
- `scripts/BPCR5_04F_filtrado.sh`: filtrado de secuencias.

Los resultados se almacenan separadamente en `results/BPCR5/`.

Durante el procesamiento se observó que:

- La mayoría de las lecturas presentaban longitudes muy cortas después del recorte de primers.
- Solo 13 secuencias pudieron fusionarse.
- Una única secuencia de 69 bp superó los criterios de filtrado.
- Esta secuencia presentó una coincidencia del 100 % con una región del ADN mitocondrial humano (*Homo sapiens*) mediante BLAST.

Estos resultados son compatibles con la presencia de ADN humano en el control negativo, aunque no permiten determinar el origen ni el momento en que pudo producirse una posible contaminación.

La interpretación detallada y la comparación cuantitativa entre BPCR5 y CG1–CG20 se encuentran en:

`results/comparacion_procesamiento_BPCR5.md`

## 7. Resultados del procesamiento inicial

Los recuentos globales obtenidos para las 20 muestras ambientales fueron:

| Etapa               | Pares/secuencias conservados | Retención |
| ------------------- | ---------------------------: | --------: |
| Cutadapt            |                    6.002.610 |   99,38 % |
| VSEARCH – merging   |                    5.606.265 |   93,40 % |
| VSEARCH – filtering |                    5.124.195 |   91,40 % |

La retención global desde los pares iniciales hasta las secuencias filtradas fue del **84,84 %**.

Los porcentajes de cada etapa se calcularon respecto al número de entradas correspondiente a esa etapa. La retención global se calculó respecto al total de pares originales.

Los resultados completos y las estadísticas por muestra se conservan en los directorios de resultados correspondientes.

## 8. Próximas etapas del análisis

**Estado: pendiente**

### 8.1. Desreplicación y agrupación de secuencias

- Desreplicación de las secuencias filtradas.
- Agrupación de secuencias mediante herramientas como VSEARCH y SWARM.
- Obtención de unidades moleculares para los análisis posteriores.
- Evaluación de posibles quimeras y secuencias artefactuales, según el diseño definitivo del pipeline.

### 8.2. Asignación taxonómica

- Comparación de las secuencias obtenidas con bases de datos de referencia del marcador 12S.
- Identificación taxonómica de las secuencias.
- Evaluación de la fiabilidad de las asignaciones.

### 8.3. Evaluación de controles y posibles contaminaciones

- Comparación de los taxones detectados en BPCR5 con los identificados en las muestras ambientales.
- Evaluación de la abundancia y frecuencia de detección de posibles contaminantes.
- Consideración de los controles durante la interpretación de los resultados.

### 8.4. Análisis ecológico en R

- Análisis de riqueza y diversidad de las comunidades de peces.
- Comparación de la composición taxonómica entre muestras y zonas de estudio.
- Evaluación de posibles diferencias relacionadas con la protección marina y los cambios tróficos.

## 9. Reproducibilidad y organización del trabajo

Los scripts están organizados por etapas del pipeline y contienen comentarios sobre los comandos, parámetros y archivos de entrada y salida.

Los scripts específicos del control negativo llevan el prefijo `BPCR5_` para diferenciarlos de los utilizados en las muestras ambientales.

Los archivos originales y los FASTQ intermedios no se incluyen en el repositorio. Para reproducir el procesamiento es necesario disponer de los datos originales en `raw/` y del entorno de trabajo con las herramientas correspondientes.

Los cambios en los scripts y la documentación se gestionan mediante Git y se sincronizan con el repositorio remoto de GitHub.

