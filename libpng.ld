/*
 * Linker script for the CactOS shared libpng (libpng.so).
 *
 * Fixed base 0x76800000 — the slot after libpangocairo.so in the loader's
 * font/text slab; the whole address map, and why a base is needed at all, is in
 * CactLibc ldso/ldso.h.  CactOS maps every image at its link-time address
 * (bias 0), so this base only has to be disjoint from every other image and
 * below the kernel mmap window.
 *
 * The `.rela.*` names are the x86-64 ones; the `.rel.*` pair is kept so a
 * relocatable built by an older toolchain still lands in a named section rather
 * than an orphan one.  The TLS sections are named though libpng has no per-thread
 * state today: an unnamed `.tdata`/`.tbss` would be laid down at the same
 * address as any other orphan section.
 */

SECTIONS {
    . = 0x76800000;

    .dynamic   : { *(.dynamic) }
    .hash      : { *(.hash) }
    .gnu.hash  : { *(.gnu.hash) }
    .dynsym    : { *(.dynsym) }
    .dynstr    : { *(.dynstr) }
    .rela.dyn  : { *(.rela.dyn) }
    .rela.plt  : { *(.rela.plt) }
    .rel.dyn   : { *(.rel.dyn) }
    .rel.plt   : { *(.rel.plt) }

    .init      : { *(.init) }
    .plt       : { *(.plt) }
    .text      : { *(.text .text.*) }
    .fini      : { *(.fini) }

    .rodata    : { *(.rodata .rodata.*) }
    .eh_frame  : { *(.eh_frame) }

    . = ALIGN(0x1000);
    .data.rel.ro : { *(.data.rel.ro .data.rel.ro.*) }
    .init_array : { KEEP(*(SORT_BY_INIT_PRIORITY(.init_array.*))) KEEP(*(.init_array)) }
    .fini_array : { KEEP(*(SORT_BY_INIT_PRIORITY(.fini_array.*))) KEEP(*(.fini_array)) }
    .data      : { *(.data .data.*) }
    .got       : { *(.got) }
    .got.plt   : { *(.got.plt) }
    .tdata     : { *(.tdata .tdata.*) }
    .tbss      : { *(.tbss .tbss.*) }
    .bss       : { *(.bss .bss.*) *(COMMON) }
}
