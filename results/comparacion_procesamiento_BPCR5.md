# Comparación del procesamiento de las muestras ambientales y el control negativo BPCR5

## 1. Objetivo

Este documento resume y compara el procesamiento bioinformático de las 20 muestras ambientales (CG1–CG20) y del control negativo de PCR BPCR5, amplificadas con el marcador 12S.

El objetivo de incluir BPCR5 es evaluar qué productos de secuenciación aparecen en una muestra que, en principio, no debería contener ADN molde. Para que la comparación sea interpretable, BPCR5 se procesó por separado, pero aplicando los mismos parámetros bioinformáticos que a las muestras ambientales.

El control negativo se interpreta como una herramienta para detectar posibles señales de contaminación o productos inespecíficos. Su resultado no permite, por sí solo, determinar el origen ni el momento en que pudo producirse una contaminación.

## 2. Metodología de procesamiento

Las muestras ambientales CG1–CG20 y BPCR5 siguieron las mismas etapas:

1. **Recorte de cebadores con Cutadapt.** Se utilizaron los cebadores del marcador 12S mediante adaptadores enlazados (*linked adapters*) y la opción `--discard-untrimmed`, de modo que se descartaron los pares en los que no se detectó el esquema de cebadores esperado.
2. **Fusión de lecturas pareadas con VSEARCH.** Se combinaron las lecturas forward y reverse cuando presentaban solapamiento suficiente. Se conservaron también, por separado, las lecturas que no pudieron fusionarse.
3. **Filtrado de las secuencias fusionadas con VSEARCH.** Se aplicaron los mismos umbrales a todas las muestras:
   - Longitud mínima: 50 bp (`--fastq_minlen 50`).
   - Longitud máxima: 100 bp (`--fastq_maxlen 100`).
   - Máximo de errores esperados: 0,1 (`--fastq_maxee 0.1`).

Los resultados de BPCR5 se almacenaron en `results/BPCR5/`, separados de los resultados de CG1–CG20. Los archivos FASTQ intermedios no se incluyen en el repositorio; se conservan los informes y registros de procesamiento.

## 3. Resultados de las muestras ambientales (CG1–CG20)

Los totales siguientes se calcularon sumando los recuentos de las 20 muestras. Los porcentajes globales se calcularon a partir de esos totales, no como la media de los porcentajes individuales.

| Etapa | Secuencias de entrada | Conservadas | Descartadas | Retención |
|---|---:|---:|---:|---:|
| Cutadapt | 6.039.922 pares | 6.002.610 pares | 37.312 pares | 99,38 % |
| VSEARCH – merging | 6.002.610 pares | 5.606.265 pares fusionados | 396.345 pares no fusionados | 93,40 % |
| VSEARCH – filtering | 5.606.265 secuencias | 5.124.195 | 482.070 | 91,40 % |

En conjunto, se retuvieron 5.124.195 secuencias después de las tres etapas, equivalentes al **84,84 % de los 6.039.922 pares iniciales**. Este porcentaje expresa la retención global desde la entrada de Cutadapt hasta la salida del filtrado.

### Variabilidad entre muestras

La tasa de fusión varió entre muestras: desde el 83,9 % en CG2 hasta el 98,0 % en CG17. Por tanto, aunque la fusión fue elevada en el conjunto, existieron diferencias entre muestras.

El caso más llamativo durante el filtrado fue CG14: se conservaron 175.937 de las 422.200 secuencias fusionadas (41,67 %), mientras que se descartaron 246.263 (58,33 %). Su longitud media de fragmento tras el merging fue de 43,38 bp, inferior a la de las demás muestras, lo que ayuda a explicar que una proporción elevada no alcanzara el mínimo de 50 bp. Este patrón debe tenerse en cuenta al interpretar la profundidad de secuenciación y la posible representación de taxones en CG14.

## 4. Resultados del control negativo BPCR5

### 4.1. Cutadapt

