# OC REAL de CPU en Redmi A5 "serenity" (Unisoc T7250): **2210 MHz big / 1820 MHz little**

**Autor del proyecto / dueño del móvil:** Adam
**Asistencia:** agente de IA (DeepSeek/OpenCode) durante las sesiones
**Fecha de consecución:** 18 de diciembre de 2026
**Dispositivo:** Redmi A5 / POCO C71 `serenity` — Unisoc UMS9230E (T7250), 2× Cortex-A75 + 6× Cortex-A55
**Software:** GSI Evolution X, Magisk (root), bootloader desbloqueado
**Resultado:** tablas DVFS reales de fábrica "od" activadas en el SML:
**BIG 768…2210 MHz @ 1040 mV** y **LITTLE 614…1820 MHz @ 965.625 mV**,
verificadas con `time_in_state` (tiempo real en cada OPP).

---

## 0. Cuánto tiempo costó

- Primer documento de trabajo (guía de OC que sirvió de punto de partida): **21/11/2026**.
- Conseguido y verificado: **18/12/2026**.
- **≈ 4 semanas de trabajo intensivo** (casi un mes), con **decenas de flasheos,
  varios bootloops y revividas por BootROM**, y cientos de comandos de análisis.
- La parte que más costó no fue el "overclock" en sí, sino **entender quién
  manda**: el DTB no tiene tablas, el SML (BL31) las sirve por SMC, el SPL
  verifica la firma, y encima el sistema baja los topes por software.

---

## 1. Qué se consiguió (resumen para vagos)

| Clúster | Stock | Ahora | Tabla usada |
|---|---|---|---|
| BIG (2× A75, `policy6`) | 768…1820 MHz | 768…**2210** MHz | 10 OPP, 2210 @ 1040 mV |
| LITTLE (6× A55, `policy0`) | 614…1612 MHz | 614…**1820** MHz | 10 OPP, 1820 @ 965.625 mV |

- `scaling_available_frequencies` termina en `2210000` y `1820000`.
- `time_in_state` demuestra uso real: **37,8 s a 2210** y **17,6 s a 1820**
  acumulados durante las pruebas.
- Test de **8 núcleos al 100% durante 20 s**: se mantienen **2210/1820**,
  temperatura estabilizada en **~57-59 °C**, y el cooling del kernel ni tuvo
  que entrar (estado 0). El throttling térmico sigue disponible como red.
- **Modo por defecto: SIEMPRE AL TOPE** (`performance` + `min=max`): el big
  queda clavado en 2210 y el little en 1820 también en reposo (verificado
  30 s con `cur_freq` constante). Se puede volver a bajar en reposo con
  `GOV=schedutil PIN=0`.
- El móvil **arranca sin bootloop** y la GPU sigue en stock (900).

---

## 2. Contenido del ZIP

**Todo va SUELTO en la raiz del ZIP (sin subcarpetas) y son 64 archivos**
(para que cualquier web/chat con limite de 100 archivos lo acepte).

Los 64 archivos esenciales van sueltos y el resto (108 scripts historicos,
pruebas de la etapa GPU, utilidades de analisis, etc.) van juntos dentro de
`extras_historicos_y_toolchain.zip` (un solo archivo; se extrae en la misma carpeta si se necesita).

| Grupo (suelto en la raiz) | Archivos |
|---|---|
| Documentacion | `README.md` (guia + ANEXO A + ANEXO B) y `HASHES.txt` |
| Imagenes SML | `sml-pristine.bin`, `sml_magic2210_1820_serenity.img`, `sml_magic2210_serenity_big_only.img`, `FALLIDA_sml_a_OC_2210_inplace.img` |
| Servicio | `99-sml-oc-2210.sh` |
| Generacion/flasheo | `build_sml_magic.py`, `build_sml_magic_v2_referencia.py`, `build_magic_sml_v3.py`, `flash_magic.sh`, `flash_stock.sh` |
| Tests/diagnostico | `probe_dvfs.sh`, `estado_cpu.sh`, `test_carga.sh`, `test_limites.sh`, `test_max_8cores.sh`, `test_siempre_max.sh`, `check_warn.sh`, `capturar.sh`, `SALIDA_VERIFICACION.txt` |
| Analisis SML/DTB | `sml_dump_range.py`, `sml_find_struct_access.py`, `sml_scan_offsets.py`, `sml_find_table_refs.py`, `parse_cpu_dvfs.py`, `find_smc_ids.py`, `fdt_edit.py`, `dump_fdt_tree.py`, `sml_full_disasm.txt`, `sml_dvfs_disasm.txt`, `spl_full_disasm.txt`, `apu_dvfs_dump.txt`, `dtb_stock_serenity.dtb`, `ref-sprd-cpufreq-v2-driver.c` |
| Modulos .ko | `sprd-cpufreq-v2.ko`, `sprd_sip_svc.ko`, `cpumaxfreq.ko`, `sprd_freq_limit.ko`, `unisoc_multi_control.ko` |
| magic64 (TomKing062) | `magic64.exe`, `magic32.exe`, `magic64.cpp`, `magic32.cpp`, `difftool.c`, toolchain `aarch64-*/arm-*`, `patched.bin`, `magic.bin/elf/o`, `input.txt`, `linker.lds`, `bsp_sign_fxxker*.c`, `patcher.c`, `sprdsec_header.h`, `sha256.h`, `hash-internal.h` |
| Extras | `extras_historicos_y_toolchain.zip` (contiene los 108 archivos restantes; ver ANEXO A.2) |

> `magic64.exe` necesita la toolchain `aarch64-*/arm-*` en su misma carpeta:
> si extraes el ZIP en una carpeta, ya esta; si usas el zip interno, extraelo
> junto a `magic64.exe`.
> Nota: `sml_serenity.bin` (copia del autor de magic64) es identico byte a
> byte a `sml-pristine.bin`, por eso no se duplica.

## 3. Historia: los intentos que NO funcionaron (y por qué)

1. **Tablas en el DTB (método Infinix/T606):** en el Redmi A5 el DTB **no
   contiene ni una tabla de frecuencias**. El nodo `apcpu-dvfs` solo trae el
   "fontanero" (topdvfsctrl, DCDC_CPU, umbrales de temperatura). Meter tablas
   en el DTB no hace nada.
2. **Parche in-place de las tablas del SML (la guía original):** cambiar 40
   entradas `(freq,volt)` de las tablas "capped" dejando intactos los blobs de
   configuración del descriptor → **bootloop**. Motivo: cada descriptor de
   fábrica está diseñado como un conjunto coherente (tabla OPP + configs de
   PLL/DCDC). Cambiar solo la tabla rompe esa coherencia.
3. **Vía PLL (`mpll1` desde el DTB):** experimental, sin efecto real; el SML
   reconfigura el PLL al aplicar su tabla.
4. **SMC de bin/version (tablas ocultas):** en este SML los SMC `0x609`
   (bin_set) y `0x60a` (version_set) son **stubs que no hacen nada**; no se
   puede forzar la variante "od" por SMC.
5. **Firma:** editar el payload del SML rompe la firma RSA que verifica el
   SPL. De aquí la necesidad de **magic64 (post-verificación)**.

---

## 4. Cómo funciona el SML por dentro (lo que se descubrió)

### 4.1 Formato

- Empieza por `DHTB` (header de 0x200 B): en `0x08` SHA-256 del payload.
- Payload BL31 en `0x200…0x20440` (código + datos + tabla de relocaciones).
- En `0x20440` el footer `SIMGHDR` (payload/cert/priv offsets) y la clave
  pública OEM en `0x204ac`. El payload está firmado con RSA-2048 (Key B).

### 4.2 ABI SMC del DVFS (0x82000600…0x60c)

El driver `sprd-cpufreq-v2` llama por SIP:

| ID | Función | Nota |
|---|---|---|
| `0x601` | `dvfs_enable(cluster)` | |
| `0x602` | `table_update(cluster, temp, &n)` | elige tabla |
| `0x603` | `step_set` | **stub** (no-op) |
| `0x604` | `margin_set` | **stub** (no-op) |
| `0x605` | `freq_set(cluster, idx)` | |
| `0x606` | `freq_get(cluster)` | |
| `0x607` | `pair_get(cluster, i, &freq, &volt)` | |
| `0x608` | `pmic_set` | |
| `0x609` | `bin_set` | **stub** (no-op) |
| `0x60a` | `version_set` | **stub** (no-op) |
| `0x60b` | `dvfs_init(flag)` | |
| `0x60c` | `dvfs_debug_init` | |

### 4.3 Tabla de selección de tablas (virtual `0x16ea8`)

64 entradas de 16 bytes: `u32 key; u32 pad; u64 descriptor_ptr` (con
`R_AARCH64_RELATIVE`). La clave se construye así:

```
key = (version & 0xf) << 24 | (cluster & 0xf) << 20 | (bin & 0xf) << 16 | (temp & 0xffff)
```

- `version` y `bin` los rellena el SML al arrancar desde su "device ops"
  (no se pueden cambiar por SMC: 0x609/0x60a son stubs).
- `temp` es el umbral del DTB: `-274` (0xFEEE, "frío") y `65` °C
  (`sprd,temp-threshold = 0x41`).

Claves activas en este móvil:

| Clúster | key | descriptor | tabla |
|---|---|---|---|
| BIG | `0x0211feee` (ver2, cl1, bin1, −274 °C) | `0x19598` | 768…1820 @750…870 |
| LITTLE | `0x0101feee` (ver1, cl0, bin1, −274 °C) | `0x18470` | 614…1612 |

### 4.4 Descriptor de tabla (0x50 bytes)

```
+0x00 u64 ptr  tabla (freq u32 kHz, volt u32 µV)   +0x08 count
+0x10 u64 ptr  blob config 7 B/entrada (per-cluster) +0x18 count
+0x20 u64 ptr  blob config 5 B/entrada (dominio 0)   +0x28 count
+0x30 u64 ptr  blob config 5 B/entrada (dominio 1)   +0x38 count
+0x40 u64 ptr  blob config 5 B/entrada (dominio 2)   +0x48 count
```

El driver kernel pide `table_update` + `pair_get`, y el SML además escribe
los blobs de configuración (PLL/DCDC) al aplicar la tabla. **Por eso hay que
cambiar el descriptor completo, no solo las filas de frecuencias.**

### 4.5 Descriptores "od" de fábrica elegidos

| Uso | Descriptor viejo | Descriptor nuevo | Contenido |
|---|---|---|---|
| BIG | `0x19598` (1820) | `0x18450` (ver4/bin1) | 768…2210 @1040, 10 OPP |
| LITTLE | `0x18470` (1612) | `0x19c60` (ver4/bin1) | 614…1820 @965.625, 10 OPP |

`bin1` es el binning de este chip (eFuse), así que se eligió la variante
`bin1` de fábrica, no la `bin0`. Las tablas de **65 °C quedan stock**: si el
SML cambia por temperatura, baja a 1820/1612 (protección).

---

## 5. magic64: parche post-verificación (clave del éxito)

Herramienta: `magic64` de **TomKing062/unisoc_chipram_signcheck_exploit**.

### 5.1 Por qué funciona sin romper la firma

- El **payload firmado no se toca**. magic64 añade un salto de 0x10 B al
  principio y un stub después del payload.
- El SPL verifica la firma RSA del payload original → **pasa**.
- Después salta al stub, que:
  1. copia el payload 0x10 bytes atrás (a la dirección de link),
  2. aplica `patch_data` (`addr u32, nwords u32, words…`),
  3. salta al entry real del SML.

### 5.2 Dirección de carga: `0xB0000000`

- El DTB reserva `reserved-memory/sml-mem@b0000000` (0xB0000000, 0x40000).
- Se comprobó la convención con U-Boot (`VA = base + (file − 0x200)`, payload
  en la base).
- Por tanto **L0 = 0xB0000000** (alineado a página, requisito del stub).
  El valor `0x65008200` de un intento anterior era incorrecto.

### 5.3 Los 8 parches (4 por clúster)

Para cada descriptor se parchea **dos veces** (por si la relocalización ocurre
antes o después del stub):

- **a)** el `r_addend` de las relocaciones `R_AARCH64_RELATIVE` que apuntan al
  descriptor viejo → offset del nuevo;
