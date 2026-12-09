#!/bin/bash
# ==============================================================================
# CHULETA DE COMANDOS BÁSICOS DE LINUX (UBUNTU) PARA EL TFM
# Nota: Guía de consulta y práctica. No es un script automático.
# ==============================================================================

# --- 1. ORIENTACIÓN Y LISTADO ---
pwd                 # Muestra la ruta de la carpeta actual
ls                  # Lista archivos y carpetas visibles
ls -la              # Lista todo, incluidos archivos ocultos y permisos
ls -lh              # Lista archivos con tamaños legibles (KB, MB, GB)
ls -lh scripts/     # Lista el contenido de una carpeta concreta
cd ~/tfm_edna       # Ir directamente a la carpeta principal del TFM

# --- 2. NAVEGACIÓN ENTRE CARPETAS ---
cd scripts          # Entrar en la carpeta scripts
cd ..               # Retroceder un nivel (carpeta superior)
cd ~                # Ir a la carpeta personal (/home/usuario)
cd -                # Volver a la carpeta anterior
cd ~/tfm_edna/raw   # Ir directamente a la carpeta raw

# --- 3. CREACIÓN Y GESTIÓN DE CARPETAS Y ARCHIVOS ---
mkdir prueba        # Crear una carpeta llamada prueba
mkdir -p raw        # Crear raw si no existe; no da error si ya existe
cp a.txt b.txt      # Copiar un archivo con otro nombre
mv b.txt c.txt      # Renombrar o mover un archivo
rm c.txt            # Borrar un archivo (¡Cuidado! No hay papelera)
rmdir prueba        # Borrar una carpeta vacía

# --- 4. COPIAR Y COMPROBAR DATOS ---
cp -av origen/. destino/
# Copiar todo el contenido de origen a destino.
# -a conserva atributos y estructura; -v muestra lo que se copia.
# El punto después de origen/ incluye también elementos ocultos.

du -sh raw/
# Muestra el tamaño total de la carpeta raw en formato legible.

ls -lh raw/
# Muestra los archivos de raw y sus tamaños.

# --- 5. INSPECCIÓN DE ARCHIVOS ---
head -n 8 archivo.fastq    # Muestra las primeras 8 líneas
tail -n 8 archivo.fastq    # Muestra las últimas 8 líneas
less archivo.txt           # Leer un archivo página a página (salir con q)
clear                      # Limpiar la pantalla (también Ctrl + L)
nano archivo.txt           # Abrir o editar un archivo de texto

# --- 6. INTERFAZ VISUAL CON WINDOWS ---
explorer.exe .
# Abre el Explorador de Windows en la carpeta actual de Ubuntu.
