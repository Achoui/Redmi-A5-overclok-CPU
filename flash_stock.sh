#!/system/bin/sh
dd if=/data/local/tmp/sml-pristine.bin of=/dev/block/by-name/sml_a bs=4096
dd if=/data/local/tmp/sml-pristine.bin of=/dev/block/by-name/sml_b bs=4096
sync
echo "== md5 particiones =="
md5sum /dev/block/by-name/sml_a /dev/block/by-name/sml_b
echo "== stock restaurado =="