- **b)** el puntero ya relocalizado (`L0 + r_offset`) → `L0 + offset_nuevo`.

| Viejo | Nuevo | addend (file) | puntero (r_offset) |
|---|---|---|---|
| `0x19598` | `0x18450` | `0x1ead0`, `0x1f0a0` | `0x17020`, `0x17400` |
| `0x18470` | `0x19c60` | `0x1e8d8`, `0x1f088` | `0x16ed0`, `0x173f0` |

Dirección runtime = `L0 + (file − 0x200)`.

### 5.4 Imagen final

- `sml_magic2210_1820_serenity.img` (1 MiB; se recorta el padding
  cero final para que quepa en la partición de 1 MiB).
- md5 `a5425154a9b348b90384fd1965ff6573`
- sha256 `79c794b9b8c94442294bd1d8f745c27e533dffd70e0b91725b6cb4ea7e51b8de`

Reproducible con `build_sml_magic.py` (usa
`.../bin/patched.bin`, que ya está generado a partir del SML stock).

---

## 6. Límites software del sistema (por qué hace falta el servicio)

Aunque el SML ofrezca 2210/1820, el sistema deja los topes en los valores
stock (1820/1612). La cadena de límites del kernel usa estos nodos por policy:

```
bcl_max_freq        límite por corriente de batería (sprd_bcl)
thermald_max_freq   límite del thermal daemon
user_max_freq       límite de usuario (unisoc_multi_control)
high_level_freq_max control de alto nivel (unisoc_multi_control)
ipa_min_freq        gobernador IPA (¡era el que recortaba en carga!)
scaling_max_freq    tope efectivo de cpufreq
```

El servicio `99-sml-oc-2210.sh` (instalado en
`/data/adb/service.d/99-sml-oc-2210.sh`). **Modo por defecto: SIEMPRE AL
MÁXIMO** (`GOV=performance`, `PIN=1`):

- espera `sys.boot_completed`, pone `performance` y cada 5 s devuelve todos
  esos nodos al `cpuinfo_max_freq` de cada policy (2210/1820);
- **`PIN=1` fija también `scaling_min_freq = scaling_max_freq`**, así el big
  queda clavado en **2210** y el little en **1820 también en reposo**
  (comprobado: 30 s con `cur_freq` constante);
- con batería < 15 % no fuerza (deja actuar a BCL);
- **no toca cooling devices ni trip points**: la protección térmica del
  kernel sigue mandando por `freq_qos` (si el SoC se calienta de más, recorta
  por encima de esto).

Desactivar: `touch /data/adb/sml_oc_2210.disabled` + reiniciar.
Para que vuelva a bajar en reposo: poner `GOV=schedutil` y `PIN=0` en el
script (y reiniciar el servicio o el móvil).

---

## 7. Cómo aplicarlo en otro móvil igual (paso a paso)

> Para un `serenity` con el **mismo firmware** (SML stock md5
> `96b6e236c98e94ee4628b13fb1a742ec`). Si tu SML stock es distinto, NO uses
> estas imágenes tal cual: genera la tuya con `build_sml_magic.py` partiendo
> de TU `sml-pristine.bin` y TU `patched.bin` (magic64 sobre tu SML).

### 7.1 Requisitos

- Bootloader desbloqueado, root (Magisk), `adb` y `su`.
- **Backup del SML stock** (incluido) y **REVIVIR por BootROM** probado
  (`REVIVIR.bat` / `spd_dump`). Sin esto, no empieces.
- Móvil con batería > 30 %.

### 7.2 Flashear el SML

```sh
adb push sml_magic2210_1820_serenity.img /data/local/tmp/sml_magic.img
adb push flash_magic.sh /data/local/tmp/flash_magic.sh
adb shell "su -c 'sh /data/local/tmp/flash_magic.sh'"
adb reboot
```

El script escribe en `sml_a` (`/dev/block/by-name/sml_a`) y `sml_b`, hace
`sync` y verifica el md5 de ambas particiones. Debe quedar
`a5425154a9b348b90384fd1965ff6573`.

### 7.3 Instalar el servicio

```sh
adb push 99-sml-oc-2210.sh /data/local/tmp/99-sml-oc-2210.sh
adb shell "su -c 'mkdir -p /data/adb/service.d && cp /data/local/tmp/99-sml-oc-2210.sh /data/adb/service.d/ && chmod 755 /data/adb/service.d/99-sml-oc-2210.sh'"
adb reboot
```

### 7.4 Verificar

```sh
adb shell "su -c 'cat /sys/devices/system/cpu/cpufreq/policy6/scaling_available_frequencies'"
adb shell "su -c 'cat /sys/devices/system/cpu/cpufreq/policy0/scaling_available_frequencies'"
adb shell "su -c 'cat /sys/kernel/debug/sprd-cpufreq-v2/cluster1/dvfs_table'"
adb shell "su -c 'cat /sys/devices/system/cpu/cpufreq/policy6/stats/time_in_state'"
```

Debe terminar en `2210000` / `1820000` y `time_in_state` debe acumular ticks
en esos OPPs. Captura completa en `SALIDA_VERIFICACION.txt`.

### 7.5 Rollback

1. Servicio: `touch /data/adb/sml_oc_2210.disabled` + reiniciar.
2. SML stock:
   ```sh
   adb push sml-pristine.bin /data/local/tmp/sml-pristine.bin
   adb push flash_stock.sh /data/local/tmp/flash_stock.sh
   adb shell "su -c 'sh /data/local/tmp/flash_stock.sh'"
   ```
3. BootROM: `REVIVIR.bat` / `spd_dump` (ver `ANEXO B (revivir por BootROM)`).

---

## 8. Verificación real (resumen)

- Tabla big: 10 OPP, última `2210000000 Hz @ 1040000 µV`.
- Tabla little: 10 OPP, última `1820000000 Hz @ 965625 µV`.
- `policy6/scaling_max_freq = 2210000`, `policy0/scaling_max_freq = 1820000`.
- Test 8 núcleos 20 s: `p0=1820000 p6=2210000` todo el tiempo, soc 55-59 °C,
  `cool6=0`.
- `time_in_state`: 2210 → 37.858 ticks; 1820 (little) → 17.613 ticks.

Salida completa: `SALIDA_VERIFICACION.txt`.

---

## 9. Riesgos y notas (leer)

- **Overclock real**: 2210 @ 1040 mV y 1820 @ 965.625 mV son tablas de
  fábrica "od" del propio SoC, pero el móvil no está certificado para
  funcionar siempre ahí. Calienta y consume más. Usar bajo tu
  responsabilidad.
- **Throttling**: bajo cargas muy sostenidas la temperatura sube y el kernel
  recorta (cooling devices). Es correcto y deseable.
- **Batería**: con batería < 15 % el servicio no fuerza los topes.
- **Firma/verificación**: el método no toca el payload firmado. Aun así, si
  tu firmware es distinto, genera tu propia imagen (sección 7).
- **GPU**: sigue en stock (900 MHz). El `vendor_boot` está en stock; no
  hace falta tocarlo para este OC.
- **Avisos en dmesg**: los `Call trace` que aparecen son del flash de cámara
  (`flash_ic_c3z_ocp8135b`) y del panel (`sprd_drm`), no del DVFS.
- **Garantía**: desbloquear bootloader/root ya la anula. Este proyecto es
  experimental.

---

## 10. Herramientas incluidas (inventario)

| Archivo | Para qué |
|---|---|
| `build_sml_magic.py` | Genera la imagen magic64 (big+little o `--big-only`) a partir del SML stock y `patched.bin`. |
| `magic64.exe` | Aplica el framework post-verificación al SML (payload intacto). |
| `patched.bin` | Resultado de magic64 sobre el SML stock de este móvil (patch_data vacío). |
| `flash_magic.sh` / `flash_stock.sh` | Flasheo/rollback por `dd` en `sml_a`+`sml_b` con verificación md5. |
| `99-sml-oc-2210.sh` | Watchdog Magisk de topes máximos (schedutil, guarda de batería). |
| `sml_dump_range.py` | Desensambla un rango virtual del SML (capstone). |
| `sml_find_struct_access.py` | Busca accesos a campos de struct (para RE del DVFS). |
| `sml_scan_offsets.py` | Escanea offsets/constantes del SML. |
| `sml_find_table_refs.py` | Busca referencias a tablas de pares (freq,volt). |
| `parse_cpu_dvfs.py` | Parsea/lista las tablas DVFS del SML. |
| `find_smc_ids.py` | Localiza los IDs SMC en `sprd_sip_svc.ko`. |
| `fdt_edit.py`, `dump_fdt_tree.py` | Leer/editar/volcar el DTB del `vendor_boot`. |
| `probe_dvfs.sh`, `estado_cpu.sh` | Diagnóstico de nodos DVFS/cpufreq. |
| `test_carga.sh`, `test_limites.sh`, `test_max_8cores.sh` | Pruebas de carga y de la cadena de límites. |
| `check_warn.sh` | Revisa WARNs de dmesg y estado del servicio. |
| `capturar.sh` | Captura todo el estado de verificación por adb. |

---

## 11. GitHub investigados y qué aportó cada uno

| Repo | Aporte |
|---|---|
| **TomKing062/unisoc_chipram_signcheck_exploit** | **La clave**: bypass de verificación de chipram/SPL. Incluye `magic64` (Patch-Post-Verification) usado para parchear el SML sin romper la firma; `bsp_sign_fxxker` para pre-verificación. |
| **ErrorLinux-cpu-gpu-overclocking-experience** | Informe `CPU_OC_REPORT.md` sobre este mismo Redmi A5/POCO C71: estructura del SML, tablas ocultas, ideas de bin/version y `dvfs_set`. Punto de partida del análisis. |
| **XTENSEI/android_unisoc_tuner** | Módulo tuner para UMS9230/T7250 (Mali-G57): nodos de GPU/devfreq y enfoque de "cap watchdog"; referencia de nodos. |
| **DiegoPtit/unisoc_tools** | Toolkit de RE para T606/UMS9230, exploits CVE-2022-38694, FDL1/BootROM; documentación útil de la cadena. |
| **nethgraves/Unisoc_UBL** | Scripts de desbloqueo de bootloader Unisoc. |
| **iscle/subut** | Claves/`default_key.js` y `rsa4096_vbmeta.pem` (vbmeta, no SML). Se comprobó que **no** sirven para la Key B del SML. |
| **TomKing062/unisoc_bootrom** | Referenciado para BootROM (el repo daba 404 al consultarlo). |
| **TheGammaSqueeze/UnisocBypass** | Ideas de OC/UV en UMS512 (DTB-based); no aplicable directamente aquí. |
| **Mainline-Redmi-A5-serenity** | DTS/prebuilts del dispositivo; referencia de nodos y particiones. |
| **ums9230-mainline/linux** | Kernel mainline UMS9230; referencia de drivers. |

> Los repos no se incluyen completos (peso); sí el fragmento esencial
> (``) y las referencias para clonarlos. Ver
> `ANEXO B (repos y referencias)`.

---

## 12. Hashes

Ver `HASHES.txt` (sha256 de todos los archivos del ZIP). Los importantes:

```
sml-pristine.bin (stock)                md5 96b6e236c98e94ee4628b13fb1a742ec
sml_magic2210_1820_serenity.img         md5 a5425154a9b348b90384fd1965ff6573
                                        sha256 79c794b9b8c94442294bd1d8f745c27e533dffd70e0b91725b6cb4ea7e51b8de
sml_magic2210_serenity_big_only.img     md5 292a07048501f87442cdcc76ffcc7766
```

---

## 13. FAQ

**¿Por qué 2210 y no más?** Es el OPP máximo de fábrica que existe en el SML
para este SoC (tablas "od"). Más allá habría que generar PLL/voltajes fuera
de especificación.

**¿Por qué little 1820 y no 1612?** También existe la tabla od de fábrica
(614…1820 @965.625 mV, bin1).

**¿Se puede volver atrás?** Sí: servicio desactivado + SML stock + REVIVIR.

**¿Por qué no se cambió el payload del SML?** Porque va firmado y el SPL lo
verifica; magic64 parchea en RAM tras la verificación.

