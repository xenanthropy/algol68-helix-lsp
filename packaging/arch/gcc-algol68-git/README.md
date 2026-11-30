# gcc-algol68-git

An Arch Linux PKGBUILD for **ga68**, the GNU Algol 68 compiler, built from
GCC's development branch.

Arch's `gcc` package doesn't enable the Algol 68 front end, and `algol68g` in
the repositories is Algol 68 *Genie*, a separate interpreter. This package
builds just what ga68 needs:

- only the C and Algol 68 front ends (C is required by GCC's build), with no
  three-stage bootstrap: roughly 45 minutes on 4 cores;
- installed under `/opt/gcc-algol68`, so it never touches the system GCC;
- `/usr/bin/ga68` is a two-line wrapper that adds an rpath when linking, so
  programs you build find this compiler's runtime libraries (`libga68`, and
  its own `libgcc_s`) without them going on the system-wide library path,
  where they could shadow Arch's `libgcc`.

## Building

```bash
cd packaging/arch/gcc-algol68-git
makepkg -si
```

The first run clones the whole GCC repository (a few GB, once). `makepkg`
keeps the clone next to the PKGBUILD, so later builds only fetch new commits.
If `gcc.gnu.org` is slow, change `source` to the GitHub mirror noted in the
PKGBUILD.

## Updating

Run `makepkg -si` again whenever you want the latest Algol 68 changes. The
version (`17.0.0.r<commits>.g<hash>`) is worked out from the checkout.

## Using it

```bash
ga68 hello.a68 -o hello && ./hello
```

For algol68-ls diagnostics nothing else is needed: `/usr/bin/ga68` is on your
`PATH`.
