# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 CactOS Project

# ==============================================================================
# CactLibpng-x86_64 — libpng for CactOS userspace
# ==============================================================================
#
# The upstream tree is carried verbatim (see UPSTREAM.md); this build is the
# Cact addition.  It compiles libpng's fifteen core objects against CactLibc and
# zlib (both already staged) and links
#
#   build-meson/libpng.so   shared, fixed base 0x76800000 (libpng.ld)
#   build-meson/libpng.a    static, PIC objects
#
# The port is the dependency step before gdk-pixbuf in the sway stack:
# gdk-pixbuf's PNG loader needs libpng, and libpng needs nothing beyond the zlib
# port already in the tree.
#
#   meson setup build-meson --cross-file cross/x86_64-cact-clang.ini
#   ninja -C build-meson            # libpng.so + libpng.a
#   ninja -C build-meson stage      # libpng.so + png.h/pngconf.h/pnglibconf.h
#   ninja -C build-meson pkg        # repo/libpng-<ver>.cpkg
# ==============================================================================

project('cact-libpng', 'c',
  version: '1.6.59',
  meson_version: '>=1.0.0',
  default_options: [
    'c_std=gnu99',
    'warning_level=0',            # libpng is vendored; -w below, as for zlib
    'buildtype=plain',
    'b_staticpic=false',
  ])

fs = import('fs')
bash = find_program('bash')
ld = find_program('ld')
python3 = find_program('python3')

src_root = meson.project_source_root()

# Path options are relative to this repo's root unless absolute.
_cactlib = get_option('cactlib')
cactlib = _cactlib.startswith('/') ? _cactlib : src_root / _cactlib
_lr_lib = get_option('lr_lib')
lr_lib = _lr_lib.startswith('/') ? _lr_lib : src_root / _lr_lib
_cpkg_py = get_option('cpkg_py')
cpkg_py = _cpkg_py.startswith('/') ? _cpkg_py : src_root / _cpkg_py

cactlib_inc = cactlib / 'include'
lr_inc = lr_lib / 'include'
clibc_so = cactlib / 'build-meson' / 'clibc.so'
libz_so = lr_lib / 'libz.so'

if not fs.is_dir(cactlib_inc)
  error('CactLibc headers not found at ' + cactlib_inc +
        '  —  checkout the sibling repo or pass -Dcactlib=<path>')
endif
if not fs.is_file(libz_so)
  error('libz.so not found at ' + libz_so +
        '  —  build the sibling CactZlib port first')
endif

# pnglibconf.h is what upstream's `configure`/CMake normally writes from the DFA
# descriptor.  The prebuilt form shipped in scripts/ is byte-for-byte the full
# feature set, so the port just places it on the include path: with -nostdlibinc
# and no -DHAVE_CONFIG_H, <config.h> is never pulled in and libpng builds with no
# build-system support beyond pnglibconf.h (see the comment in pngpriv.h).
pnglibconf = configure_file(output: 'pnglibconf.h',
  input: 'scripts/pnglibconf.h.prebuilt', copy: true)

libpng_srcs = files(
  'png.c', 'pngerror.c', 'pngget.c', 'pngmem.c', 'pngpread.c', 'pngread.c',
  'pngrio.c', 'pngrtran.c', 'pngrutil.c', 'pngset.c', 'pngtrans.c', 'pngwio.c',
  'pngwrite.c', 'pngwtran.c', 'pngwutil.c',
)

# libpng is vendored, so its warnings stay out of the CactOS build log (-w, as
# the kernel tree does for zstd and as the zlib port does).  -D__CACT__ marks a
# CactLibc target.  The ARM/Intel/LoongArch/MIPS/PowerPC/RISC-V SIMD files are
# not built: the prebuilt pnglibconf.h leaves every *_OPT at 0, so only the
# portable C paths compile.
libpng_c_args = [
  '-ffreestanding', '-fno-stack-protector', '-nostdlib', '-nostdlibinc',
  '-D__CACT__', '-w',
  '-isystem', cactlib_inc, '-isystem', lr_inc,
]

libpng_a = static_library('png', libpng_srcs,
  c_args: libpng_c_args,
  include_directories: include_directories('.'),
  pic: true)

# Same link shape as clibc.so / libz.so: ld -shared against a script that pins
# the base.  clibc.so and libz.so are named on the line so the image records the
# NEEDED entries its symbols resolve through (libz.so for the deflate/inflate
# code, clibc.so for the C library).
libpng_so = custom_target('libpng-so',
  input: libpng_a,
  output: 'libpng.so',
  command: [ld, '-m', 'elf_x86_64', '-shared', '-nostdlib',
            '--hash-style=both', '-soname=libpng.so',
            '-T', src_root / 'libpng.ld', '-o', '@OUTPUT@',
            '--whole-archive', libpng_a, '--no-whole-archive',
            clibc_so, libz_so],
  depend_files: files('libpng.ld'),
  build_by_default: true)

# ------------------------------------------------------------------------------
# Stage into the image tree and build the package
# ------------------------------------------------------------------------------

# LocalRepo lib/ is what the image packer turns into /usr/lib, and lib/include
# into /usr/include (see LocalRepoCactOS tools/pack_localbinrepo.py).
include_dir = lr_lib / 'include'

run_target('stage',
  command: [bash, '-c',
            'set -e; mkdir -p "' + lr_lib + '" "' + include_dir + '"; ' +
            'cp -f "$1" "' + lr_lib + '/libpng.so"; ' +
            'cp -f "$2" "' + include_dir + '/png.h"; ' +
            'cp -f "$3" "' + include_dir + '/pngconf.h"; ' +
            'cp -f "$4" "' + include_dir + '/pnglibconf.h"',
            'bash', libpng_so, files('png.h'), files('pngconf.h'), pnglibconf])

# A directory package (see CactPkg docs/FORMAT.md) whose payload fills
# pkg/libpng/ and is turned into a .cpkg by CactPkg's host tool.  The payload
# installs under /usr — cactpkg's default prefix /usr/local is not on ld.so's
# search path.
pkg_src = src_root / 'pkg' / 'libpng'
pkg_repo = src_root / 'repo'

run_target('pkg',
  command: [bash, '-c',
            'set -e; ' +
            'rm -f "$2"/*.cpkg; rm -rf "$1/payload"; mkdir -p "$1/payload/lib" "$1/payload/include" "$2"; ' +
            'cp -f "$3" "$1/payload/lib/libpng.so"; ' +
            'cp -f "$4" "$1/payload/include/png.h"; ' +
            'cp -f "$5" "$1/payload/include/pngconf.h"; ' +
            'cp -f "$6" "$1/payload/include/pnglibconf.h"; ' +
            python3.full_path() + ' "$7" build "$1" --repo "$2"; ' +
            python3.full_path() + ' "$7" index "$2"',
            'bash', pkg_src, pkg_repo, libpng_so, files('png.h'), files('pngconf.h'),
            pnglibconf, cpkg_py])