**¿Por qué no se tocó el 65 °C?** Para conservar la protección térmica del
SML. El kernel además protege por su cuenta.

---

*Proyecto de Adam — 18/12/2026. Compartido para que otra gente con el mismo
móvil pueda reproducirlo. Si te sirve, cita el repo de TomKing062 (magic64)
y este README.*

---

---

---

## ANEXO A — INVENTARIO COMPLETO DE ARCHIVOS

### A.1 — Archivos sueltos en la raiz (63 + HASHES.txt)

| Archivo | Que es |
|---|---|
| `99-sml-oc-2210.sh` | Servicio Magisk: mantiene los topes al maximo (performance + min=max, watchdog 5 s, bateria <15%). |
| `FALLIDA_sml_a_OC_2210_inplace.img` | Intento fallido in-place de la guia original (bootloop). Documentacion de lo que NO hacer. |
| `README.md` | Este documento: guia completa + inventario + documentos originales fusionados. |
| `SALIDA_VERIFICACION.txt` | Salidas reales: tablas, freqs, time_in_state, test 8 nucleos y test siempre al maximo. |
| `aarch64-linux-android-as.exe` | Ensamblador ARM64 (NDK) que usa magic64.exe. |
| `aarch64-linux-android-ld.exe` | Enlazador ARM64 (NDK) que usa magic64.exe. |
| `aarch64-linux-android-objcopy.exe` | objcopy ARM64 (NDK) que usa magic64.exe. |
| `apu_dvfs_dump.txt` | Volcado de propiedades DTB de DVFS/OPP/freq. |
| `arm-linux-androideabi-as.exe` | Ensamblador ARM32 (NDK) que usa magic32.exe. |
| `arm-linux-androideabi-ld.exe` | Enlazador ARM32 (NDK) que usa magic32.exe. |
| `arm-linux-androideabi-objcopy.exe` | objcopy ARM32 (NDK) que usa magic32.exe. |
| `bsp_sign_fxxker.c` | Metodo pre-verificacion (parchea la verificacion de SML/TOS/uboot). No usado. |
| `bsp_sign_fxxker_for_uboot.c` | Variante para uboot del metodo pre-verificacion. |
| `build_magic_sml_v3.py` | Generador v3 (BIG 2210 + LITTLE 1820): el que produjo la imagen flasheada. |
| `build_sml_magic.py` | Generador reproducible de la imagen magic64 (big+little / --big-only). Verificado: mismo md5. |
| `build_sml_magic_v2_referencia.py` | Version original del generador (solo big). |
| `capturar.sh` | Captura por adb todo el estado de verificacion. |
| `check_warn.sh` | Revisa servicio, WARNs de dmesg y tainted. |
| `cpumaxfreq.ko` | Modulo de /proc/cpumaxfreq (informativo). |
| `difftool.c` | Fuente de difftool: compara firmware modificado vs magic y genera patch_data. |
| `dtb_stock_serenity.dtb` | DTB stock extraido del vendor_boot. |
| `dump_fdt_tree.py` | Vuelca el arbol FDT de un DTB. |
| `estado_cpu.sh` | Estado compacto de ambas policies (governor, min/max/cur, limites, temps). |
| `fdt_edit.py` | Editor FDT minimo para el DTB del vendor_boot. |
| `find_smc_ids.py` | Localiza IDs SMC 0x820006xx en sprd_sip_svc.ko. |
| `flash_magic.sh` | Flashea la imagen magic en sml_a y sml_b por dd + verificacion md5. |
| `flash_stock.sh` | Rollback: escribe el SML stock en sml_a y sml_b por dd. |
| `hash-internal.h` | Internals de hash de mincrypt. |
| `input.txt` | Asm de entrada del ejemplo de magic64. |
| `linker.lds` | Script de enlazado del stub. |
| `magic.bin` | Stub ensamblado del ejemplo de magic64 (0x70 B). |
| `magic.elf` | ELF intermedio del stub de ejemplo. |
| `magic.o` | Objeto intermedio del stub de ejemplo. |
| `magic32.cpp` | Fuente de magic32 (ARM32). |
| `magic32.exe` | Binario magic32 (Windows). |
| `magic64.cpp` | Fuente de magic64: construye el stub ARM64, el salto, el patch_data y ajusta el footer. |
| `magic64.exe` | Binario magic64 (Windows) usado para generar patched.bin. |
| `parse_cpu_dvfs.py` | Parsea/lista las tablas DVFS del SML. |
| `patched.bin` | Resultado de magic64 sobre el SML stock (0x100100 B, patch_data a cero). Entrada de build_sml_magic.py. |
| `patcher.c` | Metodo pre-verificacion con postrom. No usado. |
| `probe_dvfs.sh` | Diagnostico de nodos DVFS/cpufreq/tablas/limites. |
| `ref-sprd-cpufreq-v2-driver.c` | Fuente de referencia del driver sprd-cpufreq-v2 (ABI SIP, tablas, temp, binning). |
| `sha256.h` | SHA-256 de mincrypt usada por el patcher. |
| `sml-pristine.bin` | SML stock original (1 MiB). ROLLBACK. md5 96b6e236c98e94ee4628b13fb1a742ec |
| `sml_dump_range.py` | Desensambla un rango virtual del SML (capstone). |
| `sml_dvfs_disasm.txt` | Desensamblado de la zona DVFS del SML (0x4500-0x6000). |
| `sml_find_struct_access.py` | Busca accesos a campos de struct en el SML. |
| `sml_find_table_refs.py` | Busca referencias a tablas (freq,volt) en el SML. |
| `sml_full_disasm.txt` | Desensamblado completo del SML stock (ARM64, capstone). |
| `sml_magic2210_1820_serenity.img` | SML magic64 final: BIG 2210 + LITTLE 1820. md5 a5425154a9b348b90384fd1965ff6573 |
| `sml_magic2210_serenity_big_only.img` | SML magic64 v2: solo BIG 2210. md5 292a07048501f87442cdcc76ffcc7766 |
| `sml_scan_offsets.py` | Escanea offsets/constantes del SML. |
| `spl_full_disasm.txt` | Desensamblado del SPL stock (chipram, ARM64). |
| `sprd-cpufreq-v2.ko` | Driver real del movil: nodos de limites y uso de SMC. |
| `sprd_freq_limit.ko` | Modulo de limites: bcl_max_freq y thermald_max_freq (freq_qos). |
| `sprd_sip_svc.ko` | Modulo SIP/SMC del movil (llamadas 0x820006xx). |
| `sprdsec_header.h` | Cabecera con estructuras de sprdsignedimageheader. |
| `test_carga.sh` | Test de carga corta (2+2 hilos) con muestreo. |
| `test_limites.sh` | Test de la cadena de limites bajo carga. |
| `test_max_8cores.sh` | Test de 8 nucleos al 100% durante 20 s. |
| `test_siempre_max.sh` | Test de 30 s en reposo con min=max (siempre al tope). |
| `unisoc_multi_control.ko` | Modulo de limites: user_max_freq, high_level_freq_*, hook cpufreq_target. |
| `extras_historicos_y_toolchain.zip` | ZIP interno con los 108 archivos historicos/extra (listados en A.2). |

### A.2 — Dentro de `extras_historicos_y_toolchain.zip` (108 archivos, todos sueltos en su raiz)