BPCR5 comenzó con 7.767 pares de lecturas:

- 7.679 pares pasaron el recorte (98,87 %).
- 88 pares fueron descartados por no cumplir el criterio de detección de los adaptadores enlazados (1,13 %).

Aunque la proporción que pasó Cutadapt fue similar a la de las muestras ambientales, esto no implica que BPCR5 contuviera amplicones de longitud adecuada. La distribución de longitudes tras el recorte mostró que la mayoría de las lecturas eran extremadamente cortas: 5–7 bp. En particular, 6 bp fue la longitud dominante. Este patrón es compatible con productos muy cortos, como dímeros de cebadores, aunque la longitud por sí sola no identifica de forma concluyente su origen.

### 4.2. VSEARCH – merging

De los 7.679 pares que pasaron Cutadapt:

- 13 pares se fusionaron (0,17 %).
- 7.666 pares no se fusionaron (99,83 %).

El registro de VSEARCH indicó que la causa de no fusión fue `too few kmers found on same diagonal`. La longitud media de las lecturas de entrada era de aproximadamente 5,91 bp, lo que es coherente con la dificultad de encontrar solapamientos adecuados.

Las 13 secuencias fusionadas presentaron esta distribución:

| Longitud | Número de secuencias |
|---:|---:|
| 13 bp | 7 |
| 33 bp | 5 |
| 69 bp | 1 |
| **Total** | **13** |

### 4.3. VSEARCH – filtering

Aplicando los mismos parámetros que a las muestras ambientales (50–100 bp y máximo de 0,1 errores esperados), el resultado fue:

- 1 secuencia retenida.
- 12 secuencias descartadas por no alcanzar la longitud mínima de 50 bp.

La única secuencia retenida tenía 69 bp. Por tanto, el filtrado eliminó los productos de 13 y 33 bp, pero conservó la secuencia de 69 bp.

### 4.4. Identificación de la secuencia de 69 bp

La secuencia de 69 bp se comparó mediante BLAST y presentó una coincidencia con el genoma mitocondrial de *Homo sapiens* (accesión MF056127.1):

- Identidad: 100 % (69/69 nucleótidos).
- Cobertura del alineamiento: 69/69 nucleótidos.
- E-value: 5 × 10⁻²⁵.
- Gaps: 0.

Este resultado respalda la identificación de la secuencia como ADN mitocondrial humano. La secuencia aparece en el control negativo y supera los criterios de longitud y calidad aplicados al conjunto de muestras.

## 5. Comparación cuantitativa: CG1–CG20 frente a BPCR5

| Etapa | CG1–CG20 | BPCR5 |
|---|---:|---:|
| Pares iniciales | 6.039.922 | 7.767 |
| Tras Cutadapt | 6.002.610 (99,38 %) | 7.679 (98,87 %) |
| Tras merging | 5.606.265 (93,40 % de los pares de entrada a esta etapa) | 13 (0,17 %) |
| No fusionadas | 396.345 (6,60 %) | 7.666 (99,83 %) |
| Tras filtering | 5.124.195 (91,40 % de las fusionadas) | 1 (7,69 % de las fusionadas) |

La comparación muestra que el comportamiento de BPCR5 fue muy diferente al de las muestras ambientales, especialmente durante la fusión de lecturas. El porcentaje de pares que pasó Cutadapt fue parecido en ambos grupos, pero este paso solo detecta y recorta los cebadores; no garantiza que el fragmento restante tenga una longitud compatible con el amplicón esperado.

La diferencia se hizo evidente en el merging: el 93,40 % de los pares ambientales se fusionó, frente al 0,17 % de BPCR5. Además, la única secuencia de BPCR5 que superó el filtrado fue la secuencia de 69 bp identificada como ADN mitocondrial humano.

