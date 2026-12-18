OUTPUT_FORMAT("elf64-littleaarch64")
OUTPUT_ARCH(aarch64)
ENTRY(_start)
SECTIONS
{
. = 0x20250;
.text : { *(.text*) }
PROVIDE(label_init = 0);
PROVIDE(label_patch = 0x202c0);
}