| Archivo | Que es |
|---|---|
| `boost_find.sh` | Busqueda de nodos de boost (historico). |
| `build_cpu_pll_dtb.py` | Genera vendor_boot con CPU por PLL (via experimental descartada). |
| `build_gpu_1100_max.py` | Etapa GPU (historico): constructor de vendor_boot con GPU OC. |
| `build_gpu_1200.py` | Etapa GPU (historico): constructor de vendor_boot con GPU OC. |
| `build_gpu_1200_gpll.py` | Etapa GPU (historico): constructor de vendor_boot con GPU OC. |
| `build_gpu_1200_hold.py` | Etapa GPU (historico): constructor de vendor_boot con GPU OC. |
| `build_gpu_1200min.py` | Etapa GPU (historico): constructor de vendor_boot con GPU OC. |
| `build_gpu_1300.py` | Etapa GPU (historico): constructor de vendor_boot con GPU OC. |
| `build_gpu_1300b.py` | Etapa GPU (historico): constructor de vendor_boot con GPU OC. |
| `build_gpu_improve.py` | Etapa GPU (historico): constructor de vendor_boot con GPU OC. |
| `build_magic_2200.py` | Generador experimental de SML magic 2200 (historico). |
| `build_magic_sml.py` | Generador antiguo v1 (historico). |
| `catch_drop.sh` | Captura de caidas de frecuencia (historico). |
| `cleanup_lf.sh` | Version LF (para push a adb) de cleanup. |
| `cpu_2210_test_lf.sh` | Script de diagnostico/prueba de CPU de la sesion. |
| `cpu_bcl_test_lf.sh` | Script de diagnostico/prueba de CPU de la sesion. |
| `cpu_cap2_lf.sh` | Script de diagnostico/prueba de CPU de la sesion. |
| `cpu_cap_check_lf.sh` | Script de diagnostico/prueba de CPU de la sesion. |
| `cpu_cfg_search_lf.sh` | Script de diagnostico/prueba de CPU de la sesion. |
| `cpu_cpumaxfreq_lf.sh` | Script de diagnostico/prueba de CPU de la sesion. |
| `cpu_find_limit_lf.sh` | Script de diagnostico/prueba de CPU de la sesion. |
| `cpu_find_mod_lf.sh` | Script de diagnostico/prueba de CPU de la sesion. |
| `cpu_find_writer_lf.sh` | Script de diagnostico/prueba de CPU de la sesion. |
| `cpu_get_thermal_conf_lf.sh` | Script de diagnostico/prueba de CPU de la sesion. |
| `cpu_limits_dir_lf.sh` | Script de diagnostico/prueba de CPU de la sesion. |
| `cpu_limits_lf.sh` | Script de diagnostico/prueba de CPU de la sesion. |
| `cpu_module_lf.sh` | Script de diagnostico/prueba de CPU de la sesion. |
| `cpu_oc_test_lf.sh` | Script de diagnostico/prueba de CPU de la sesion. |
| `cpu_poll_lf.sh` | Script de diagnostico/prueba de CPU de la sesion. |
| `cpu_proc_check_lf.sh` | Script de diagnostico/prueba de CPU de la sesion. |
| `cpu_revert_timing_lf.sh` | Script de diagnostico/prueba de CPU de la sesion. |
| `cpu_strace_lf.sh` | Script de diagnostico/prueba de CPU de la sesion. |
| `cpu_stress_lf.sh` | Script de diagnostico/prueba de CPU de la sesion. |
| `cpu_table_poll_lf.sh` | Script de diagnostico/prueba de CPU de la sesion. |
| `cpu_top_lf.sh` | Script de diagnostico/prueba de CPU de la sesion. |
| `cpu_verify_lf.sh` | Script de diagnostico/prueba de CPU de la sesion. |
| `dcdcgpu_set.sh` | Etapa GPU (historico): regulador DCDC_GPU. |
| `decompress_ramdisk.py` | Descomprime el vendor_ramdisk. |
| `disasm_ko_func.py` | Desensambla una funcion de un .ko. |
| `dump_bootchain.sh` | Volcado/backup de particiones de la cadena de arranque. |
| `dump_cpu_nodes.py` | Vuelca nodos/propiedades de CPU del DTB. |
| `dump_gpu_opp.py` | Vuelca OPP de GPU del DTB (historico). |
| `dump_node_props.py` | Vuelca propiedades de un nodo del DTB. |
| `dump_strings.py` | Extrae strings de un binario. |
| `extract_cpio_file.py` | Extrae un archivo de un cpio. |
| `extract_vendor_ramdisk.py` | Extrae el vendor_ramdisk del vendor_boot. |
| `find_freq_props.py` | Busca propiedades de frecuencia en el DTB. |
| `flash_sml.sh` | Script del proyecto (historico). |
| `flash_sml_magic2210c_lf.sh` | Version LF (para push a adb) de flash_sml_magic2210c. |
| `flash_spl.sh` | Flasheo de SPL (estudio de la cadena; no usado en el resultado). |
| `force_gpu.sh` | Script del proyecto (historico). |
| `game_mode.sh` | Pruebas de rendimiento/boost (historico). |
| `game_mode2.sh` | Pruebas de rendimiento/boost (historico). |
| `game_mode3.sh` | Pruebas de rendimiento/boost (historico). |
| `game_perf.sh` | Pruebas de rendimiento/boost (historico). |
| `gamemode_boost.sh` | Pruebas de rendimiento/boost (historico). |
| `gpu_1200_b.sh` | Etapa GPU (historico): experimento/sonda de GPU o voltaje. |
| `gpu_1200_test.sh` | Etapa GPU (historico): experimento/sonda de GPU o voltaje. |
| `gpu_1200mv.sh` | Etapa GPU (historico): experimento/sonda de GPU o voltaje. |
| `gpu_boost_probe.sh` | Etapa GPU (historico): experimento/sonda de GPU o voltaje. |
| `gpu_boost_prop.sh` | Etapa GPU (historico): experimento/sonda de GPU o voltaje. |
| `gpu_boot_boost.sh` | Etapa GPU (historico): experimento/sonda de GPU o voltaje. |
| `gpu_boot_prop_only.sh` | Etapa GPU (historico): experimento/sonda de GPU o voltaje. |
| `gpu_cap.sh` | Etapa GPU (historico): experimento/sonda de GPU o voltaje. |
| `gpu_check.sh` | Etapa GPU (historico): experimento/sonda de GPU o voltaje. |
| `gpu_diag.sh` | Etapa GPU (historico): experimento/sonda de GPU o voltaje. |
| `gpu_fix.sh` | Etapa GPU (historico): experimento/sonda de GPU o voltaje. |
| `gpu_force1200.sh` | Etapa GPU (historico): experimento/sonda de GPU o voltaje. |
| `gpu_force1200b.sh` | Etapa GPU (historico): experimento/sonda de GPU o voltaje. |
| `gpu_gov.sh` | Etapa GPU (historico): experimento/sonda de GPU o voltaje. |
| `gpu_hold_check.sh` | Etapa GPU (historico): experimento/sonda de GPU o voltaje. |
| `gpu_monitor.sh` | Etapa GPU (historico): experimento/sonda de GPU o voltaje. |
| `gpu_perf_measure.sh` | Etapa GPU (historico): experimento/sonda de GPU o voltaje. |
| `gpu_revert.sh` | Etapa GPU (historico): experimento/sonda de GPU o voltaje. |
| `gpu_revert_defaults.sh` | Etapa GPU (historico): experimento/sonda de GPU o voltaje. |
| `gpu_tune_magisk.sh` | Etapa GPU (historico): experimento/sonda de GPU o voltaje. |
| `gpu_userspace.sh` | Etapa GPU (historico): experimento/sonda de GPU o voltaje. |
| `gpu_volt.sh` | Etapa GPU (historico): experimento/sonda de GPU o voltaje. |
| `gpu_volt_check.sh` | Etapa GPU (historico): experimento/sonda de GPU o voltaje. |
| `gpu_volt_service.sh` | Etapa GPU (historico): experimento/sonda de GPU o voltaje. |
| `gpu_volt_set.sh` | Etapa GPU (historico): experimento/sonda de GPU o voltaje. |
| `gpu_voltprobe.sh` | Etapa GPU (historico): experimento/sonda de GPU o voltaje. |
| `gpuclk_probe.sh` | Etapa GPU (historico): reloj GPU. |
| `hint_probe.sh` | Sonda de hints de rendimiento (historico). |
| `in_game_mon.sh` | Monitor en juego (historico). |
| `inspect_ko.py` | Inspecciona un .ko (secciones, simbolos, relocaciones). |
| `kbase_cmd.sh` | Etapa GPU (historico): comandos/medidas de mali_kbase. |
| `kbase_measure.sh` | Etapa GPU (historico): comandos/medidas de mali_kbase. |
| `kbase_tune.sh` | Etapa GPU (historico): comandos/medidas de mali_kbase. |
| `ko_reloc_detail.py` | Detalle de relocaciones de un .ko. |
| `ko_relocs.py` | Lista relocaciones de un .ko. |
| `lag_monitor.sh` | Monitor de lag (historico). |
| `lift_cap.sh` | Intento de subir topes (historico). |
| `live_probe.sh` | Sonda en vivo (historico). |
| `make_sml_big2210.py` | Intento in-place: tope big a 2210 en tablas (historico). |
| `make_sml_od.py` | Intento in-place: reescribe addends para forzar variante OD (historico). |
| `make_vbmeta_flags2.py` | Genera vbmeta con flags=2 y rehace hash DHTB. |
| `mali_actual.sh` | Etapa GPU (historico): frecuencia/estado de Mali. |
| `mali_freq.sh` | Etapa GPU (historico): frecuencia/estado de Mali. |
| `patch_spl_bypass.py` | Parchea el SPL para saltar verificacion (estudio; no usado). |
| `perfmode.sh` | Pruebas de rendimiento/governor (historico). |
| `pin1100.sh` | Etapa GPU (historico): fijar 1100 MHz. |
| `power_boost.sh` | Pruebas de boost/energia (historico). |
| `powerhint.sh` | Hints de energia (historico). |
| `scene_freq.sh` | Pruebas del gobernador scene-frequency (historico). |
| `scene_probe.sh` | Pruebas del gobernador scene-frequency (historico). |
| `sprdreg_probe.sh` | Sonda de registros SPRD (historico). |
| `vddgpu_probe.sh` | Etapa GPU (historico): voltaje GPU. |

**Total: 64 archivos sueltos + 108 dentro del zip interno = 172.**

## ANEXO B — DOCUMENTOS ORIGINALES (texto completo)

Aqui estan, integros, los documentos .md que antes iban sueltos.
Se mantienen tal cual (pueden repetir informacion del cuerpo principal).


---

### B · Informe tecnico del resultado

# OC real de CPU en serenity: **2210 MHz big / 1820 MHz little** (LOGRADO)

Fecha: 2026-12-18. Redmi A5 / POCO C71 (`serenity`, Unisoc UMS9230E/T7250),
GSI Evolution X, Magisk root, bootloader desbloqueado.

## Resultado

| Clúster | Antes | Ahora | Verificación |
|---|---|---|---|
| BIG (2x A75, policy6) | 768..1820 MHz | 768..**2210** MHz (10 OPP, 2210 @ 1040 mV) | `scaling_available_frequencies`, `dvfs_table`, `time_in_state` |
| LITTLE (6x A55, policy0) | 614..1612 MHz | 614..**1820** MHz (10 OPP, 1820 @ 965.625 mV) | idem |

- `time_in_state` confirma ejecución **real** a 2210 MHz y 1820 MHz.
- En carga sostenida (2+2 núcleos) se mantienen 2210/1820; al reposo
  `schedutil` baja a 768/1716.
- El throttling térmico **del kernel** sigue activo (cooling devices de
  cpufreq y trips ~60-88 °C): con 5 núcleos al 100 % el SoC llegó a ~65 °C y
  el kernel recortó solo. Es protección legítima, no un fallo.

## Por qué antes no funcionaba (y por qué esto sí)

1. Las tablas DVFS **no están en el DTB**: las sirve el SML (BL31) por SMC.
   El driver `sprd-cpufreq-v2` pide `table_update(cluster,temp)` y `pair_get`.
2. El SML elige la tabla con una **tabla de selección** en virtual `0x16ea8`
   (64 entradas de 16 B: `u32 key, u32 pad, u64 ptr`), con
   `key = (ver<<24)|(cluster<<20)|(bin<<16)|(temp&0xffff)`.
   - BIG activo: `key=0x0211feee` (ver2, cluster1, bin1, temp -274)
     → descriptor `0x19598` → tabla 768..1820 @750..870 mV.
   - LITTLE activo: `key=0x0101feee` → descriptor `0x18470` → 614..1612.
   - Cada descriptor (0x50 B) tiene: **p0** = tabla `(freq,volt)` y
     p1..p4 = blobs empaquetados de configuración (PLL/DCDC) que se escriben
     a registros al aplicar la tabla.
3. Los descriptores "od" de fábrica con 2210/1820 existen en el propio SML:
   - `0x18450` (ver4/bin1): p0 = 768..2210 @1040 mV (10 OPP) y
     p2 = tabla little 614..1612 idéntica a la activa.
   - `0x19c60` (ver4/bin1): p0 = 614..1820 @965.625 mV (10 OPP, bin1).
4. El parche in-place de la guía (editar OPPs dejando los blobs de config del
   descriptor "capped") rompía la coherencia tabla↔config → bootloop.
   Este parche **redirige el descriptor entero** a uno de fábrica coherente.

## Método: magic64 (post-verificación)

El SML va firmado (RSA) y el SPL lo verifica. Por eso editar el payload
in-place bootloopea. La herramienta `magic64`
(`repos-ref/unisoc_chipram_signcheck_exploit`) deja el **payload firmado
intacto**, añade un stub tras el payload y un `patch_data`:

- Al arrancar, el SPL verifica la firma original (payload idéntico) y salta
  al stub.
- El stub copia el payload 0x10 bytes atrás (a su dirección de link) y aplica
  `patch_data` (pares `addr, nwords, words...`) en RAM.
- Después salta al entry real del SML.

### Dirección de carga (clave)

El SML vive en `reserved-memory/sml-mem@b0000000` (0xB0000000, 0x40000).
Se comprobó la convención con U-Boot (`VA = base + (file-0x200)`, payload en
la base). Por tanto **L0 = 0xB0000000** (alineado a página, lo que el stub de
magic64 necesita). El valor `0x65008200` usado antes era incorrecto.

### Parches aplicados (8 escrituras de 32 bits)

Para cada descriptor se parchea **dos veces** lo mismo, para cubrir ambos
órdenes posibles (reloc antes o después del stub):

- campo `r_addend` de las relocaciones R_AARCH64_RELATIVE que apuntan al
  descriptor viejo → offset del descriptor nuevo;
- puntero ya relocalizado (`L0 + r_offset`) → `L0 + descriptor_nuevo`.

| Viejo | Nuevo | addends (file) | punteros (r_offset) |
|---|---|---|---|
| `0x19598` (BIG 1820) | `0x18450` (BIG 2210) | `0x1ead0`, `0x1f0a0` | `0x17020`, `0x17400` |
| `0x18470` (LITTLE 1612) | `0x19c60` (LITTLE 1820) | `0x1e8d8`, `0x1f088` | `0x16ed0`, `0x173f0` |

(offset runtime = L0 + (file − 0x200); el addend nuevo va como offset,
el puntero nuevo como `L0 + offset`.)

Las claves de 65 °C **no se tocan**: a 65 °C el SML sigue bajando a su tabla
térmica stock (1820/1612). El throttling del kernel sigue intacto.

### Imagen

`out/sml_magic2210_1820_serenity.img` (1 MiB, padding cero recortado)

- md5 `a5425154a9b348b90384fd1965ff6573`
- sha256 `79c794b9b8c94442294bd1d8f745c27e533dffd70e0b91725b6cb4ea7e51b8de`

Flasheada en `sml_a` (mmcblk0p7) y `sml_b` (mmcblk0p8) por `dd` con root.
El móvil arranca sin bootloop.

Generadores: `scripts/build_magic_sml_v2.py` (solo big) y
`scripts/build_magic_sml_v3.py` (big+little).

## Límites software (power HAL / thermald / BCL / IPA)

Tras el arranque, el sistema deja `scaling_max_freq` en los topes stock
(1820/1612) aunque el SML ofrezca más. La cadena de límites del driver
(`sprd_freq_limit`, `unisoc_multi_control`, IPA) usa:
`bcl_max_freq`, `thermald_max_freq`, `user_max_freq`,
`high_level_freq_max`, `ipa_min_freq`, `scaling_max_freq`.

Servicio Magisk `service.d/99-sml-oc-2210.sh` (copia en
`out/sml_oc_2210_service.sh`). **Modo por defecto: SIEMPRE AL MÁXIMO**
(`GOV=performance`, `PIN=1`):

- espera `sys.boot_completed`, pone `performance` y cada 5 s devuelve todos
  esos nodos al `cpuinfo_max_freq` de cada policy (2210/1820);