En términos del conjunto inicial, esa única secuencia representa 1 de 7.767 pares de BPCR5 (aproximadamente el 0,013 %). Este valor describe su frecuencia en el control procesado, pero no permite estimar directamente la cantidad de contaminación en las muestras ambientales.

## 6. Interpretación y limitaciones

### 6.1. Productos cortos en el control negativo

La distribución de longitudes de BPCR5, dominada por lecturas de 5–7 bp después del recorte y por productos fusionados de 13 y 33 bp, es compatible con la presencia predominante de productos muy cortos, potencialmente dímeros de cebadores u otros productos inespecíficos. Sin embargo, para confirmar su naturaleza sería necesaria una caracterización adicional; no debe asignarse un origen definitivo únicamente a partir de la longitud.

El filtro mínimo de 50 bp descartó estos productos cortos de forma consistente con el criterio aplicado a todas las muestras. La secuencia de 69 bp sí superó el filtro.

### 6.2. Detección de ADN humano

La coincidencia exacta de la secuencia de 69 bp con ADN mitocondrial humano es compatible con la presencia de ADN humano en el control negativo. Entre las posibles vías se encuentran la manipulación de las muestras, la preparación de la PCR, los reactivos o etapas posteriores de preparación de librerías y secuenciación. Los datos disponibles no permiten distinguir entre estas posibilidades ni localizar cuándo se produjo la entrada del ADN.

### 6.3. Cómo utilizar BPCR5 al interpretar los resultados ambientales

La detección de una secuencia en el control negativo debe considerarse al evaluar los resultados de metabarcoding, pero no implica que cualquier taxón detectado en BPCR5 deba eliminarse automáticamente de las muestras ambientales.

La evaluación posterior debería considerar, entre otros aspectos:

- La identidad taxonómica y la fiabilidad de la asignación.
- La abundancia relativa o número de lecturas del taxón en el control y en las muestras.
- La frecuencia de detección entre muestras y controles.
- La consistencia de la señal entre réplicas, si existen.
- La plausibilidad ecológica y la información disponible sobre posibles fuentes de contaminación.

En este caso, la secuencia humana debe registrarse como una señal detectada en el control negativo. Su presencia no demuestra por sí misma que exista contaminación humana en las muestras ambientales ni permite determinar su origen.

### 6.4. Limitaciones del análisis

- BPCR5 es un único control negativo; por tanto, no permite caracterizar por completo la variabilidad de la contaminación entre controles.
- La secuencia identificada tiene 69 bp. Aunque el alineamiento con el genoma mitocondrial humano es exacto, su longitud es corta y la interpretación se limita a esa región.
- Los productos de 13 y 33 bp no se identificaron taxonómicamente. Su longitud es insuficiente para una asignación fiable en este contexto.
- El umbral mínimo de 50 bp es un criterio operativo aplicado al conjunto de datos. No constituye por sí solo una validación biológica del rango de longitudes del marcador.
- Los datos de este procesamiento no permiten determinar el momento ni la fuente de una posible contaminación.

## 7. Archivos de resultados relevantes

### Muestras ambientales

- `results/04_vsearch/summary/merge_summary.tsv`
- `results/04_vsearch/summary/filter_summary.tsv`
- `results/04_vsearch/summary/seqkit_stats_filtered.txt`
- Informes individuales de Cutadapt en `results/03_cutadapt/`

### Control negativo BPCR5

- `results/BPCR5/03_cutadapt/BPCR5_cutadapt_report.txt`
- `results/BPCR5/04_vsearch/BPCR5_merge.log`
- `results/BPCR5/04_vsearch/BPCR5_filter_report.txt`

---

**Nota:** Los porcentajes globales de CG1–CG20 se calcularon a partir de la suma de los recuentos individuales. Los porcentajes de BPCR5 se calcularon respecto al número de secuencias de entrada en cada etapa. Los resultados corresponden al procesamiento descrito y no sustituyen la evaluación posterior de ASVs/MOTUs ni el análisis taxonómico y ecológico.
