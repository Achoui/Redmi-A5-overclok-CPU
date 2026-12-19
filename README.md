# Redmi A5 overclock de CPU — Unisoc T7250 / serenity

> [!CAUTION]
> **RIESGO DE BRICK PERMANENTE:** este proyecto modifica el SML/bootchain y puede dejar el Redmi A5 sin arrancar, provocar bootloop, pérdida total de datos o daños por temperatura y voltaje. **No somos responsables** de bricks, pérdida de datos, daños en el dispositivo, pérdida de garantía ni cualquier otro resultado del uso de estas imágenes o scripts. Úsalo únicamente si entiendes el procedimiento de recuperación por BootROM y aceptas todos los riesgos.

Proyecto experimental de **overclock para Redmi A5 / POCO C71 (serenity)** con SoC Unisoc T7250. Esta página documenta el overclock de CPU Redmi A5, las imágenes SML y las pruebas realizadas.

Documentación técnica del proyecto, del método y del paquete de archivos.
Redactada en español, sin adornos.

## Descargas

Las imágenes listas para usar se publican como assets de la release **[OC_SERENITY_2210-1820](https://github.com/Achoui/Redmi-A5-overclok-CPU/releases/tag/OC_SERENITY-2210-1820)**:

- [`sml_magic2210_1820_serenity.img`](https://github.com/Achoui/Redmi-A5-overclok-CPU/releases/download/OC_SERENITY-2210-1820/sml_magic2210_1820_serenity.img): BIG 2210 MHz y LITTLE 1820 MHz.
- [`sml_magic2210_serenity_big_only.img`](https://github.com/Achoui/Redmi-A5-overclok-CPU/releases/download/OC_SERENITY-2210-1820/sml_magic2210_serenity_big_only.img): solo BIG 2210 MHz; LITTLE permanece de fábrica.

Comprueba el SHA-256 antes de flashear:

```text
79c794b9b8c94442294bd1d8f745c27e533dffd70e0b91725b6cb4ea7e51b8de  sml_magic2210_1820_serenity.img
7e48ff27cefe84d28d937e299e9deac2220042223a681a9cd3031899597628e2  sml_magic2210_serenity_big_only.img
```

## Ficha del proyecto

| Campo | Valor |
|---|---|
| Dispositivo | Redmi A5 / POCO C71 "serenity" |
| SoC | Unisoc UMS9230E (T7250), 2 x Cortex-A75 + 6 x Cortex-A55 |
| Sistema | GSI Evolution X, Android 13, Magisk |
| Bootloader | Desbloqueado |
| Resultado | BIG 768-2210 MHz y LITTLE 614-1820 MHz reales |
| Verificación | `time_in_state`, tablas del SML y pruebas de carga |
| Fecha | 18 de diciembre de 2026 |
| Autor | Adam |

## 1. Resultado

| Cluster | Frecuencia original | Frecuencia actual | Tabla |
|---|---|---|---|
| BIG (2 x A75) | 768-1820 MHz | 768-2210 MHz | 10 OPP; 2210 MHz a 1040 mV |
| LITTLE (6 x A55) | 614-1612 MHz | 614-1820 MHz | 10 OPP; 1820 MHz a 965,625 mV |

Datos verificados:

- `scaling_available_frequencies` termina en 2210000 y 1820000.
- `time_in_state` acumula tiempo real en los OPP máximos.
- Prueba de ocho nucleos al 100 por ciento durante veinte segundos:
  2210/1820 sostenidos, temperatura estabilizada en torno a 57-59 grados.
- La protección termica del kernel permanece activa.

## 2. Fundamento técnico

### 2.1 El SML y las tablas DVFS

Las tablas de frecuencia no están en el DTB. Las sirve el SML (BL31) a traves
de llamadas SMC, y el driver del kernel `sprd-cpufreq-v2` las solicita con
`table_update` y `pair_get`.

### 2.2 Tabla de selección y descriptores

El SML elige la tabla mediante una tabla de selección situada en la direccion
virtual `0x16ea8`. Cada entrada tiene dieciseis bytes: una clave de 32 bits y
un puntero a un descriptor.

La clave se compone así:

```
clave = (version << 24) | (cluster << 20) | (bin << 16) | (temp & 0xffff)
```

En este dispositivo:

| Cluster | Clave activa | Descriptor original | Tabla original |
|---|---|---|---|
| BIG | 0x0211feee | 0x19598 | 768-1820 MHz |
| LITTLE | 0x0101feee | 0x18470 | 614-1612 MHz |

Cada descriptor ocupa 0x50 bytes y contiene la tabla de pares frecuencia y
voltaje, además de los blobs de configuración de PLL y regulador. Por ese
motivo no basta con modificar las filas de frecuencia: es necesario redirigir
el descriptor completo a una variante de fabrica coherente.

### 2.3 Descriptores utilizados

| Cluster | Descriptor original | Descriptor nuevo | Contenido |
|---|---|---|---|
| BIG | 0x19598 | 0x18450 | 768-2210 MHz, 10 OPP, máximo 1040 mV |
| LITTLE | 0x18470 | 0x19c60 | 614-1820 MHz, 10 OPP, máximo 965,625 mV |

Las tablas de 65 grados no se modifican: el SML conserva su protección
termica original.

### 2.4 Parche magic64

El SML esta firmado y el SPL verifica la firma. Editar el payload provoca
bootloop. La herramienta magic64 aplica un parche posterior a la verificación:
el payload firmado no se modifica, se añade un stub y un bloque `patch_data`
que se aplica en memoria antes de saltar al punto de entrada real.

La direccion de carga del SML es `0xB0000000`, correspondiente a la region
reservada `sml-mem@b0000000`. Es una direccion alineada a pagina, requisito
del stub.

Se aplican ocho escrituras de 32 bits, cuatro por descriptor:

- el campo `r_addend` de las relocaciones que apuntan al descriptor original;
- el puntero ya relocalizado en tiempo de ejecución.

De este modo el parche funciona tanto si la relocalización ocurre antes como
después del stub.

| Descriptor | Addends | Punteros |
|---|---|---|
| 0x19598 a 0x18450 | 0x1ead0, 0x1f0a0 | 0x17020, 0x17400 |
| 0x18470 a 0x19c60 | 0x1e8d8, 0x1f088 | 0x16ed0, 0x173f0 |

La direccion en tiempo de ejecución es `0xB0000000 + (offset de archivo - 0x200)`.

### 2.5 Imagen final

- Archivo: `sml_magic2210_1820_serenity.img` (1 MiB).
- md5: `a5425154a9b348b90384fd1965ff6573`.
- sha256: `79c794b9b8c94442294bd1d8f745c27e533dffd70e0b91725b6cb4ea7e51b8de`.
- Generación reproducible con `build_sml_magic.py`.

## 3. Perfiles de rendimiento

El sistema aplica topes de frecuencia por software. El servicio incluido los
mantiene en el máximo permitido por la tabla, sin forzar un consumo continuo
innecesario.

### 3.1 Servicio principal: `99-sml-oc-2210.sh`

Perfil inteligente, activo por defecto:

| Situación | CPU | GPU | uclamp |
|---|---|---|---|
| En juego | schedutil con techo 2210/1820 | performance a 1100 MHz | 1024 |
| Fuera de juego | schedutil, mínimo 614/768 | ondemand, 384-1100 MHz | normal |

Incluye ajustes de memoria virtual, cpusets, prioridad de la interfaz y una
guarda que libera memoria de aplicaciones en segundo plano cuando queda menos
de 350 MB disponible. No modifica la frecuencia de refresco.

Los juegos se detectan por el paquete en primer plano. Se pueden añadir más en
`/data/adb/game_pkgs.txt`, uno por linea.

### 3.2 Alternativa: `98-max-perf.sh`

Perfil fijo de máximo rendimiento: governor performance, mínimo igual al
máximo y GPU a 1100 MHz de forma permanente. Aumenta el consumo y la
temperatura. No debe usarse a la vez que el servicio principal.

### 3.3 Límites del sistema

El driver expone varios límites por policy: `bcl_max_freq`, `thermald_max_freq`,
`user_max_freq`, `high_level_freq_max`, `ipa_min_freq` y `scaling_max_freq`.
El servicio los devuelve periodicamente al valor máximo de la tabla.

### 3.4 Refresco

La pantalla permanece a 120 Hz. Ningun script del paquete modifica el
refresco.

## 4. Instalación

Requisitos: bootloader desbloqueado, root con Magisk, adb y una copia del SML
original. Se recomienda tener probado el metodo de recuperacion por BootROM.

### 4.1 Flashear el SML

```sh
adb push sml_magic2210_1820_serenity.img /data/local/tmp/sml_magic.img
adb push flash_magic.sh /data/local/tmp/flash_magic.sh
adb shell "su -c 'sh /data/local/tmp/flash_magic.sh'"
adb reboot
```

El script escribe en `sml_a` y `sml_b`, sincroniza y comprueba el md5 de ambas
particiones. El valor esperado es `a5425154a9b348b90384fd1965ff6573`.

### 4.2 Instalar el servicio

```sh
adb push 99-sml-oc-2210.sh /data/local/tmp/99-sml-oc-2210.sh
adb shell "su -c 'mkdir -p /data/adb/service.d && cp /data/local/tmp/99-sml-oc-2210.sh /data/adb/service.d/ && chmod 755 /data/adb/service.d/99-sml-oc-2210.sh'"
adb reboot
```

### 4.3 Verificar

```sh
adb shell "su -c 'cat /sys/devices/system/cpu/cpufreq/policy6/scaling_available_frequencies'"
adb shell "su -c 'cat /sys/devices/system/cpu/cpufreq/policy0/scaling_available_frequencies'"
adb shell "su -c 'cat /sys/kernel/debug/sprd-cpufreq-v2/cluster1/dvfs_table'"
adb shell "su -c 'cat /sys/devices/system/cpu/cpufreq/policy6/stats/time_in_state'"
```

Debe terminar en 2210000 y 1820000, y `time_in_state` debe acumular tiempo en
esos OPP.

### 4.4 Volver atras

1. Desactivar el servicio: `touch /data/adb/sml_oc_2210.disabled` y reiniciar.
2. Restaurar el SML:

```sh
adb push sml-pristine.bin /data/local/tmp/sml-pristine.bin
adb push flash_stock.sh /data/local/tmp/flash_stock.sh
adb shell "su -c 'sh /data/local/tmp/flash_stock.sh'"
```

3. Recuperacion por BootROM: ver el procedimiento habitual de rescate del
   dispositivo.

## 5. Verificación realizada

| Prueba | Resultado |
|---|---|
| Tabla BIG | 10 OPP; última entrada 2210000 Hz a 1040000 uV |
| Tabla LITTLE | 10 OPP; última entrada 1820000 Hz a 965625 uV |
| Límites | policy6 max 2210000; policy0 max 1820000 |
| Ocho nucleos, 20 s | 2210/1820 sostenidos; 55-59 grados; cooling en estado 0 |
| Uso real | 37,8 s a 2210 y 17,6 s a 1820 acumulados en las pruebas |

La salida completa está en `SALIDA_VERIFICACION.txt`.

## 6. Riesgos y notas

- Es un overclock real. Las tablas son de fabrica, pero el dispositivo no está
  certificado para funcionar de forma permanente en esos valores.
- El consumo y la temperatura aumentan. El throttling del kernel sigue activo
  y recorta si el SoC se calienta en exceso.
- Con bateria por debajo del 15 por ciento el servicio no fuerza los topes.
- Si el firmware o el SML original son distintos, deben generarse imágenes
  propias con `build_sml_magic.py`.
- La GPU y el `vendor_boot` no se modifican en este paquete.
- Los avisos `Call trace` que aparecen en dmesg pertenecen al flash de camara
  y al panel, no al DVFS.
- Desbloquear el bootloader y usar root anula la garantia.

## 7. Estructura del paquete

Todos los archivos están sueltos en la raiz del ZIP. Los scripts historicos y
las utilidades secundarias se agrupan en un único archivo interno para no
superar los límites de subida de algunas plataformas.

```
OC_SERENITY_2210-1820.zip
  README.md
  HASHES.txt
  imagenes SML (4)
  servicio (2)
  generacion y flasheo (5)
  pruebas y diagnostico (16)
  analisis del SML y del DTB (14)
  modulos .ko (5)
  magic64 y toolchain (20)
  extras_historicos_y_toolchain.zip (108 archivos)
```

## 8. Inventario de archivos

### 8.1 Archivos sueltos

| Archivo | Descripción |
|---|---|
| `98-max-perf.sh` | Alternativa de rendimiento fijo: performance, min=max y GPU a 1100 de forma permanente. No usar junto al servicio 99. |
| `99-sml-oc-2210.sh` | Servicio principal. Perfil inteligente: techo 2210/1820 y schedutil; en juego GPU a 1100 y uclamp al máximo. Incluye VM, cpusets, renice y guarda de memoria. No modifica el refresco. |
| `FALLIDA_sml_a_OC_2210_inplace.img` | Intento inicial de parche in-place. Provoco bootloop. Se conserva como referencia de lo que no debe hacerse. |
| `README.md` | Este documento. |
| `SALIDA_VERIFICACION.txt` | Salidas reales de las pruebas: tablas, frecuencias, time_in_state y tests de carga. |
| `aarch64-linux-android-as.exe` | Ensamblador ARM64 usado por magic64. |
| `aarch64-linux-android-ld.exe` | Enlazador ARM64 usado por magic64. |
| `aarch64-linux-android-objcopy.exe` | objcopy ARM64 usado por magic64. |
| `apply_smart.sh` | Instala y arranca el perfil inteligente. |
| `apu_dvfs_dump.txt` | Volcado de propiedades del DTB relacionadas con DVFS. |
| `arm-linux-androideabi-as.exe` | Ensamblador ARM32 usado por magic32. |
| `arm-linux-androideabi-ld.exe` | Enlazador ARM32 usado por magic32. |
| `arm-linux-androideabi-objcopy.exe` | objcopy ARM32 usado por magic32. |
| `bsp_sign_fxxker.c` | Metodo de pre-verificación para SML/TOS/uboot. |
| `bsp_sign_fxxker_for_uboot.c` | Variante para uboot del metodo de pre-verificación. |
| `build_magic_sml_v3.py` | Generador utilizado durante el desarrollo para BIG y LITTLE. |
| `build_sml_magic.py` | Generador reproducible de la imagen final. Verifica el payload, localiza la tabla de relocaciones y escribe los ocho parches. |
| `build_sml_magic_v2_referencia.py` | Versión anterior del generador, solo BIG 2210. |
| `capturar.sh` | Captura por adb del estado completo de verificación. |
| `check_state.sh` | Estado resumido de CPU, GPU, refresco, memoria y servicios. |
| `check_warn.sh` | Revisión de avisos del kernel y estado de los servicios. |
| `cpumaxfreq.ko` | Módulo informativo de /proc/cpumaxfreq. |
| `debug_threads.sh` | Depuracion del parseo de /proc. |
| `diag_game.sh` | Diagnóstico del juego: capas, renderer, GPU y memoria. |
| `diag_game2.sh` | Diagnóstico del juego: uso de CPU, FPS y GPU. |
| `diag_game3.sh` | Diagnóstico del renderer y librerias del juego. |
| `diag_lag.sh` | Diagnóstico general de lag. |
| `diag_lag2.sh` | Diagnóstico de memoria, zram, VM, refresco y carga. |
| `difftool.c` | Herramienta que compara imágenes y genera patch_data. |
| `dtb_stock_serenity.dtb` | DTB original extraido del vendor_boot. |
| `dump_fdt_tree.py` | Volcado del arbol FDT de un DTB. |
| `estado_cpu.sh` | Estado de ambas policies: governor, límites, frecuencias, temperaturas y cooling. |
| `extras_historicos_y_toolchain.zip` | Archivo del paquete. |
| `fdt_edit.py` | Editor FDT para el DTB del vendor_boot. |
| `find_smc_ids.py` | Localiza los identificadores SMC en sprd_sip_svc.ko. |
| `flash_magic.sh` | Escribe la imagen en sml_a y sml_b mediante dd, sincroniza y comprueba md5. |
| `flash_stock.sh` | Restaura el SML original en sml_a y sml_b mediante dd. |
| `game_threads.sh` | Hilos del juego, consumo y nucleo asignado. |
| `hash-internal.h` | Cabecera interna de hash de mincrypt. |
| `input.txt` | Ensamblador de entrada del ejemplo. |
| `kill_diag.sh` | Detiene diagnósticos pesados y muestra el estado básico. |
| `linker.lds` | Script de enlazado del stub. |
| `magic.bin` | Stub ensamblado de ejemplo. |
| `magic.elf` | ELF intermedio del stub de ejemplo. |
| `magic.o` | Objeto intermedio del stub de ejemplo. |
| `magic32.cpp` | Código fuente de magic32. |
| `magic32.exe` | Herramienta magic32 para Windows. |
| `magic64.cpp` | Código fuente de magic64. |
| `magic64.exe` | Herramienta magic64 para Windows. |
| `parse_cpu_dvfs.py` | Extrae y lista las tablas DVFS del SML. |
| `patched.bin` | Resultado de magic64 sobre el SML original, con patch_data vacio. |
| `patcher.c` | Metodo de pre-verificación con postrom. |
| `probe_dvfs.sh` | Diagnóstico de nodos DVFS, cpufreq y tablas del SML. |
| `proof_cpu.sh` | Demuestra que la CPU permanece en el OPP máximo durante el juego. |
| `ref-sprd-cpufreq-v2-driver.c` | Código de referencia del driver sprd-cpufreq-v2. |
| `restore_120.sh` | Fija y verifica el refresco a 120 Hz. |
| `sha256.h` | Implementacion SHA-256 de mincrypt. |
| `sml-pristine.bin` | SML original de fabrica (1 MiB). Necesario para volver atras. |
| `sml_dump_range.py` | Desensambla un rango del SML con capstone. |
| `sml_dvfs_disasm.txt` | Desensamblado de la zona DVFS del SML. |
| `sml_find_struct_access.py` | Busca accesos a campos de estructura en el SML. |
| `sml_find_table_refs.py` | Localiza referencias a tablas de pares frecuencia/voltaje. |
| `sml_full_disasm.txt` | Desensamblado completo del SML original (ARM64). |
| `sml_magic2210_1820_serenity.img` | Imagen final: BIG 2210 MHz y LITTLE 1820 MHz. md5 a5425154a9b348b90384fd1965ff6573. |
| `sml_magic2210_serenity_big_only.img` | Variante con solo BIG 2210 MHz; el cluster pequeño queda de fabrica. md5 292a07048501f87442cdcc76ffcc7766. |
| `sml_scan_offsets.py` | Escanea offsets y constantes del SML. |
| `spl_full_disasm.txt` | Desensamblado del SPL (chipram). |
| `sprd-cpufreq-v2.ko` | Driver del movil: límites y llamadas SIP. |
| `sprd_freq_limit.ko` | Módulo de límites bcl y thermald. |
| `sprd_sip_svc.ko` | Módulo SIP/SMC del movil. |
| `sprdsec_header.h` | Estructuras de la cabecera de imagen firmada. |
| `start_98.sh` | Arranca el servicio 98 y verifica el estado. |
| `test_carga.sh` | Prueba de carga ligera con muestreo de frecuencias. |
| `test_lag_fix.sh` | Prueba de lag con cambio temporal a 60 Hz; el refresco se restauro después. |
| `test_limites.sh` | Prueba de la cadena de límites bajo carga. |
| `test_max_8cores.sh` | Prueba de ocho nucleos al 100 por ciento durante veinte segundos. |
| `test_siempre_max.sh` | Prueba de treinta segundos en reposo con min=max. |
| `unisoc_multi_control.ko` | Módulo de límites user y high level. |

### 8.2 Contenido de `extras_historicos_y_toolchain.zip`

| Archivo | Descripción |
|---|---|
| `boost_find.sh` | Pruebas de rendimiento (historico). |
| `build_cpu_pll_dtb.py` | Experimento (historico). |
| `build_gpu_1100_max.py` | Etapa GPU (historico). |
| `build_gpu_1200.py` | Etapa GPU (historico). |
| `build_gpu_1200_gpll.py` | Etapa GPU (historico). |
| `build_gpu_1200_hold.py` | Etapa GPU (historico). |
| `build_gpu_1200min.py` | Etapa GPU (historico). |
| `build_gpu_1300.py` | Etapa GPU (historico). |
| `build_gpu_1300b.py` | Etapa GPU (historico). |
| `build_gpu_improve.py` | Etapa GPU (historico). |
| `build_magic_2200.py` | Experimento (historico). |
| `build_magic_sml.py` | Experimento (historico). |
| `catch_drop.sh` | Pruebas de rendimiento (historico). |
| `cleanup_lf.sh` | Variante LF de un script (historico). |
| `cpu_2210_test_lf.sh` | Diagnóstico o prueba de CPU. |
| `cpu_bcl_test_lf.sh` | Diagnóstico o prueba de CPU. |
| `cpu_cap2_lf.sh` | Diagnóstico o prueba de CPU. |
| `cpu_cap_check_lf.sh` | Diagnóstico o prueba de CPU. |
| `cpu_cfg_search_lf.sh` | Diagnóstico o prueba de CPU. |
| `cpu_cpumaxfreq_lf.sh` | Diagnóstico o prueba de CPU. |
| `cpu_find_limit_lf.sh` | Diagnóstico o prueba de CPU. |
| `cpu_find_mod_lf.sh` | Diagnóstico o prueba de CPU. |
| `cpu_find_writer_lf.sh` | Diagnóstico o prueba de CPU. |
| `cpu_get_thermal_conf_lf.sh` | Diagnóstico o prueba de CPU. |
| `cpu_limits_dir_lf.sh` | Diagnóstico o prueba de CPU. |
| `cpu_limits_lf.sh` | Diagnóstico o prueba de CPU. |
| `cpu_module_lf.sh` | Diagnóstico o prueba de CPU. |
| `cpu_oc_test_lf.sh` | Diagnóstico o prueba de CPU. |
| `cpu_poll_lf.sh` | Diagnóstico o prueba de CPU. |
| `cpu_proc_check_lf.sh` | Diagnóstico o prueba de CPU. |
| `cpu_revert_timing_lf.sh` | Diagnóstico o prueba de CPU. |
| `cpu_strace_lf.sh` | Diagnóstico o prueba de CPU. |
| `cpu_stress_lf.sh` | Diagnóstico o prueba de CPU. |
| `cpu_table_poll_lf.sh` | Diagnóstico o prueba de CPU. |
| `cpu_top_lf.sh` | Diagnóstico o prueba de CPU. |
| `cpu_verify_lf.sh` | Diagnóstico o prueba de CPU. |
| `dcdcgpu_set.sh` | Etapa GPU (historico). |
| `decompress_ramdisk.py` | Analisis del SML/DTB o utilidades. |
| `disasm_ko_func.py` | Analisis del SML/DTB o utilidades. |
| `dump_bootchain.sh` | Flasheo o copia de seguridad. |
| `dump_cpu_nodes.py` | Analisis del SML/DTB o utilidades. |
| `dump_gpu_opp.py` | Analisis del SML/DTB o utilidades. |
| `dump_node_props.py` | Analisis del SML/DTB o utilidades. |
| `dump_strings.py` | Analisis del SML/DTB o utilidades. |
| `extract_cpio_file.py` | Analisis del SML/DTB o utilidades. |
| `extract_vendor_ramdisk.py` | Analisis del SML/DTB o utilidades. |
| `find_freq_props.py` | Utilidad del proyecto. |
| `flash_sml.sh` | Flasheo o copia de seguridad. |
| `flash_sml_magic2210c_lf.sh` | Flasheo o copia de seguridad. |
| `flash_spl.sh` | Flasheo o copia de seguridad. |
| `force_gpu.sh` | Script del proyecto. |
| `game_mode.sh` | Pruebas de rendimiento (historico). |
| `game_mode2.sh` | Pruebas de rendimiento (historico). |
| `game_mode3.sh` | Pruebas de rendimiento (historico). |
| `game_perf.sh` | Pruebas de rendimiento (historico). |
| `gamemode_boost.sh` | Pruebas de rendimiento (historico). |
| `gpu_1200_b.sh` | Etapa GPU (historico). |
| `gpu_1200_test.sh` | Etapa GPU (historico). |
| `gpu_1200mv.sh` | Etapa GPU (historico). |
| `gpu_boost_probe.sh` | Etapa GPU (historico). |
| `gpu_boost_prop.sh` | Etapa GPU (historico). |
| `gpu_boot_boost.sh` | Etapa GPU (historico). |
| `gpu_boot_prop_only.sh` | Etapa GPU (historico). |
| `gpu_cap.sh` | Etapa GPU (historico). |
| `gpu_check.sh` | Etapa GPU (historico). |
| `gpu_diag.sh` | Etapa GPU (historico). |
| `gpu_fix.sh` | Etapa GPU (historico). |
| `gpu_force1200.sh` | Etapa GPU (historico). |
| `gpu_force1200b.sh` | Etapa GPU (historico). |
| `gpu_gov.sh` | Etapa GPU (historico). |
| `gpu_hold_check.sh` | Etapa GPU (historico). |
| `gpu_monitor.sh` | Etapa GPU (historico). |
| `gpu_perf_measure.sh` | Etapa GPU (historico). |
| `gpu_revert.sh` | Etapa GPU (historico). |
| `gpu_revert_defaults.sh` | Etapa GPU (historico). |
| `gpu_tune_magisk.sh` | Etapa GPU (historico). |
| `gpu_userspace.sh` | Etapa GPU (historico). |
| `gpu_volt.sh` | Etapa GPU (historico). |
| `gpu_volt_check.sh` | Etapa GPU (historico). |
| `gpu_volt_service.sh` | Etapa GPU (historico). |
| `gpu_volt_set.sh` | Etapa GPU (historico). |
| `gpu_voltprobe.sh` | Etapa GPU (historico). |
| `gpuclk_probe.sh` | Etapa GPU (historico). |
| `hint_probe.sh` | Pruebas de rendimiento (historico). |
| `in_game_mon.sh` | Pruebas de rendimiento (historico). |
| `inspect_ko.py` | Analisis del SML/DTB o utilidades. |
| `kbase_cmd.sh` | Etapa GPU (historico). |
| `kbase_measure.sh` | Etapa GPU (historico). |
| `kbase_tune.sh` | Etapa GPU (historico). |
| `ko_reloc_detail.py` | Analisis del SML/DTB o utilidades. |
| `ko_relocs.py` | Analisis del SML/DTB o utilidades. |
| `lag_monitor.sh` | Pruebas de rendimiento (historico). |
| `lift_cap.sh` | Pruebas de rendimiento (historico). |
| `live_probe.sh` | Pruebas de rendimiento (historico). |
| `make_sml_big2210.py` | Experimento (historico). |
| `make_sml_od.py` | Experimento (historico). |
| `make_vbmeta_flags2.py` | Experimento (historico). |
| `mali_actual.sh` | Etapa GPU (historico). |
| `mali_freq.sh` | Etapa GPU (historico). |
| `patch_spl_bypass.py` | Experimento (historico). |
| `perfmode.sh` | Pruebas de rendimiento (historico). |
| `pin1100.sh` | Etapa GPU (historico). |
| `power_boost.sh` | Pruebas de rendimiento (historico). |
| `powerhint.sh` | Pruebas de rendimiento (historico). |
| `scene_freq.sh` | Pruebas de rendimiento (historico). |
| `scene_probe.sh` | Pruebas de rendimiento (historico). |
| `sprdreg_probe.sh` | Script del proyecto. |
| `vddgpu_probe.sh` | Etapa GPU (historico). |

## 9. Referencias

- TomKing062/unisoc_chipram_signcheck_exploit: framework magic64 y metodos de
  bypass de verificación.
- ErrorLinux-cpu-gpu-overclocking-experience: informe previo sobre este mismo
  dispositivo.
- XTENSEI/android_unisoc_tuner: nodos y técnicas de ajuste para UMS9230.
- DiegoPtit/unisoc_tools: herramientas de ingenieria inversa para UMS9230.
- nethgraves/Unisoc_UBL: desbloqueo de bootloader.
- iscle/subut: claves de vbmeta (no aplicables al SML).
- TheGammaSqueeze/UnisocBypass: ideas de overclock y undervolt en UMS512.
- Mainline-Redmi-A5-serenity y ums9230-mainline/linux: referencias de DTS y
  drivers.

## 10. Aviso

> [!CAUTION]
> **NO FLASHEES SI NO ACEPTAS EL RIESGO:** proyecto experimental de overclock Redmi A5. El uso de estas imágenes y scripts es responsabilidad exclusiva del usuario. Puede producir un **brick**, bootloop, sobrecalentamiento, corrupción de datos o pérdida de garantía. **Los autores no somos responsables de ningún daño o pérdida.** Mantén una copia del SML original y prueba el método de recuperación por BootROM antes de realizar cambios.