- **`PIN=1` fija también `scaling_min_freq = scaling_max_freq`**, de modo que
  el big queda clavado en 2210 y el little en 1820 **también en reposo**
  (verificado 30 s: cur constante a 2210/1820);
- con batería < 15 % no fuerza (deja actuar a BCL);
- no toca cooling devices ni trips: la protección térmica del kernel sigue
  mandando por `freq_qos` (si el SoC se calienta de más, recorta por encima).

Desactivar: crear `/data/adb/sml_oc_2210.disabled` y reiniciar.
Para que vuelva a bajar en reposo: `GOV=schedutil` y `PIN=0` en el script.

## Cómo verificar

```sh
su -c 'cat /sys/devices/system/cpu/cpufreq/policy6/scaling_available_frequencies'
su -c 'cat /sys/kernel/debug/sprd-cpufreq-v2/cluster1/dvfs_table'
su -c 'cat /sys/devices/system/cpu/cpufreq/policy6/stats/time_in_state'
su -c 'cat /sys/devices/system/cpu/cpufreq/policy0/scaling_available_frequencies'
```

Debe terminar en `2210000` (big) y `1820000` (little), y `time_in_state`
debe acumular ticks en esos OPPs.

## Rollback

1. Servicio: `/data/adb/sml_oc_2210.disabled` + reiniciar (vuelve a topes
   stock).
2. SML stock: `dd if=sml-pristine.bin of=/dev/block/by-name/sml_a` y `sml_b`
   (md5 `96b6e236c98e94ee4628b13fb1a742ec`), o `scripts/flash_sml_stock_lf.sh`.
3. BootROM: `Escritorio/REVIVIR_SERENITY/REVIVIR.bat`.

## Riesgos / notas

- 2210 @ 1040 mV y 1820 @ 965.625 mV son tablas **de fábrica** (variantes od)
  para este SoC; el binning del chip es bin1 (coincide con el descriptor).
- El SML deja de limitar a 65 °C en la tabla fría (los descriptores 65 °C
  siguen stock); el kernel sigue protegiendo a ~60-88 °C.
- BCL (límite por corriente de batería) se eleva cuando la batería ≥ 15 %;
  por debajo se deja el límite de fábrica.
- GPU sigue en stock (900); el script `gpu-1100.sh` de `service.d` es de la
  etapa anterior y no aplica sin el vendor_boot con PLL.
- WARNs de `Call trace` en dmesg son del flash de cámara y del panel
  (`flash_ic_c3z`, `sprd_drm`), no del DVFS.

---

### B · LEEME del proyecto completo

# `oc-cpu-serenity` — overclock Redmi A5 `serenity` (T7250)

Proyecto de overclock para el **Redmi A5 / POCO C71** (`serenity`,
Unisoc **UMS9230E / T7250**, 2× Cortex-A75 + 6× Cortex-A55) sobre la GSI
**Evolution X**, sin volver al Android original.

## Resultado en una frase

**Conseguido OC real de CPU**: BIG (2x A75) a **2210 MHz** y LITTLE (6x A55)
a **1820 MHz**, verificados con `time_in_state`, mediante parche **magic64
post-verificación** del SML (el payload firmado no se toca) redirigiendo los
descriptores DVFS activos a las tablas "od" de fábrica, más un servicio
Magisk que mantiene los topes software en el máximo. Detalle completo:
**`OC-2210-1820-LOGRADO.md`**.

Historial: la vía PLL (`mpll1` desde DTB) y el parche in-place de tablas
quedaron descartados (bootloop / sin efecto). El `vendor_boot` está en stock
900 y la GPU en su perfil stock.

## Contenido

| Ruta | Qué es |
|---|---|
| `OC-2210-1820-LOGRADO.md` | **Método y resultados del OC real 2210/1820** |
| `out/sml_magic2210_1820_serenity.img` | **SML magic64 big 2210 + little 1820** (md5 `a5425154…`) |
| `out/sml_magic2210c_serenity.img` | SML magic64 solo big 2210 (md5 `292a0704…`) |
| `out/sml_oc_2210_service.sh` | Servicio Magisk que mantiene los topes en el máximo |
| `scripts/build_magic_sml_v3.py` | Genera la imagen magic64 big 2210 + little 1820 |
| `scripts/build_magic_sml_v2.py` | Genera la imagen magic64 solo big 2210 |
| `scripts/flash_sml_magic2210c_lf.sh` | Flashea la imagen magic en `sml_a`/`sml_b` vía `dd` |
| `scripts/flash_sml_stock_lf.sh` | Rollback del SML stock vía `dd` |
| `out/vendor_boot_gpu1100_cpu-stock.img` | `vendor_boot` parcheado: GPU 1100 MHz, CPU stock |
| `out/vendor_boot_cpu2200_pll.img` | **experimental**: CPU 2.2 GHz / 1.05 V por PLL `mpll1` |
| `out/vendor_boot_cpu2000_pll.img` | **experimental**: CPU 2.0 GHz / 1.00 V por PLL `mpll1` |
| `out/vendor_boot_cpu2200_gpu1100_pll.img` | **experimental combinada**: CPU 2.2 GHz + GPU 1100 |
| `out/vendor_boot_cpu2000_gpu1100_pll.img` | **experimental combinada**: CPU 2.0 GHz + GPU 1100 |
| `out/vbmeta_flags2_serenity_1m.img` | `vbmeta` con `flags=2` (1 MiB) |
| `out/vbmeta_flags2_serenity_2m.img` | `vbmeta` con `flags=2` (2 MiB, tamaño de partición) |
| `out/FLASH-Y-ROLLBACK.md` | Comandos de flasheo, verificación y vuelta atrás |
| `out/ramdisk/` | Ramdisk vendor extraído; incluye `sprd-cpufreq-v2.ko` y `sprd_sip_svc.ko` |
| `out/apu_dvfs_dump.txt` | Volcado de nodos/props del DTB |
| `scripts/sml_dump_range.py` | Desensambla un rango virtual del SML |
| `scripts/sml_find_struct_access.py` | Localiza accesos a campos de struct en el SML |
| `scripts/sml_scan_offsets.py` | Busca offsets en el SML |
| `scripts/make_vbmeta_flags2.py` | Genera el `vbmeta` con `flags=2` y rehace el hash DHTB |
| `scripts/fdt_edit.py` | Editor FDT (leer/añadir/modificar nodos y propiedades) |
| `scripts/build_cpu_pll_dtb.py` | Construye el `vendor_boot` con CPU por PLL (`mpll1`) |
| `scripts/dump_gpu_opp.py` | Vuelca los OPP de GPU del DTB |
| `scripts/disasm_ko_func.py` | Desensambla una función de un `.ko` con relocaciones |
| `ref-infinix/` | Archivos del Infinix (solo comparación; **no flashear**) |
| `ref-sprd-cpufreq-v2-driver.c` | Fuente de referencia de otra revisión (no coincide con el `.ko` real) |

## Reproducir el análisis del SML

```powershell
python oc-cpu-serenity\scripts\sml_dump_range.py 0x5ae4 0x5c80   # dvfs_init
python oc-cpu-serenity\scripts\sml_dump_range.py 0x3dec 0x3ffc   # constructor de tabla
python oc-cpu-serenity\scripts\sml_dump_range.py 0xb2c4 0xb420   # despacho SMC DVFS
python oc-cpu-serenity\scripts\make_vbmeta_flags2.py
```

Direcciones **virtuales** del SML = offset de archivo − `0x200`.
`SerenityUnlock-Tool/sml-pristine.bin` (MD5
`96b6e236c98e94ee4628b13fb1a742ec`) es la copia de referencia.

## Reproducir las imágenes de CPU por PLL

```powershell
cd oc-cpu-serenity\scripts
python build_cpu_pll_dtb.py --freq 2200000000 --volt 1050000 --out out/vendor_boot_cpu2200_pll.img
python build_cpu_pll_dtb.py --freq 2000000000 --volt 1000000 --out out/vendor_boot_cpu2000_pll.img
```

El script:
1. Toma el DTB stock del `vendor_boot`.
2. Añade `regulator-init-microvolt` al `DCDC_CPU` (`vddcpu`).
3. Desactiva `/apcpu-dvfs` para que `sprd-cpufreq-v2` no pise el PLL por SIP.
4. Añade el nodo `pll-oc` con `assigned-clocks = <&mpll1>` y
   `assigned-clock-rates = <freq>`.
5. Reescribe el DTB y el tamaño del wrapper en `0x28CD004`.

## Rollback

```powershell
fastboot flash vendor_boot ..\imagenes\vendor_boot_stock_serenity.img
fastboot flash vbmeta      ..\imagenes\vbmeta_stock_serenity.img
fastboot reboot
```

Recuperación por BootROM: `..\SerenityUnlock-Tool\README.md`.

## Advertencia

No se ha flasheado ni probado en un móvil conectado durante esta sesión. El
`vendor_boot` de GPU 1100 ya estaba validado previamente; el `vbmeta flags=2`
sigue la receta documentada por el repositorio Mainline para este mismo modelo.
Antes de flashear, comprueba los SHA256 de `out/FLASH-Y-ROLLBACK.md`.

---

### B · Guia original (intento in-place, no funciono)

# OC SERENITY — Desbloqueo 2210/1820 MHz en Redmi A5 (Unisoc T7250)

**Análisis y parche sobre tu propio firmware.** Big (A75): 1612 → **2210 MHz**. Little (A55): 1612/1716 → **1820 MHz**. Basado en las tablas factory "od" que tu propio firmware ya lleva dentro.

---

## 1. Por qué tu parche de vendor_boot no funcionaba (y brickaba)

Analicé tu `vendor_boot_stock_serenity.dtb` byte a byte:

- **No contiene NI UNA tabla de frecuencias.** Ni opp-tables, ni matrices `cluster_tbl`, ni valores 1612000/1800000. El DTB solo trae el "fontanero" del DVFS (`topdvfsctrl@64014000`, regulador `DCDC_CPU`, nodos `cpufreq-clus0/1` con `sprd,cpufreq-v2`).
- El mod de T606 que seguías era para **otra arquitectura de kernel**: en el Infinix X669D las tablas viven en el DTB. En el Redmi A5 (HyperOS, kernel nuevo) Unisoc movió el DVFS al **mundo seguro**: el driver del kernel pide frecuencias por SMC y quien decide es el firmware secure.
- Ese firmware secure es el **BL31 de la partición `sml`** (exactly lo que sospechabas con "en sml"). Ahí es donde están las tablas DVFS reales.
- Si además flasheaste los `.img` prebuilt del mod (vbmeta_disabled, vendor_boot_oc_2200), esos son para el X669D: vbmeta/DTB incompatibles → bootloop. Y serenity tiene **8 particiones vbmeta** encadenadas, tocarlas a mano es terreno minado.

**Conclusión: parchear vendor_boot en serenity no puede desbloquear nada y solo añade riesgo. La clave está en `sml_a/sml_b`, y ahí es donde actúa este parche.**

## 2. Qué hay dentro del sml (y qué parchea este mod)

`sml_a.img` = imagen `DHTB` (header con SHA-256 del payload) + payload BL31 (ATF v1.4, qogirl6, build 01/05/2025) + `SIMGHDR` con blob firmado.

Dentro del BL31 está el driver DVFS seguro con **58 tablas (freq, volt)** en texto claro, agrupadas en dos familias:

| Familia | Cluster | Niveles base | Top stock | Extensiones od presentes |
|---|---|---|---|---|
| A | **big** (MPLL0) | 768 / 1040 / 1228.8 / 1404 / 1536 | 1612 | 1690 / 1820 / 1898 / 1950 / **2210** @ 1040–1050 mV |
| B | **little** (MPLL1) | 614.4 / 700 / 768 / 884 / 1040 / 1228.8 / 1378 / 1536 | 1612 | 1716 / **1820** (delta +75 mV) |

Tu chip (binning por eFuse, `dvfs_efuse_init`) selecciona las variantes capped a 1612. Las variantes od (T616-class) están en el binario pero no se usan.

### El parche (40 modificaciones in-place)

