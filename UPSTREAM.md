# Vendored libpng — provenance and the CactOS additions

This repository is the CactOS port of **libpng** (the PNG reference library):
upstream's tree is carried verbatim, and a Meson build links it against CactLibc
and zlib into `libpng.so` (fixed base `0x76800000`, see `libpng.ld`) plus
`libpng.a`.

libpng is the dependency step before **gdk-pixbuf** in the sway stack: the
gdk-pixbuf PNG loader (and cairo's PNG surface, when it is enabled) needs it,
and it needs nothing beyond the zlib port already in the tree.

| | |
|---|---|
| Upstream | <https://github.com/pnggroup/libpng> |
| Ref | tag `v1.6.59` — commit `cd952f49f95bb27154ae77dbb103032d95f6e580` |
| Vendored from | `git clone --depth 1 --branch v1.6.59` (shallow) |
| Branch | `cact` (the vendored tree + the Cact commits) |
| Sync tool | `./sync.sh` (cactsync, rebase onto a newer `v1.6.*` tag) |

Nothing under `contrib/`, `arm/`, `intel/`, `loongarch/`, `mips/`, `powerpc/`,
`riscv/`, `scripts/` or `projects/` is built or modified; the port only adds the
files listed below and compiles the fifteen core objects upstream's build names.

## Files CactOS adds (all outside upstream's set)

| Path | Role |
|---|---|
| `meson.build` | Builds `libpng.so` / `libpng.a` from the upstream sources |
| `meson_options.txt` | `cactlib`, `lr_lib`, `cpkg_py` paths |
| `libpng.ld` | Fixed-base linker script (`0x76800000`) |
| `cross/x86_64-cact-clang.ini` | The workspace's standard CactOS cross file |
| `pkg/libpng/manifest` | `.cpkg` directory-package manifest |
| `sync.conf`, `sync.sh` | cactsync manifest and entry point |
| `PORTING-x86_64.md` | What "building for CactOS" means here |
| `.gitignore` (appended) | `/build-meson/`, `/repo/`, `/pkg/*/payload/` |

## Deliberate deviations from upstream

1. **Soname is `libpng.so`, not `libpng16.so`.** ld.so (and the libc's
   `dlopen()`) resolve a `DT_NEEDED` name as a plain file under `/usr/lib`, and
   the localbinrepo image packer carries no symlinks, so the usual
   `libpng16.so.16` + `libpng.so` symlink pair is not usable here. One canonical
   file, `libpng.so`, is shipped at `0x76800000`; every CactOS consumer is linked
   against it in-tree.
2. **`pnglibconf.h` is the prebuilt form, not generated.** Upstream's
   `configure`/CMake rewrite `scripts/pnglibconf.h.prebuilt`'s source
   (`scripts/pnglibconf.dfa`) into `pnglibconf.h`. The prebuilt header already
   carries the full feature set, so the port copies it onto the include path. No
   `config.h` is used (`HAVE_CONFIG_H` is not defined), and libpng is documented
   to build without any build-system support beyond `pnglibconf.h` — see the
   comment in `pngpriv.h`.
3. **No SIMD.** The prebuilt `pnglibconf.h` leaves every `PNG_*_OPT` at `0`, so
   only the portable C paths (`pngrutil.c`, `pngrtran.c`) compile; the
   `intel/`, `arm/`, … files are not built.
4. **`-w`.** libpng is vendored third-party code, so its warnings stay out of the
   CactOS build log, exactly as the kernel tree does for zstd and as the zlib
   port does.
5. **zlib is a sibling port, not a subproject.** `pngpriv.h` includes
   `<zlib.h>` from `LocalRepo/lib/include`, and the link records
   `NEEDED=clibc.so,libz.so`.

No upstream source file is edited.
