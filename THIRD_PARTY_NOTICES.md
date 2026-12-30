# Third-party notices

Zonu's own code, pictures and sounds are under the [MIT licence](LICENSE), `SPDX-License-Identifier: MIT`. This file lists the work of others that
Zonu is built with or that lies in this repository. Their notices stay with every copy. It is kept by hand and stands in for a software bill of materials (SBOM);
the exact versions, commits and BLAKE3 hashes of Zonu's packages are in [package.lock](package.lock).

| Work | Where | Licence (SPDX) |
| --- | --- | --- |
| [Blood](https://github.com/anomalyco/blood) 0.0.26: runtime, standard library, and the packages `abi`, `audio`, `color`, `gpu`, `image`, `motion`, `svg`, `ui`, `ui.app`, `ui.authority`, `ui.desktop`, `ui.doc`, `ui.handoff`, `ui.render_plan`, `ui.tokens`, `xml` | in the app | `MIT` |
| Unicode data, in Blood's standard library | in the app | `Unicode-3.0` |
| Zstandard, in Blood's `std/compress/deflate` | in the app | `BSD-3-Clause` |
| libdeflate, in Blood's `std/compress/deflate` | in the app | `MIT` |
| FDLIBM, in Blood's `std/math` | in the app | `LicenseRef-FDLIBM` |
| Żmij, in Blood's `std/text` | in the app | `MIT` |
| Dragonbox, in Blood's `std/text` | in the app | `Apache-2.0 WITH LLVM-exception` |
| image-rs, in Blood's `pkg/image` | in the app | `MIT` |
| Ghostty, in Blood's `pkg/ui/tokens` | in the app | `MIT` |
| [Figtree](https://github.com/erikdkennedy/figtree) | `site/fonts/figtree.woff2`, on the website and in its pictures | `OFL-1.1` |
| [Caveat](https://github.com/googlefonts/caveat) | `site/fonts/caveat.woff2`, on the website | `OFL-1.1` |
| [Contributor Covenant](https://www.contributor-covenant.org) 2.1 | `CODE_OF_CONDUCT.md`, unchanged except for the contact | [`CC-BY-4.0`](https://creativecommons.org/licenses/by/4.0/) |

"In the app" means that Zonu uses the package it belongs to. Not every part has to end up in the program.

The entries from Zstandard to Ghostty are taken from [Blood's own notices](https://github.com/anomalyco/blood/blob/v0.0.26/THIRD-PARTY-NOTICES.md) at the version Zonu is
built with. Left out are those for parts that Zonu doesn't use: the terminal, TLS, Brotli, diff and Tree-sitter packages, Linux
and WebAssembly, tests and benchmarks. **When the version of Blood changes, this file has to be compared with Blood's again.**

## Blood

```text
MIT License

Copyright (c) 2026 Anomaly

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## Unicode data

Unicode character data and property tables used by `std/unicode.blood`, `std/unicode_tests.blood`,
`std/url/idna/data.blood`, and `pkg/regex/` are Copyright © 1991-2026 Unicode, Inc.

```text
UNICODE LICENSE V3

COPYRIGHT AND PERMISSION NOTICE

Copyright © 1991-2026 Unicode, Inc.

NOTICE TO USER: Carefully read the following legal agreement. BY
DOWNLOADING, INSTALLING, COPYING OR OTHERWISE USING DATA FILES, AND/OR
SOFTWARE, YOU UNEQUIVOCALLY ACCEPT, AND AGREE TO BE BOUND BY, ALL OF THE
TERMS AND CONDITIONS OF THIS AGREEMENT. IF YOU DO NOT AGREE, DO NOT
DOWNLOAD, INSTALL, COPY, DISTRIBUTE OR USE THE DATA FILES OR SOFTWARE.

Permission is hereby granted, free of charge, to any person obtaining a
copy of data files and any associated documentation (the "Data Files") or
software and any associated documentation (the "Software") to deal in the
Data Files or Software without restriction, including without limitation
the rights to use, copy, modify, merge, publish, distribute, and/or sell
copies of the Data Files or Software, and to permit persons to whom the
Data Files or Software are furnished to do so, provided that either (a)
this copyright and permission notice appear with all copies of the Data
Files or Software, or (b) this copyright and permission notice appear in
associated Documentation.

THE DATA FILES AND SOFTWARE ARE PROVIDED "AS IS", WITHOUT WARRANTY OF ANY
KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT OF
THIRD PARTY RIGHTS.

IN NO EVENT SHALL THE COPYRIGHT HOLDER OR HOLDERS INCLUDED IN THIS NOTICE
BE LIABLE FOR ANY CLAIM, OR ANY SPECIAL INDIRECT OR CONSEQUENTIAL DAMAGES,
OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS,
WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION,
ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THE DATA
FILES OR SOFTWARE.

Except as contained in this notice, the name of a copyright holder shall
not be used in advertising or otherwise to promote the sale, use or other
dealings in these Data Files or Software without prior written
authorization of the copyright holder.
```

## Zstandard — BSD License

The 4 KiB backward-DP match planner in `std/compress/deflate/encode/dp.blood` (`plan_longest`) and
`std/compress/deflate/encode/dispatch.blood` (`deflate_planned`) is re-implemented in Blood from
Meta's Zstandard optimal parser.

- Copyright (c) Meta Platforms, Inc. and affiliates. All rights reserved.
- Licensed under the BSD License (text below), selected from upstream's dual license.
- Source: <https://github.com/facebook/zstd>

## libdeflate — MIT License

The dual-link lazy match search in `std/compress/deflate/encode/mid.blood` (`lazy_probe` and its surrounding
probe, scoring, and two-byte skip logic) is re-implemented in Blood from libdeflate's
`deflate_compress.c`.

- Copyright 2016 Eric Biggers
- Copyright 2024 Google LLC
- Licensed under the MIT License (text below)
- Source: <https://github.com/ebiggers/libdeflate>

## FDLIBM — LicenseRef-FDLIBM

Portions of the following standard-library math files derive from Sun Microsystems' FDLIBM:

- `std/math/special.blood`: `erf` and `erfc` piecewise rational approximation coefficients
  (`s_erf.c`).
- `std/math/exp.blood`: `expm1` range-reduction and kernel constants (`s_expm1.c`), plus `log2` and
  `log10` split constants carried through `musl`.
- `std/math/trig.blood`: `kernel_tan64` degree-27 minimax polynomial coefficients, `pi/4`
  reflection, and reciprocal split (`k_tan.c`), plus the `2/pi` reduction-table bits matching
  `e_rem_pio2.c` in `two_over_pi_times32` and `TWO_OVER_PI64`.
- `std/math/atan.blood`: 4-interval reduction, `(hi, lo)` anchor splits, and polynomial
  coefficients shared by `atan` and `atan2` (`s_atan.c`), plus the `asin_rational64` rational
  approximation coefficients shared by `asin` and `acos` (`e_asin.c`, `e_acos.c`).

License and source:

- Licensed under `LicenseRef-FDLIBM` (Sun Microsystems permissive notices below)
- Source: <https://www.netlib.org/fdlibm/>

1993 notice (SunPro):

```text
Copyright (C) 1993 by Sun Microsystems, Inc. All rights reserved.

Developed at SunPro, a Sun Microsystems, Inc. business.
Permission to use, copy, modify, and distribute this software
is freely granted, provided that this notice is preserved.
```

1993 notice (SunSoft, carried by FDLIBM 5.3 `s_atan.c`, `e_asin.c`, `e_acos.c`, `e_rem_pio2.c`):

```text
Copyright (C) 1993 by Sun Microsystems, Inc. All rights reserved.

Developed at SunSoft, a Sun Microsystems, Inc. business.
Permission to use, copy, modify, and distribute this
software is freely granted, provided that this notice
is preserved.
```

Notice carried by `k_tan.c` (2004 revision):

```text
Copyright 2004 Sun Microsystems, Inc.  All Rights Reserved.

Permission to use, copy, modify, and distribute this
software is freely granted, provided that this notice
is preserved.
```

## Żmij — MIT License

The shortest round-trip IEEE-754 decimal formatting algorithm and power-of-ten table layout in
`std/text/f32.blood` and `std/text/f64.blood` follow Victor Zverovich's Żmij.

- Copyright (c) 2025 Victor Zverovich
- Licensed under the MIT License (text below)
- Source: <https://github.com/vitaut/zmij>

## Dragonbox — Apache License 2.0 with LLVM Exceptions or Boost Software License 1.0

The shorter-interval check for exact powers of two and register layout conventions in
`std/text/f32.blood` and `std/text/f64.blood` follow Dragonbox.

- Copyright 2020-2025 Junekey Jeon
- Dual-licensed under the Apache License, Version 2.0 with LLVM Exceptions or the Boost Software
  License, Version 1.0. Blood uses it under the Apache License, Version 2.0 with LLVM Exceptions
  (the exception is below, the licence is in
  [Blood's notices](https://github.com/anomalyco/blood/blob/v0.0.26/THIRD-PARTY-NOTICES.md#apache-license-20)).
- Source: <https://github.com/jk-jeon/dragonbox>

## image-rs — MIT License or Apache License 2.0

The VP8 loop filters, YUV-to-RGB coefficients, and point upsampling in `pkg/image/` follow
image-rs 0.24.8; `pkg/image/fixtures/` contains synthetic test images generated for this
repository.

- Copyright (c) PistonDevelopers and image-rs contributors
- Licensed under the MIT License (text below) or the Apache License, Version 2.0. Zonu uses it under the MIT License.
- Source: <https://github.com/image-rs/image>

## Ghostty — MIT License

The following tables and vectors are derived from Ghostty / `libghostty-vt` (MIT License):

- `pkg/terminal/subcell.blood`: octant lookup table (also derived from Ghostty v1.3.1).
- `pkg/terminal/host_modes_tests.blood`: Dvorak key-encoding vectors from Ghostty's encoder.
- `pkg/vt/protocol/dcs.blood`: 273-entry `XTGETTCAP` capability table matching `libghostty-vt`
  1.1.0 (270 terminfo entries from `terminfo/ghostty.zig` plus 3 synthetic entries `TN`, `Co`,
  `RGB` from `terminfo/Source.zig`).
- `pkg/vt/protocol/osc_ext.blood`: 782-entry X11 named color table and color parsing matching
  `terminal/color.zig` and `terminal/x11_color.zig`.
- `pkg/ui/tokens/kitty.blood`: 297-entry Kitty graphics protocol Unicode placeholder diacritic
  table, sourced from MIT-licensed `libghostty-vt` 1.1.0 (`terminal/kitty/graphics_unicode.zig`).

- Copyright (c) Mitchell Hashimoto and Ghostty contributors
- Licensed under the MIT License (text below)
- Source: <https://github.com/ghostty-org/ghostty>

## Figtree and Caveat

- Copyright 2022 The Figtree Project Authors (<https://github.com/erikdkennedy/figtree>)
- Copyright 2014 The Caveat Project Authors (<https://github.com/googlefonts/caveat>)

Both are licensed under the SIL Open Font License, Version 1.1. The full texts lie beside the fonts:
[figtree-OFL.txt](site/fonts/figtree-OFL.txt) and [caveat-OFL.txt](site/fonts/caveat-OFL.txt).

## Texts

### MIT License

The MIT License below applies to each component above marked "MIT License", with the copyright
holder and year named in that component's entry:

> Permission is hereby granted, free of charge, to any person obtaining a copy of this software
> and associated documentation files (the "Software"), to deal in the Software without
> restriction, including without limitation the rights to use, copy, modify, merge, publish,
> distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the
> Software is furnished to do so, subject to the following conditions:
>
> The above copyright notice and this permission notice shall be included in all copies or
> substantial portions of the Software.
>
> THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING
> BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND
> NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM,
> DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
> OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

### BSD License (Zstandard)

```text
BSD License

For Zstandard software

Copyright (c) Meta Platforms, Inc. and affiliates. All rights reserved.

Redistribution and use in source and binary forms, with or without modification,
are permitted provided that the following conditions are met:

 * Redistributions of source code must retain the above copyright notice, this
   list of conditions and the following disclaimer.

 * Redistributions in binary form must reproduce the above copyright notice,
   this list of conditions and the following disclaimer in the documentation
   and/or other materials provided with the distribution.

 * Neither the name Facebook, nor Meta, nor the names of its contributors may
   be used to endorse or promote products derived from this software without
   specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE FOR
ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
(INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON
ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
(INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
```

### LLVM exceptions to the Apache License 2.0

> As an exception, if, as a result of your compiling your source code, portions
> of this Software are embedded into an Object form of such source code, you
> may redistribute such embedded portions in such Object form without complying
> with the conditions of Sections 4(a), 4(b) and 4(d) of the License.
>
> In addition, if you combine or link compiled forms of this Software with
> software that is licensed under the GPLv2 ("Combined Software") and if a
> court of competent jurisdiction determines that the patent provision (Section
> 3), the indemnity provision (Section 9) or other Section of the License
> conflicts with the conditions of the GPLv2, you may retroactively and
> prospectively choose to deem waived or otherwise exclude such Section(s) of
> the License, but only in their entirety and only with respect to the Combined
> Software.