- **Big**: en todas las variantes capped (1612) y od medias (1820/1898/1950), el nivel superior pasa a **2210000 kHz @ 1050 mV** — exactamente el voltaje que las tablas od factory usan para 2210.
- **Little**: nivel superior pasa a **1820000 kHz** con **+75 mV** sobre su voltaje de 1612 (el delta factory de las tablas od little), limitado a 1.08 V.
- No se cambia el número de niveles ni el tamaño del archivo (1 MB): escalera ascendente intacta, estructura intacta.
- Se recalcula el SHA-256 del header DHTB y su copia dentro del SIMGHDR.

### Por qué es seguro (sin bricks de verificación)

- **El SPL no verifica el sml**: analicé `spl.bin` y no contiene ninguna implementación de hash (SHA-256/SHA-1/MD5 ausentes, ni en constantes ni en immediatos de instrucciones). No tiene con qué validar firmas ni hashes del sml. El BootROM solo valida el propio SPL.
- **No se toca AVB**: vbmeta, vendor_boot y boot quedan intactos → cero riesgo de bootloop por verificación.
- **Totalmente reversible**: tu `REVIVIR.bat` restaura `sml_a/b` stock en 3 minutos (mismo flujo que ya usas).
- Peor caso realista: la DVFS ignora el nivel nuevo y te quedas como estás (frecuencia spoof en sysfs), o el BL31 se queja y arranca con relojes por defecto. En ambos casos: `REVIVIR.bat` y listo.

## 3. Contenido del paquete

| Fichero | Qué es |
|---|---|
| `sml_a_OC_2210.img` / `sml_b_OC_2210.img` | El parche, listo para flashear (ambos slots, idénticos) |
| `BACKUP_SERENITY.py/.bat` | Respalda NV/calibración, sml, trustos, boot, etc. por modo descarga |
| `OC_SERENITY.py/.bat` | Flashea el parche en sml_a y sml_b y reinicia |
| `GUIA_OC_SERENITY.md` | Esta guía |

Los scripts buscan `spd_dump.exe`, `fdl1-dl.bin` y `fdl2-dl.bin` en su carpeta o en una carpeta `REVIVIR_SERENITY` vecina. **Lo más fácil: copia los 7 ficheros dentro de tu carpeta `REVIVIR_SERENITY`** (donde ya tienes todo) y ejecuta desde ahí.

## 4. Procedimiento

### Paso 0 — Backup (solo la primera vez, ~10-15 min)

1. Apaga el móvil (Power ~15 s hasta pantalla negra).
2. Mantén **Vol −** y conecta el USB (sin soltar).
3. Doble clic en `BACKUP_SERENITY.bat`.
4. Cuando acabe, copia la carpeta `backups_serenity/` a un sitio seguro. **Sin backup de NV, un accidente con prodnv/persist = IMEI y calibración de radio perdidos.**

### Paso 1 — Flashear el OC

1. Apaga el móvil (Power ~15 s).
2. Mantén **Vol −** y conecta el USB.
3. Doble clic en `OC_SERENITY.bat`. Flashea `sml_a` + `sml_b` y reinicia.
4. El primer arranque puede tardar algo más de lo normal (rebuild de caches). Normal.

### Paso 2 — Verificar

Con depuración USB activa:

```
adb shell cat /sys/devices/system/cpu/cpufreq/policy6/scaling_available_frequencies
adb shell cat /sys/devices/system/cpu/cpufreq/policy0/scaling_available_frequencies
```

- `policy6` (big) debe terminar en **2210000**
- `policy0` (little) debe terminar en **1820000**

También en CPU-Z / AIDA64: núcleos A75 hasta 2210 MHz, A55 hasta 1820 MHz. En AnTuTu la CPU debería subir de forma notable (en el mod de referencia de T606: +80% en CPU; aquí el salto es menor porque ya parte de 1612 → 2210 es +37%).

Si sysfs muestra las frecuencias pero un benchmark no refleja mejora, dímelo: significaría que el BL31 valida la config MPLL por índice y habría que parchear también los blobs de configuración (siguiente iteración, ya tengo el mapa de punteros hecho).

## 5. Si algo sale mal

| Síntoma | Solución |
|---|---|
| No arranca / bootloop | `REVIVIR.bat` (restaura sml stock + spl). El móvil vuelve a como estaba |
| Arranca pero va igual | Es el caso "freq spoof". Pásame el log y lo parcheo incluyendo los config blobs |
| Inestable a 2210 (crash en bench) | `REVIVIR.bat` para volver a stock, y me dices: bajo el big a 1950 MHz @ 980 mV (nivel factory ya validado) |
| Calienta más / throttle | Normal: el throttle térmico sigue en 65 °C (`sprd,temp-threshold = 0x41`). A 2210 MHz el tope térmico llega antes |

## 6. Notas técnicas y advertencias

- **Térmica**: 2210 MHz @ 1.05 V en un chasis de entrada (Redmi A5) va a golpear el throttle 65 °C en cargas sostenidas. Para uso diario el governor rara vez pide el tope; en bench es donde se nota.
- **Voltajes**: big tope = 1.05 V (factory od). Little tope = +75 mV sobre su 1612, máx 1.08 V. Si quieres perfil más frío, se puede editar `MAX_VOLT` / `BIG_TOP_VOLT` en `scripts/patch_sml_oc.py` y regenerar.
- **No flashees nada más** (vbmeta_disabled, vendor_boot ajeno, etc.). Este parche no los necesita.
- El parche se aplica a **ambos slots** (sml_a y sml_b son idénticos en tu firmware, verificado por SHA-256).
- Guarda `sml_a.img` y `sml_b.img` stock (los de tu REVIVIR) — son tu seguro.

## 7. Qué toqué exactamente (para que quede registrado)

- 10 tablas big capped 1612 → tope (2210000, 1050000)
- 19 tablas big od medias (1820 ×8, 1898 ×1, 1950 ×10) → tope (2210000, 1050000)
- 8 tablas little capped 1612 → tope (1820000, V1612+75 mV)
- 3 tablas little 1716 → tope (1820000, V1716+75 mV)
- Hash DHTB (offset 0x8) y hash del SIMGHDR blob (offset 0x206ac) recalculados

Sin tocar: niveles bajos, número de niveles, config de arranque, bootloader, AVB, modem, NV.

---

### B · CPU_OC_REPORT de ErrorLinux

# Báo cáo: Các cách ép xung CPU cho Redmi A5 / POCO C71 (serenity, UMS9230E / T7250)

Ngày: 2026-11-21  
Ngôn ngữ: Tiếng Việt  
Phạm vi: CPU overclocking, không bao gồm GPU OC (đã giải quyết riêng).  
An toàn: Không chạy `fastboot` hay `spd_dump`. Người dùng tự flash.

## 1. Thông tin thiết bị

- SoC: Unisoc UMS9230E / T7250 (12 nm, 2× Cortex-A75 + 6× Cortex-A55).
- Tần số stock:
  - Cluster 0 (A55): 8 OPP, max 1.612 GHz @ 896.875 mV.
  - Cluster 1 (A75): 7 OPP, max 1.8176 GHz @ 909.375 mV.
- Kernel: 5.15 (A17), driver `sprd-cpufreq-v2.ko` + SML (ATF BL31).
- DVFS table nằm trong SML (`sml-sign.bin`), không trong DTB.

## 2. Tóm tắt xếp hạng

| Hạng | Phương pháp | Khả thi | Rủi ro | Rollback |
|------|-------------|---------|--------|----------|
| 1 | SML hidden tables (bin/version cao) | Trung bình-cao (cần test) | Trung bình | Reboot |
| 2 | Direct SMC calls (bin/version override) | Thấp-trung bình (cần module) | Trung bình | Reboot |
| 3 | Voltage margin via `sprdboot.dvfs_set` / DTB | Cao (đã có code) | Thấp | Reboot |
| 4 | CPU boost via `sprd,cpufreq-boost` | Trung bình | Thấp | Reboot |
| 5 | Undervolt (margin âm) | Cao | Thấp | Reboot |
| 6 | Direct register write (0x64018000) | Thấp | Cao | BDL |
| 7 | SML table patch (magic64) | Đã chết (brick) | Rất cao | BDL |
| 8 | `dvfs_table_update` temp trick | Thấp | Thấp | Reboot |

## 3. Chi tiết từng phương pháp

### 3.1 SML hidden tables (bin/version cao) — Khả thi cao nhất

- **Mô tả**: SML chứa nhiều bảng OPP cho các bin/version khác nhau. Quét SML tìm thấy:
  - Cluster 0 (A55): bảng 10 OPP max **1.82 GHz** (vs stock 1.612 GHz).
  - Cluster 1 (A75): bảng 7 OPP max **2.21 GHz** (vs stock 1.8176 GHz).
- **Cách chọn bảng**: key = `(temp, bin, cluster, version)`. Stock device dùng bin/version từ efuse. Nếu ép bin/version cao, có thể chọn bảng 2.21 GHz.
- **Cách thực hiện**:
  1. Viết kernel module gọi SMC `dvfs_bin_set` (0x0609) và `dvfs_version_set` (0x060a) với bin/version cao.
  2. Gọi `dvfs_init` (0x060b) với packed args.
  3. Kiểm tra OPP table qua `pair_get` (0x0607).
- **Rủi ro**: SML có thể từ chối SMC unknown (0x0609/0x060a chưa được kernel 5.15 expose, nhưng SML có thể hỗ trợ). Nếu bin/version không hợp lệ, SML có thể dùng bảng mặc định. Không brick vĩnh viễn (chỉ reboot).
- **Rollback**: Reboot về stock (SML không bị sửa).

### 3.2 Direct SMC calls (bin/version override) — Thử nghiệm

- **Mô tả**: Tương tự 3.1, nhưng dùng SMC trực tiếp thay vì relying on kernel driver.
- **Cách thực hiện**: Module gọi `arm_smccc_smc(0x82000609, cluster, bin, ...)` và `0x8200060a` cho version. Sau đó `dvfs_init`.
- **Rủi ro**: Nếu SML không hỗ trợ, trả về error. Không brick.
- **Rollback**: Reboot.

### 3.3 Voltage margin via `sprdboot.dvfs_set` / DTB — Khả thi cao

- **Mô tả**: `sprdboot.dvfs_set=0x%x,%x,%x` truyền 3 giá trị packed vào `dvfs_init`:
  - Byte 0: temp per cluster (8 bits)
  - Byte 1-2: min/max index per cluster (5 bits each)
  - Byte 3: margin per cluster (10 bits, +200 bias)
- **Cách thực hiện**:
  1. Thêm `sprd,voltage-margin = <...>` vào DTB (`apcpu-dvfs` node).
  2. Hoặc dùng bootarg `sprdboot.dvfs_set=0x<temp>,<index>,<margin>`.
- **Rủi ro**: Thấp. Margin âm = undervolt (an toàn). Margin dương = overvolt (cần cẩn trọng).
- **Rollback**: Reboot.

### 3.4 CPU boost via `sprd,cpufreq-boost` — Trung bình

- **Mô tả**: DTS có `sprd,cpufreq-boost` trên cả 2 cluster. Driver hỗ trợ boost OPP tạm thời.
- **Cách thực hiện**: Sửa DTB để tăng boost duration hoặc thêm boost OPP.
- **Rủi ro**: Thấp. Boost chỉ áp dụng trong thời gian ngắn sau boot.
- **Rollback**: Reboot.

### 3.5 Undervolt (margin âm) — Khả thi cao

- **Mô tả**: Giảm voltage margin để giảm nhiệt, cho phép tần số cao hơn trong thời gian dài.
- **Cách thực hiện**: `sprdboot.dvfs_set=0x0,0x0,0x<margin_neg>` hoặc DTB `sprd,voltage-margin`.
- **Rủi ro**: Thấp. Undervolt an toàn hơn overvolt.
- **Rollback**: Reboot.

### 3.6 Direct register write (0x64018000) — Rủi ro cao

- **Mô tả**: 4.14 dùng `sprd-hwdvfs-normal` với block `cpudvfs-dev@64018000`. 5.15 SML có thể vẫn sở hữu block này.
- **Cách thực hiện**: Module ioremap `0x64018000` và ghi register.
- **Rủi ro**: Cao. SML có thể conflict, crash.
- **Rollback**: BDL.

### 3.7 SML table patch (magic64) — Đã chết

- **Mô tả**: Thử patch SML container với payload không đổi nhưng magic64. Tất cả modified container đều brick.
- **Rủi ro**: Rất cao. Đã xác nhận brick.
- **Rollback**: BDL + flash stock `sml-sign.bin`.

### 3.8 `dvfs_table_update` temp trick — Thấp

- **Mô tả**: `dvfs_table_update(cluster, temp)` chọn bảng theo nhiệt độ. Có thể thử temp thấp để chọn bảng cao hơn.
- **Rủi ro**: Thấp. Nhưng bảng theo temp thường có max freq thấp hơn, không cao hơn.
- **Rollback**: Reboot.

## 4. Repos và tài liệu tham khảo

| Repo | Mô tả |
|------|-------|
| `TheGammaSqueeze/UnisocBypass` | OC/UV cho UMS512 (T618), DTB-based, voltage ceiling research |
| `TheGammaSqueeze/kernel_ums512_5.4` | Kernel source cho UMS512 |
| `TomKing062/unisoc_chipram_signcheck_exploit` | Sign bypass cho Unisoc SML/uboot |
| `dikeckaan/mu300-linux` | Kernel source với voltage offset cho UMS9620 |
| `XTENSEI/android_unisoc_tuner` | Magisk tuner cho UMS9230 (T7250) |
| `nethgraves/Unisoc_UBL` | Unlock bootloader cho UMS9230 |
| `DiegoPtit/unisoc_tools` | Reverse engineering toolkit cho T606/UMS9230 |
| `ums9230-mainline/linux` | Mainline kernel cho UMS9230 |

## 5. Kết luận và khuyến nghị

1. **Phương pháp khả thi nhất**: SML hidden tables (bin/version cao) + direct SMC calls. Cần test trên device.
2. **Phương pháp an toàn nhất**: Voltage margin via `sprdboot.dvfs_set` hoặc DTB `sprd,voltage-margin`.
3. **Phương pháp đã chết**: SML table patch (magic64) — không thử lại.
4. **Khuyến nghị**: Bắt đầu với voltage margin + undervolt (an toàn), sau đó thử direct SMC bin/version override.

## 6. Rollback chung

- Reboot: nếu method dùng SML/SIP (không sửa SML), reboot là đủ.
- BDL: nếu brick, flash stock `sml-sign.bin` vào `sml_a`/`sml_b`.
- Stock rollback image: `/home/hoang/Downloads/oc_gpu/oc_cpu/serenity_global_images_A17.0.4.0.XGWMIXM_17.0/images/sml-sign.bin`.

---

*Báo cáo này tổng hợp từ phân tích binary SML, driver, và tài liệu cộng đồng. Các phương pháp chưa được test trên device (device offline).*

---

### B · Revivir por fastboot/BootROM

# Rescate / revive — Redmi A5 `serenity`

> Copia de seguridad y receta para revivir el móvil si queda en bucle.
> **Todos** los hashes están en `backups/SHA256SUMS.txt`.

## Tu imagen buena (la que arranca)

| Archivo | SHA256 | Qué es |
|---|---|---|
| `backups/vendor_boot_1100_gpll2.img` | `7ca866d1…bf1d8d` | Tu `vendor_boot` **gpll2** (GPU 1.1 GHz) — la que dumpeé del móvil funcionando |
| `backups/vendor_boot_gpll2_BUENA.img` | `7ca866d1…bf1d8d` | Copia idéntica (mismo archivo, dos nombres) |
| `backups/vbmeta_a_BUENO.img` | `10f618bd…22aca8b` | Tu `vbmeta_a` (es el **stock** de serenity) |

## Revive en 3 comandos (fastboot)

Móvil apagado → **Vol− + Power** hasta `fastboot` → :

```powershell
fastboot flash vendor_boot_a oc-cpu-serenity\backups\vendor_boot_1100_gpll2.img
fastboot flash vbmeta_a      oc-cpu-serenity\backups\vbmeta_a_BUENO.img
fastboot reboot
```

Si el móvil es A/B y quieres cubrir los dos slots, repite con `_b`.

## Si no entra en fastboot → BootROM (método bottom-loader)

Apagado, mantén **Vol−** y conecta el USB (pantalla negra, `SPRD U2S Diag`). Con
`SerenityUnlock-Tool\spd_dump.exe`:

```bat
:: restaurar cadena de arranque stock (uboot + SPL), sin borrar datos de usuario
spd_dump.exe --wait 300 exec_addr 0x65015f08 fdl fdl1-dl.bin 0x65000800 fdl fdl2-dl.bin 0x9efffe00 exec w uboot_a uboot_bak.bin w splloader u-boot-spl-16k-sign.bin w splloader_bak u-boot-spl-16k-sign.bin reset
```

Los `uboot_bak.bin` y `u-boot-spl-16k-sign.bin` están en `backups/` con los nombres
`uboot_bak_STOCK.bin` y `u-boot-spl-16k-sign_STOCK.bin` (cópialos a
`SerenityUnlock-Tool/` con su nombre original antes de usar el comando).

> Flujo completo y verificado en `..\..\..\SerenityUnlock-Tool\README.md`.

## Backup completo de la cadena (cuando el móvil arranque)

Con el móvil encendido y root:

```powershell
adb shell "su -c 'sh /data/local/tmp/dump_bootchain.sh'"
adb pull /data/local/tmp/bk oc-cpu-serenity\backups\device
```

El script `scripts/dump_bootchain.sh` copia `splloader`, `uboot`, `sml`, `boot`,
`vendor_boot`, `dtbo`, `dtb`, `vbmeta*`, etc. a `/data/local/tmp/bk`.

## Imágenes de firmware de trabajo (no tocar sin necesidad)

| Archivo | SHA256 | Notas |
|---|---|---|
| `u-boot-spl-16k-sign_STOCK.bin` | `3af12d25…90dd43` | SPL stock de fábrica |
| `spl-unlock-dhtb.bin` | `94846cd7…8ce0156` | SPL parcheado (desbloqueo) |
| `spl-rb-2200.bin` | `94846cd7…8ce0156` | idéntico al anterior |
| `uboot_bak_STOCK.bin` | `337c1e9d…4a343a90` | U-Boot stock de fábrica |
| `sml-pristine.bin` | `326adf03…cf793b65` | SML stock (tablas DVFS dentro) |
| `vendor_boot_stock.img` | `a74f0a1b…99b52f` | vendor_boot stock |
| `vbmeta_stock.img` | `10f618bd…22aca8b` | vbmeta stock |

---

### B · Repos de GitHub y referencias

# Repos de GitHub y referencias investigadas

## Repos usados directamente

### 1. TomKing062/unisoc_chipram_signcheck_exploit
- URL: https://github.com/TomKing062/unisoc_chipram_signcheck_exploit
- Qué es: bypass de la verificación de firma de chipram/SPL de Unisoc
  (BSP v1–v3). Incluye tres métodos:
  - **Patch-Post-Verification** (`magic64`/`magic32`): deja el payload
    firmado intacto y añade un stub + `patch_data` que se aplica en RAM tras
    la verificación. **Es el que se usó aquí.**
  - Patch-Pre-Verification (`bsp_sign_fxxker`): parchea la verificación en
    SML/TOS/uboot.
  - Patch-Pre-Verification_postrom.
- Lo incluido en el ZIP: la carpeta `Patch-Post-Verification` completa
  (fuentes `magic64.cpp`, binarios `magic64.exe`, toolchain `as/ld/objcopy`,
  `patched.bin` ya generado para este móvil, `sml_serenity.bin`, `diff_tool`)
  y el `readme.md` original.

### 2. ErrorLinux-cpu-gpu-overclocking-experience
- URL: https://github.com/ErrorLinux-cpu-gpu-overclocking-experience
  (repo de referencia del proyecto; ver `CPU_OC_REPORT.md`)
- Aporte: informe específico del Redmi A5 / POCO C71 (serenity, UMS9230E):
  - las tablas DVFS están en el SML (BL31), no en el DTB;
  - existencia de tablas "od" de fábrica con 2210/1820;
  - ideas de `dvfs_set`, bin/version, margen de voltaje;
  - ranking de métodos (hidden tables, SMC directo, parche de tablas, etc.).
- En el ZIP: `docs/CPU_OC_REPORT_ErrorLinux.md`.

## Repos consultados (referencia / ideas)

### 3. XTENSEI/android_unisoc_tuner
- URL: https://github.com/XTENSEI/android_unisoc_tuner
- Módulo KernelSU/Magisk para UMS9230 (T7250) con Mali-G57: nodos de GPU,
  devfreq, gobernadores, "cap watchdog" y WebUI de estado.
- Aporte: patrones de nodos sysfs y de watchdog para re-aplicar topes.

### 4. DiegoPtit/unisoc_tools
- URL: https://github.com/DiegoPtit/unisoc_tools
- Toolkit de RE para T606/UMS9230: exploits CVE-2022-38694, FDL1/FDL2,
  generación de SPL desbloqueado, utilidades de análisis.
- Aporte: contexto de la cadena BootROM→SPL→TOS→U-Boot y del formato de
  imágenes.

### 5. nethgraves/Unisoc_UBL
- URL: https://github.com/nethgraves/Unisoc_UBL
- Scripts de desbloqueo del bootloader Unisoc (T7250).
- Aporte: comandos y flujo de desbloqueo (ya aplicado en el móvil).

### 6. iscle/subut
- URL: https://github.com/iscle/subut
- Claves/AVB: `rsa4096_vbmeta.pem`, `default_key.js`.
- Aporte: se comprobó que son claves de **vbmeta**, no la Key B del SML.
  No sirven para re-firmar el SML (`ee49c6b2…`).

### 7. TheGammaSqueeze/UnisocBypass y kernel_ums512_5.4
- URL: https://github.com/TheGammaSqueeze/UnisocBypass
- OC/UV en UMS512 (T618) basado en DTB.
- Aporte: ideas de voltaje/margen; **no aplicable** al T7250 porque aquí las
  tablas no están en el DTB.

### 8. Mainline-Redmi-A5-serenity y ums9230-mainline/linux
- Referencias de DTS, particiones y drivers del UMS9230/T7250.
- Aporte: mapa de particiones, nodos del DTB y drivers de clk/regulador.

### 9. TomKing062/unisoc_bootrom
- URL: https://github.com/TomKing062/unisoc_bootrom
- Referenciado para el manejo de BootROM; al consultarlo devolvía 404.

## Herramientas de terceros incluidas

- **magic64 / magic32** (TomKing062): framework post-verificación.
- **capstone** (Python): desensamblado ARM64 usado en los scripts de análisis
  (`pip install capstone`).
- **pyelftools** (Python): lectura de `.ko` para localizar IDs SMC
  (`pip install pyelftools`).
- **adb / Android platform-tools**: flasheo y pruebas.
- **spd_dump / FDL1 / FDL2** (BootROM): revivir el móvil
  (ver `docs/REVIVE.md`).

## Cómo se llegó al método (cronología resumida)

1. Se descartó el DTB (sin tablas) y el parche in-place (bootloop por
   incoherencia tabla↔config).
2. Se confirmó que el SML sirve las tablas por SMC y que bin/version son
   stubs no-op.
3. Se localizó la tabla de selección (`0x16ea8`), el formato de clave y los
   descriptores de 0x50 bytes con sus blobs de config.
4. Se encontraron los descriptores od de fábrica (2210/1820, bin1).
5. Se adoptó **magic64** para redirigir los descriptores sin tocar la firma.
6. Se descubrió la dirección de carga (`0xB0000000`, `sml-mem@b0000000`) y se
   generó la imagen (8 escrituras).
7. Se identificó la cadena de límites software (`bcl/thermald/user/
   high_level/ipa/scaling_max`) y se creó el servicio Magisk.
8. Verificación: tablas, freqs, `time_in_state` y test de 8 núcleos al 100%.

---

### B · Readme original de magic64 (TomKing062)

# unisoc_chipram_signcheck_exploit

Finally this BSP signcheck bypass has been patched by UNISOC, though the exact CVE number is unknown.

## Impact Scope

Unisoc's secure boot chain follows the sequence:

```
BOOTROM → SPL/FDL1 → (TOS) → UBOOT/FDL2 → KERNEL
```

The bug is in **SPL/FDL1**, so you can control TOS and UBOOT.

For ums9360 and ums9632 devices, verification functions are relocated from chipram to POSTROM. Consequently, the boot chain is modified to:

```
BOOTROM → POSTROM → SPL/FDL1 → (TOS) → UBOOT/FDL2 → KERNEL
```

so you can control SPL/FDL1, TOS and UBOOT.

As of October 2025, this vulnerability is **unpatched** across all devices that employ the BSP (v1 to v3) verification method, spanning Android versions 8 to 16, as well as mobile Wi-Fi products running Linux, regardless of whether they have postrom or not.

The first known patch was identified in the POCO C85x 5G T8300 postrom, with a compiled date of 2026-02-06.

---

## Patch Methods Overview

| Method                      | Command                                                                  | Input       | Can Patch                          | Notes                                                              |
| --------------------------- | ------------------------------------------------------------------------ | ----------- | ---------------------------------- | ------------------------------------------------------------------ |
| **Patch-Post-Verification**   | `magic32 uboot_arm32` / `magic64 uboot_arm64`                            | One-image   | sml, uboot (not trustos)           | Best for quick patching; use `difftool` to generate patch data     |
| **Patch-Pre-Verification**    | `bsp_sign_fxxker sml_teecfg sml_teecfg_tos savefile` / `bsp_sign_fxxker_for_uboot sml_teecfg uboot savefile` | Two-image   | sml, teecfg, trustos, uboot        | Used by `dis_avb` in spd_dump_it / SPRDClientCore-Xia             |
| **Patch-Pre-Verification_postrom** | `bsp_sign_fxxker_postrom original_merged_file [--chipram ...] [--postrom ...] [--full ...]` | Owo-image   | chipram, postrom                   | Modified postrom only works on un-fused devices                    |

---

## Patch-Post-Verification (detailed)

### How it works

The original payload is **not modified**, so chipram/postrom verifies the signature normally. After verification, execution jumps to a patch framework appended after the payload. The framework:

1. Shifts the entire payload forward by 0x10 bytes (to make room for the jump instruction)
2. Parses the `patch_data32` or `patch_data64` array
3. Applies each patch entry at runtime before jumping to the patched payload

### File structure after magic processing

```
 Offset      Content
 ───────     ──────────────────────────────────────────
 0x000       sys_img_header (BTHD, 0x200 bytes)
 0x200       Jump code (0x10 bytes)
 0x210       Payload (original mImgSize bytes)
 ───────     ─── magic area ───
             Shellcode (0x70 for arm64, 0x94 for arm32)
             patch_data space (zeros initially)
             Padding
 ───────     ───
             sprdsignedimageheader footer (0x60 bytes)
             Cert / Priv / Dbg data (optional regions)
```

### Prebuilt capacity

| Variant  | Shellcode | Patch data space | add_length |
| -------- | --------- | ---------------- | ---------- |
| magic32  | 0x94 B    | 0x15C B (348 B)  | 0x200      |
| magic64  | 0x70 B    | 0x80 B (128 B)   | 0x100      |

If your patches exceed the available space, `difftool` will **automatically expand** `add_length` and adjust all offsets in the footer.

### Patch entry format

```
[addr to patch (4 bytes LE)] [length in words (4 bytes LE)] [data (length × 4 bytes)]
```

Terminated by a zero address word.

#### Example

```c
unsigned char patch_data64[128] = {
	0x88, 0x5F, 0x08, 0x9F, 0x01, 0x00, 0x00, 0x00, 0x03, 0x00, 0x00, 0x14, 0xB8, 0xFF, 0x00, 0x9F, 
	0x01, 0x00, 0x00, 0x00, 0xC0, 0x03, 0x5F, 0xD6, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 
	// ... (zero padding to 128 bytes)
};
```

This patches:
- `0x9F085F88` with `0x14000003` (4 bytes)
- `0x9F00FFB8` with `0xD65F03C0` (4 bytes)

---

## difftool — Automated patch data generation

Located in `Patch-Post-Verification/diff_tool/`.

`difftool` automates the entire Patch-Post-Verification workflow: it compares a modified firmware against the original, generates the required `patch_data` bytes, and directly injects them into a copy of the original magic-processed file.

### Workflow

```
                    ┌──────────────────────────┐
                    │   original_firmware.bin   │
                    └──────────┬───────────────┘
                               │
              ┌────────────────┼────────────────┐
              ▼                ▼                 ▼
     Modify with IDA /    Run magic32/64     (keep original
     hex editor / binpatch   on original       as reference)
              │                │
              ▼                ▼
     patched_mod.bin      original_magic.bin
     (raw or BTHD)        (has patch framework,
                           patch_data = zeros)
              │                │
              └────┬───────────┘
                   ▼
           ╔══════════════════╗
           ║    difftool      ║
           ║  difftool.exe    ║
           ║  patched_mod.bin ║
           ║  original_magic  ║
           ║  0x9F000000      ║
           ╚══════════════════╝
                   │
                   ▼
        ┌─────────────────────┐
        │  original_magic_    │  ← ready to flash!
        │  _patched.bin       │
        │  (patch_data filled)│
        └─────────────────────┘
```

### Usage

```
difftool <patched_bin> <original_magic_processed_bin> <load_addr> [output_file]
```

| Argument | Description |
|---|---|
| `patched_bin` | Modified firmware. Can be **raw** (just the modified payload, no header) or **BTHD**. |
| `original_magic_processed_bin` | Original firmware that has been processed by magic32 or magic64. **Must** have a valid BTHD header. |
| `load_addr` | Runtime load address of the payload (hex, e.g. `0x9F000000`, this is not end with e00). |
| `output_file` | Optional output filename. Defaults to `<original>_patched` (e.g., `uboot_magic.bin` → `uboot_magic_patched.bin`). |

### What it compares

| Region | Source | Condition |
|---|---|---|
| **Payload** | `footer->payload_offset`, `footer->payload_size` | Always |
| **Cert** | `footer->cert_offset`, `footer->cert_size` | Only when `cert_size > 0` and patched file is **BTHD** |
| **Priv** | `footer->priv_offset`, `footer->priv_size` | Only when `priv_size > 0` and patched file is **BTHD** |
| **DbgPrim** | `footer->cert_dbg_prim_offset`, `footer->cert_dbg_prim_size` | Only when `cert_dbg_prim_size > 0` and patched file is **BTHD** |
| **DbgDev** | `footer->cert_dbg_developer_offset`, `footer->cert_dbg_developer_size` | Only when `cert_dbg_developer_size > 0` and patched file is **BTHD** |

All detected differences are encoded as patch entries with runtime addresses = `load_addr + original_region_offset`.

### Raw vs BTHD patched input

- **Raw format** (no BTHD header): The entire file is treated as the payload. Extra regions (cert/priv/dbg) are **not** compared.
- **BTHD format** (has BTHD header): The tool reads the footer to locate payload and extra regions independently for each file. All regions with non-zero size are compared.

### Auto-expansion

If the total patch data exceeds the available space, `difftool` automatically:

1. Calculates a new `add_length` (aligned to 0x100)
2. Updates the header's `mImgSize`
3. Adjusts all footer offset fields (`cert_offset`, `priv_offset`, etc.)
4. Shifts footer and cert data backward in the output file

No manual recompilation of the magic tool is needed.

### Step-by-step example

```bash
# 1. Modify the original firmware with your hex editor / IDA
#    Save the modified portion as patched_uboot.bin

# 2. Process the original firmware with magic64
magic32/magic64 original_uboot.bin
# → produces patched.bin (original payload + magic framework)

# 3. Run difftool:
difftool patched_uboot.bin patched.bin 0x9F000000 final_uboot.bin
# → final_uboot.bin = patched.bin with patch_data filled in

# 4. Flash final_uboot.bin to device
```

---

## Patch-Pre-Verification

Read these links:

- https://github.com/YC-nw/bsp_sign_fxxker
- https://github.com/kasnria001/unisoc_secure_boot_bypass (an example of sml + uboot with cert fix, aka type 0+1)

kasnria001 saved original size to `&imghdr->mImgSize+8` in `get_patch.py`, then patched function `sprd_get_vboot_key()` in `fix_uboot_offset.py`:

from

```c
sechdr_offset = (uint64_t)(imghdr->mImgSize + sizeof(sys_img_header));
```

to

```c
sechdr_offset = (uint64_t)(*(uint32_t*)(&imghdr->mImgSize + 8) + sizeof(sys_img_header));
```

```c
/*
ubootkey_from
0:from ram
1:from emmc
*/
void sprd_get_vboot_key(uint8_t * load_buf,uint8_t *key,uint32_t ubootkey_from)
{
	sprdsignedimageheader * vboot_signheader = 0;

	uint8_t *sechdr_addr = 0;
	uint8_t *cert_addr = 0;
	uint64_t sechdr_offset = 0;

	char *vboot_signed_part = NULL;
	vboot_signed_part = malloc(4096);
	if (vboot_signed_part == NULL) {
		errorf("no enough heap memory for vboot_signed_part\n");
		return;
	}
	memset(vboot_signed_part, 0, 4096);

	sys_img_header *imghdr = (sys_img_header *) load_buf;

	if (imghdr->mMagicNum != IMG_BAK_HEADER ) {
		char partition[32] = {"uboot"};
#ifdef CONFIG_ANDROID_AB
		char *ab_slot = g_env_slot;
		if (ab_slot)
			sprintf(partition, "%s%s", "uboot", ab_slot);
#endif
		if (0 != common_raw_read(partition, (uint64_t)(sizeof(sys_img_header)), 0, load_buf)) {
			errorf("read uboot partition image header fail\n");
			goto fail;
		}
	}

	if (imghdr->mMagicNum != IMG_BAK_HEADER ) {
		errorf("uboot partition has invalid image header\n");
		goto fail;
	} else {
		sechdr_offset = (uint64_t)(imghdr->mImgSize + sizeof(sys_img_header));
	}

	if(ubootkey_from == GET_FROM_EMMC)
	{
		char partition[32] = {"uboot"};
#ifdef CONFIG_ANDROID_AB
		char *ab_slot = g_env_slot;
		if (ab_slot)
			sprintf(partition, "%s%s", "uboot", ab_slot);
#endif
		secf("sechdr_offset is 0x%llx.\n", sechdr_offset);
		if (0 != common_raw_read(partition, 4096, sechdr_offset, (char*)vboot_signed_part))
		{
			errorf("read uboot partition signed part fail\n");
			goto fail;
		}

		sechdr_addr = vboot_signed_part;
		vboot_signheader = (sprdsignedimageheader *)(vboot_signed_part);
	}
	else
	{
		secf("load_buf is 0x%p.\n", load_buf);
		secf("sechdr_offset is 0x%llx.\n", sechdr_offset);
		sechdr_addr = (load_buf + sechdr_offset);
		secf("sechdr_addr is 0x%p.\n", sechdr_addr);

		vboot_signheader = (sprdsignedimageheader *)(sechdr_addr);
	}

	cert_addr = sechdr_addr + (vboot_signheader->cert_offset - sechdr_offset);

	secf("sechdr_addr: %p. cert_addr: %p. \n", sechdr_addr, cert_addr);
	secf("sechdr_offset is 0x%llx, sechdr_addr->cert_offset is 0x%llx.\n", sechdr_offset, vboot_signheader->cert_offset);

	if (vboot_signheader->cert_size != sizeof(sprd_keycert_v2)){
		sprd_keycert_v3 *vboot_cert = (sprd_keycert_v3 *)cert_addr;
		dumpHex("cert_key", vboot_cert->hash_key, SPRD_RSA4096PUBK_HASHLEN);

		sec_memcpy(key, vboot_cert->hash_key, SPRD_RSA4096PUBK_HASHLEN);
	} else {
		sprd_keycert_v2 *vboot_cert = (sprd_keycert_v2 *)cert_addr;
		dumpHex("cert_key", vboot_cert->hash_key, SPRD_RSA4096PUBK_HASHLEN);

		sec_memcpy(key, vboot_cert->hash_key, SPRD_RSA4096PUBK_HASHLEN);
	}
fail:
	if (NULL != vboot_signed_part)
		free(vboot_signed_part);
	return;
}
```

---

## Patch-Pre-Verification_postrom

Boot modified SPL/FDL1 on device with (affected) postrom.
