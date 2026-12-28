## ***gmpz***: Multiple-Precision Integers for Dyalog APL<br><small><small>Dec 2026 Edition (2026-12-28)</small></small>  

* An APL interface to the *GMP* library's ***mpz*** (multiple-precision integer) routines
* Requires **Dyalog APL v20+** (64-bit; developed on v21) and **GMP 6.3+** (`libgmp`)
* Tested on macOS; designed for macOS, Linux, and Windows.

APL's exact integers have some limitations. By default (`⎕FR=645`), you get about 15-16 exact digits; even with decimal floats available (`⎕FR=1287`), your limit is 34 exact digits.  Past those ceilings, arithmetic silently rounds — fine for most work, fatal for number theory, exact combinatorics, and cryptographic prototyping, where the whole point is that every digit is right.

*gmpz* removes the ceiling, allowing operations on *millions* of digits. It wraps *GMP*'s *mpz* multiple precision integers for Dyalog APL: roughly ninety efficient methods covering arithmetic, number theory, bitwise operations, prime numbers, and random number generation. There are also the `∆Z` and `∆ZX` operators, which allow you to manipulate big integers in an APL style(`a +∆Z b`), with an optional reusable destination where efficiency and convenience converge. Core operations run at *GMP* speed; the APL wrappers cost some overhead, quantified clearly in Section 8A and Appendix B.

When *not* to use *gmpz*: when your values fit in native APL integers, native arithmetic is far faster and simpler. *gmpz* is for when they don't fit — or when you can't be sure they will.

## Contents

- [0. Setup & Quick Start](#setup)
- [1. Styles](#styles)
- [2. How `gmpz` Maps C GMP to Dyalog APL](#mapping)
- [3. Creating, Converting & Inspecting Values](#creating)
- [4. Arithmetic, Powers & Roots](#arithmetic)
- [5. Comparisons](#comparisons)
- [6. Bits & Bitwise Logic](#bits)
- [7. Primes, Number Theory & Random Numbers](#primes)
- [8. `∆Z`, An Idiomatic *gmpz* Operator](#delta-z)
  - [8A. `∆ZX`, a Higher-Performing Variant of `∆Z`](#delta-zx)
- [9. Thread Safety & Multi-Core Isolates](#thread-safety)
- [10. Errors](#errors)
- [11. Referenced Constants](#constants)
- [Appendix A: Worked Examples](#appendix-a)
- [Appendix B: Benchmarks](#appendix-b)
- [Appendix C: Direct Calls to GMP's Integer Routines](#appendix-c)
- [Licence](#licence)

<a id="setup"></a>


## **0. Setup & Quick Start**

*gmpz* needs **GMP 6.3 or later** (the method `PrevPrime` binds `mpz_prevprime`, new in 6.3.0; an older library signals `gmpLoadÊ`). You need only the runtime library, not headers or a development package:

- **macOS:** `brew install gmp`
- **Debian/Ubuntu:** `sudo apt install libgmp10` — Ubuntu 24.04 (noble) and later ship 6.3; older releases ship 6.2, which is too old. If `apt` gives you an older *GMP*, build 6.3+ from source (https://gmplib.org) or use a newer distribution.
- **Windows:** install [MSYS2](https://www.msys2.org/), then in an MSYS2 shell: `pacman -S mingw-w64-x86_64-gmp`. That provides `libgmp-10.dll` (in `C:\msys64\mingw64\bin`); put that folder on your `PATH` so the loader can find the DLL by name. Do not download `libgmp-10.dll` from a DLL-download site.

The distribution is a single folder:

```
gmpz/
    gmpz.dyalog      the class
    examples.dyalog  worked examples (Appendix A)
    tests.dyalog     the test suite — run it once to verify your install
    bench.dyalog     the benchmarks (Appendix B)
    Readme.md        this file
    LICENCE          MIT licence (license)
```

Put the `gmpz/` folder where `]load` can see it (your working directory, or a folder on your load path), then `]load gmpz/gmpz` as below.

**Platforms:** developed and tested on macOS. The Windows and Linux paths (library probing, `long` widths) are implemented but, as of this edition, untested by the author — if you run *gmpz* there, a report either way is welcome, and running `tests.dyalog` is the fastest way to find out where you stand.

```apl
     ]load gmpz/gmpz            ⍝ Load gmpz
[*GMPZ*]                         
      a← gmpz.New '123456789'   ⍝ Set a from a base 10 string
      b← 16 gmpz.New 'bee cafe' ⍝ Set b from a base 16 int
      a.Mul b                   ⍝ a← a × b
      ⌷a                        ⍝ See a as base 10 string
24715914589899990
      a.GetInBase 16            ⍝ See a as base 16 string
57cefe4d6e0cd6
```

<a id="styles"></a>

## 1. **gmpz** Styles
### 1A. **gmpz** *class method* style  
```apl 
   ⍝  Simple...
   ⍝  Calculate ¯1+2*128
      a← gmpz.New 2
      a.Pow 128
      ⌷a.Add ¯1
340282366920938463463374607431768211455   
     ¯1+2*128       ⍝ Usual APL: ⎕FR ⎕PP←1287 34
3.402823669209384634633746074317682E38  
   ⍝  Fancy...
   ⍝  Calculate next prime after 2*4096, a rather big number!
      a←(gmpz.New 2).Pow 4096   
      a.NextPrime a 
      ≢⎕← ⌷a                    ⍝ ⌷a: a => base 10 string 
104438888141315250669175271071...436090243804708340403154192097
1234                            ⍝ # of  decimal digits
```

### 1B. **gmpz** `∆Z` *operator* style for an APL "look"
```apl
   ⍝  Simple...
   ⍝  Calculate ¯1+2*128
      ⌷ ¯1+∆Z 2*∆Z 128
340282366920938463463374607431768211455
   ⍝  Fancy...
   ⍝  Calculate next prime after 2*4096, a rather big number!
      a← 2*∆Z 4096              ⍝ Set a to 2*4096 
      ≢⎕← ⌷1○∆Z a               ⍝ (1○∆Z ⍵) returns ⍵.NextPrime 
104438888141315250669175271071...436090243804708340403154192097
1234                            ⍝ # of  decimal digits
```

> <small>In addition to monadic operator `[a] ⍺⍺ ∆Z b`, there's the dyadic operator `[a] ⍺⍺ ∆ZX c⊣ b`. See below.</small>

### 1C. **gmpz** Bit Indexing Support
```apl
       a← gmpz.New '123456789'   ⍝ Set a← string int
   ⍝  Move an mpz integer into APL as a set of bits  
      ⊣bits← a.Bits             ⍝ 647311398 as APL bits
0 1 0 0 1 1 0 1 0 0 1 0 1 0 1 0 0 1 1 0 0 0 0 0 0 1 0 0 1 1 0
   ⍝  Manipulate bits of a in gmpz 
      a.Bit[0 2 4]
0 1 1
      a.Bit[0 2 4]← a.Bit[1 2 3]
      ⌷a
123456772
``` 

> <small>**Notes**</small>
> --- 
> **Terminology**: <small>We'll use the term ***gmpz*** to refer to the internally defined *class* and its services, and the term ***mpz*** to refer to a *multiple-precision integer*.</small>
> <br>**Floating point format `⎕FR`:** <small>Inside the `gmpz` class, `⎕IO ⎕ML ⎕PP ⎕FR ⎕DCT← 0 1 34 1287 0`. Setting `⎕FR← 1287` in your session lets you pass full 64-bit integers up to **2⁶³-1** directly&mdash; that's **16** decimal digits&mdash; without string conversion. Numeric literals are parsed using the `⎕FR` active when code is fixed, so **use strings for large constants in saved code**.</small>

---

<a id="mapping"></a>

## **2. How `gmpz` Maps C GMP to Dyalog APL**

If you already know GMP's `mpz_*` functions, these six conventions explain everything special in the APL wrapper: 

1. **Receiver = Destination**: In the GMP (C-language) library, `mpz_add(c, a, b)` writes `a + b` into `c`. In this APL version, `c` is the receiver: `a c.Add b` overwrites `c` with `a + b`, while `c.Add b` defaults `a` to `c` (`c+← b`).
2. **Chainable (Shy) Aliases**: Mutating methods overwrite `c` in place and return `c` itself, so calls chain without allocating new objects: `c.Copy.SetBit 5` or `(c.Set 5).Inc`. Only `New`, `New0`, `Copy`, `DivRem` and `SqrtRem`, `GcdExt`, `RSNew`, and `∆Z` allocate new objects.
3. **Flexible Operands (`a`, `b`)**: For general arithmetic, comparison, and bitwise methods, operands may be an *mpz* object (used directly, never copied), an APL integer (34 digits if <small>`⎕FR=1287`</small>), or a string (on input, `¯` and `-` are both accepted;  on output, `¯` is returned). Self-aliasing such as `c c.Mul c` is always safe. (Methods wrapping C `unsigned long` parameters &mdash; such as `Pow`, `Fac`, `Bin`, `Fib`, and `Primorial` &mdash; require an APL integer in the range [`0`, `UL_MAX`].)
4. **Native `_ui` / `_si` Fast Paths**: Methods such as `Add`, `Sub`, `Mul`, `Div`, `Pow`, and `Cmp` automatically route to GMP's machine-word routines (`_ui` / `_si`) whenever operands fit in a C `long` (64-bit on Unix/macOS; 32-bit on Windows), avoiding temporary `mpz_t` copies.
5. **APL Semantics Preferred to C Semantics**:
   * `Div`, `Res`, and `ShiftFloor` use **floored** division (toward `¯∞`, matching `⌊⍺÷⍵` and `⍺|⍵`), whereas C's integer divide and right shift truncate toward zero.
   * `Res` takes the modulus on the left (`m c.Res b`, with `0 c.Res b` returning `b`), matching APL's `m|b`.
   * `a Pow ÷n` computes truncated integer `n`-th roots, just as APL `a*÷2` produces a square root. While redundant, `Sqrt` is also provided.
   * Bit indexing (`Bit`, `TestBit`, `SetBit`, `Flip`, `FlipTest`, `Iota`, `Scan`) and `Rand`/`RandB` (and their `∆Z` counterparts) deal with indexing, honouring the caller's `⎕IO`. Everything else is origin-independent.
   * For most methods, when arguments (`a`, `b`) are specified, non-*mpz* objects are converted automatically using pre-allocated temporary *mpz's* for efficiency. Valid objects typically include:
     * *mpz* objects;
     * integer strings (`'¯123'`); 
     * unsigned and signed integers (used directly, in some cases); and
     * *signed* boolean vectors (consisting of ***two*** or more `1`s and `0`s). Watch the signs: `1 1` is the integer `¯1`, `0 1` is  the integer `1`.
6. **Two Styles&mdash; In-Place Methods vs. the `∆Z` operator**:  
   * Use *gmpz* methods (`a c.Add b`) inside loops to avoid the cost of implicit object allocation on every pass; the destination `c` must always be a valid *mpz* object.
   * Use the `∆Z` operator (`a +∆Z b`) for easy-to-use, APL-style expressions. For most operands, `a` and `b` may be any valid object type. `∆Z` and its sister `∆ZX` are described in detail in section **8.** below.

> **Workspace & Resource Cautions**:
> * **Aliases vs. Copies:** `b← a` creates a second reference to the *same* *mpz*; use `b← a.Copy` for an independent object.
> * **Not Saved Across Sessions**: *mpz* objects hold raw C pointers (`⍙ptr`). Never reuse them after `)LOAD`, `)COPY`, `⎕CY`, or `⎕OR`—serialise instead with&mdash;
>
> <small>
>
>   | Methods<br>***To APL***&nbsp;&hArr;&nbsp;***To gmpz*** | APL type | Notes for APL "side" | Modify<br>Ok? |
>   | :---------------------------------- | :---- | :------- | :---: |
>   | <code>f←&nbsp;c.Freeze&nbsp;</code>&hArr;<br>`c.Thaw f` (or `⎕OR ∆Z f`) | `f`: APL int vector | Fastest, compact, good for IPC or binary files. | No! |
>   | <code>b←c.Bits&nbsp;</code>&hArr;<code>&nbsp;c.Bits←b</code> | `b`: APL bool vector | Easy to manipulate bits.<br>Compact but slower to generate. | Yes! |
>   | <code>s←&nbsp;0&nbsp;c.GetInBase&nbsp;62&nbsp;</code>&hArr;<br>`62 c.Set s` | `s`: APL char vector | Easy to share, uses only ASCII characters. Great for text files. | Why? |
>
> </small>
>
> * **Memory Limits**: GMP aborts the active APL process when out of memory. Methods like `Fac`, `Pow`, `Shift`, and `RandB` accept arguments up to `UL_MAX` (2⁶⁴-1 on Unix, 2³²-1 on Windows); a typo like `c.Fac 1E12` will terminate your APL session.

---

> **Deliberate omissions.** Division is floored (`Div`/`DivRem`/`Res`), following APL semantics; there is no truncating (`mpz_tdiv_*`) or ceiling (`mpz_cdiv_*`) family. Porting C code that relies on truncation: take the floored quotient and add 1 when the remainder is non-zero and the operands' signs differ. There is no float input (`mpz_set_d`); construct from strings or integers. There is no vectorised form: vectors of *gmpz* objects work with `¨`, at per-element dispatch cost. `PowM` is **not** constant-time (*GMP*'s `mpz_powm`, not `mpz_powm_sec`); the RSA example in Appendix A is for teaching and prototyping, not production key handling.
>
> **Extending *gmpz*.** `gmpz.RAW` is public: every bound *GMP* routine is callable directly if you need something the method layer doesn't wrap. Adding a method is usually one row in the `RAW` table plus a short method copied from a neighbour (see `_Dyad_` and `Fib` in the source; the class header is the maintainer's manual).

---

<a id="creating"></a>

## **2. Creating, Converting & Inspecting Values**

```apl
   a← gmpz.New0                    ⍝ a set to 0
   b← gmpz.New ' ¯123 456 789 '    ⍝ Blanks ok (exc. after '-¯')
   c← 16 gmpz.New 'bee cafe'       ⍝ Base 16 → 200198910
   d← 2 gmpz.New '10101110'        ⍝ Base 2  → 174
   d.Bits← 0 1 0 1 0 1 1 1 0       ⍝ Two's complement vector → 174
   e← d.Copy                       ⍝ Independent copy of d's data
```

</small>

| Syntax | Result & Notes |
| :--- | :--- |
| <small><code>str←&nbsp;⌷c</code><br><code>str←&nbsp;c.String</code> | Base-10 string of any length (`¯` for negative).<br>`⌷` is APL's ***materialise***. <small>See also `⌷∆Z` and `⍕∆Z`.</small> |
| <small><code>c←&nbsp;gmpz.New0</code> | Create `c`, a *new* *mpz* instance, initialized to `0`. <code>c←&nbsp;⎕NEW&nbsp;gmpz</code> is an alternative syntax. |
| <small><code>c←&nbsp;{base}&nbsp;gmpz.New&nbsp;b</code> | Create instance `c` from object `b`. <small>See `c.Set` for object *types*. Option `base` (`base∊`2…62) is only valid with string right arguments. An alternative syntax is `a← ⎕NEW gmpz (value base)`.</small> |
|<small><code>{c}←&nbsp;{base}&nbsp;c.Set&nbsp;b</code> | Overwrite `c` with `b`; returns `c`. `b` may be an *mpz*, APL integer/whole float (≤34 digits), string (in `base`, default `10`), or boolean vector (≥2 bits, two's complement). <small>`b` must be a string if `base` (`base∊`2…62) is specified.</small> |
| <small><code>c←&nbsp;{dest}&nbsp;gmpz.Coerce&nbsp;b</code> | If `b` is an *mpz* object, sets `c← b` (`c` is an *alias* to `b`). Otherwise,if `dest` is omitted, creates a **new** *mpz* `c← gmpz.New0`, using `c← dest` instead (if defined). Gives `c` the value of `b`. |
| <small><code>d←&nbsp;c.Copy</code> | `d` is an *mpz* copying *mpz* `c` (the expression `d← c` only aliases). <small>Equivalent to `d← gmpz.New c`.</small> |
| <small><code>int←&nbsp;c.Int</code> | `c` as a signed C `long` <small>(64-bit Unix, 32-bit Windows)</small>. Signals `badIntÊ` if out of range. |
| <code>int←&nbsp;c.IntDF</code> | `c` as an APL decimal float with ≤34 digits, *i.e.* in ±(10³⁴−1). Signals `badIntÊ` if larger. |
| <small><code>ok&nbsp;int←&nbsp;c.VFI</code> | Returns `1 n` if `c` fits in 34 decimal digits as a **whole** number<small>, else `0 0`. The result may be a decimal float. Never errors.  (See `c.IntDF`)</small> |
| <small><code>f←&nbsp;c.Float</code> | Approximate IEEE double (`mpz_get_d`, 53-bit precision). Signals `badIntÊ` if `>1024` bits. |
| <small>`b← gmpz.IsMpz obj` | Returns `1` if `obj` is a gmpz; else `0`. <small> `obj` must be in classes 2 or 9.</small>|
| <small><code>frozen←&nbsp;c.Freeze</code><br><code>{d}←&nbsp;d.Thaw&nbsp;frozen</code> | Fastest binary serialization: `Freeze` exports an object to APL without bit-unpacking or base conversion; `Thaw` restores the *value* of `c` in object `d`. <small>Ideal for reliably storing *mpz* objects between sessions and communicating with *isolates* or other processes. `frozen` consists of an integer and an integer vector; do not modify it. Also available via `⎕OR ∆Z`.</small> |
| <small><code>str←&nbsp;{<small>aplMns</small>}&nbsp;c.GetInBase&nbsp;n</code> | `c` as a string in base `n` (2…62). Base 62 is compact and ASCII-safe for text files.<br><small>• If `aplMns=1` (the default), prefixes `'¯'` to negative numbers.<br>• If `aplMns=0`, prefixes `'-'` to negative numbers: `str` is guaranteed to contain only ASCII characters: `'¯',⎕D,⎕A,⎕C ⎕A`.</small> |
| <small><code>str←&nbsp;{base}&nbsp;gmpz.Get&nbsp;b</code> | Convert `b` (any valid type) to a string in `base` (default 10). Always uses `'¯'` with negative numbers. |
| <small><code>int←&nbsp;c.StrLen</code><br><code>int←&nbsp;c.StrLenInBase&nbsp;n</code> | Exact character count in base 10 or base `n` (2…62), including any minus sign, without building the string. |
| <small><code>int←&nbsp;c.BitLen</code> | Minimum two's-complement bit width, *including the sign bit* (`BitLen` of `0` is 1; `BitLen` of `8` is 5 <small>[bits `0 1 0 0 0]`</small>; `BitLen` of `¯8` is 4 <small>[bits `1 0 0 0`]</small>). Equals `≢c.Bits`. |
| <small><code>int←&nbsp;c.Signum</code> | Sign of `c`: `¯1`, `0`, or `1`. |
| <small><code>bool←&nbsp;c.Even</code><br><code>bool←&nbsp;c.Odd</code> | Parity tests for *mpz* `c`. Returns `1` or `0`. |
| <small><code>{c}←&nbsp;c.ImportUnicode&nbsp;s</code><br><code>s←&nbsp;c.ExportUnicode</code> | Transforms an APL char vector (or `⎕UCS` integer vector) into an *mpz* integer via UTF-8, or (in reverse) exports it back to an APL char vector. |
| <small><code>int←&nbsp;c.ptr</code> | Raw C address of the internal (*mpz_t*) pointer. Managed entirely by ***gmpz***. Internal/advanced use only. |
| <small>`c.Attr` | Provides convenient attributes of an *mpz* (here, ⎕IO=0):<br><small>[0] # limbs (ints) &emsp;&emsp;&emsp; [1] signum <br>[2] strlen base 10 &emsp;&emsp;&emsp;[3] bitlen <br>[4] int (⎕DR=326)&emsp;&emsp;&emsp;[5] int (⎕DR=1287) </small><br>`c.Attr[1 3 5]` accesses attributes `1`, `3`, and `5` (when `⎕IO=0`).<br><small><i>Attr is a convenience snapshot, not a fast path:</i> all six attributes are computed on every call; computing the string length [2] and the large (1287) integer [5] elements dominates its cost. For interactive inspection and logging, it is ideal; inside loops, use the individual methods (`Signum`, `BitLen`, `StrLen`, …) and compute only what you need.</small>|
   

---

<a id="arithmetic"></a>

## **4. Arithmetic, Powers & Roots**

```apl
   c← gmpz.New 0
   2 c.Pow 200          ⍝ c ← 2*200
   c.Mul 3              ⍝ c ← c × 3
   1000 c.Res ¯7        ⍝ c ← 1000|c
   c.ShiftFloor c       ⍝ c ← ⌊c ÷ 2*7
   c.Pow ÷2             ⍝ c ← ⌊√c
```

| Syntax | Operation & Notes |
| :--- | :--- |
| <code>{c}← {a}&nbsp;c.Add&nbsp;b</code><br><code>{c}← {a}&nbsp;c.Sub&nbsp;b</code><br><code>{c}← {a}&nbsp;c.Mul&nbsp;b</code> | `c← a + b`<br>`c← a − b`&nbsp;<small>Each uses a fast path when `b` fits in an unsigned long (UL) integer.</small><br>`c← a × b` |
| <code>{c}← {a}&nbsp;c.MulM&nbsp;(b&nbsp;m)</code> | `c← m\|a×b` (uses `Mul` followed by `Res`). Signals `divZÊ` if `m=0`. |
| <code>{c}← a&nbsp;c.AddMul&nbsp;b</code><br><code>{c}← a&nbsp;c.SubMul&nbsp;b</code> | `c +← a×b` or `c -← a×b` (`a` is required). |
| <code>{c}← {a}&nbsp;c.Div&nbsp;b</code> | `c← ⌊a ÷ b` (floored toward `¯∞`, matching APL `⌊a÷b`). Signals `divZÊ` if `b=0`. |
| <code>rem←&nbsp;{a}&nbsp;c.DivRem&nbsp;b</code> | Sets `c← ⌊a÷b` and returns **new** *mpz* `rem← b\|a`. Signals `divZÊ` if `b=0`. |
| <code>{c}← m&nbsp;c.Res&nbsp;b</code> | `c← m\|b` (`m` required). Floored residue (sign follows `m`); `0 c.Res b` returns `b`. |
| <code>{c}← {a}&nbsp;c.DivExact&nbsp;b</code> | `c← a ÷ b`. Fast exact division—valid *only* when `b` divides `a` evenly. Signals `divZÊ` if `b=0`. |
| <code>bool←&nbsp;c.Divisible&nbsp;b</code> | `1` if `b` divides `c`, else `0` (`0` is divisible by `0`). `c` is unchanged. |
| <code>{c}← {a}&nbsp;c.Gcd&nbsp;b</code><br><code>{c}← {a}&nbsp;c.Lcm&nbsp;b</code> | `c← a∨b` (greatest common divisor, `≥0`)<br>`c← a∧b` (least common multiple, `≥0`). |
| <code>{c}← {a}&nbsp;c.Pow&nbsp;n</code> | `c← a*n`. `n` must be an APL **integer** in [`0`, `UL_MAX`]. <small>Powers with larger exponents would likely overrun available memory anyway.</small> |
| <code>{c}← {a}&nbsp;c.Pow&nbsp;÷n</code> | `c← ⌊a*÷n` (`n`-th root, truncated toward `0`). `n` must be a positive integer (`1 ≤ n ≤ UL_MAX`); even roots of negative `a` signal `powNegBaseÊ`. |
| <code>{c}← {a}&nbsp;c.PowM&nbsp;(e&nbsp;m)</code> | Modular Power (`m\|a*e`). Space-efficient. |
| <code>{c}← c.Sqrt</code> | `c← ⌊√c`. Signals `sqrtNegÊ` if `c<0`. |
| <code>{c}← h&nbsp;c.Shift&nbsp;b</code><br><code>{c}← h&nbsp;c.ShiftFloor&nbsp;b</code> | Binary shift `b×2*h` (`h` required, `UL_MAX≥\|h`). Left for `h>0`; right for `h<0`. <small>(`Shift` truncates toward `0`; `ShiftFloor` floors toward `¯∞`).</small> |
| <code>{c}← c.Neg</code><br><code>{c}← c.Abs</code> | `c← −c`. For `c← −b`, write `(c.Set b).Neg`<br>`c← \|c`. |
| <code>{c}← c.Inc</code><br><code>{c}← c.Dec</code> | `c +← 1` <br>`c -← 1` |
| <code>{c}← c.Fac&nbsp;n</code> | `c← !n` for integer `0 ≤ n ≤ UL_MAX` (`facBadÊ` otherwise). |

---

<a id="comparisons"></a>

## **5. Comparisons**

Left argument `{a}` defaults to receiver `c`. If `b` fits in a signed C `long`, GMP's `cmp_si` fast path is used.

| Syntax | APL Equivalent | Returns |
| :--- | :--- | :--- |
| <code>rc←&nbsp;{a}&nbsp;c.Cmp&nbsp;b</code> | `×a − b` | `¯1`, `0`, or `1` |
| <code>rc←&nbsp;{a}&nbsp;c.Lt&nbsp;b</code><br>*Also*: <code>Le</code> &VerticalLine; <code>Eq</code> &VerticalLine; <code>Ne</code> &VerticalLine; <code>Ge</code> &VerticalLine; <code>Gt</code> | `a < b`<br>*Also*: `≤`, `=`, `≠`, `≥`, `>` | `0` or `1` |

---

<a id="bits"></a>

## **6. Bits & Bitwise Logic**

All bitwise operations emulate **infinite-width two's complement** notation: non-negative numbers have an infinite prefix of `0` bits; negative numbers, an infinite prefix of `1` bits. By default, bit operations return the *minimum* number of bits required. 

The `Bit` method allows you to access one or more specific bits in an *mpz* object, with the lowest positive index referencing the *least-significant* bit and the least negative index `¯1` referencing the *most significant bit*, the sign bit.
Positive bit indices honor the caller's `⎕IO`; negative indices always start at `¯1` and move *down*.

```apl
   ⎕IO← 0                 ⍝ 
   a← ⎕NEW gmpz 15        ⍝ 1111₂
   a.Bit[0 1 2]← 0        ⍝ a is now 8 (1000₂).  
   a.Bit[0 1 2]← 1 0 1    ⍝ a is now 13 (1101₂)
   a.Bits                 ⍝ (MSB / sign bit first)
0 1 1 0 1
   a.Bit[¯1]              ⍝ What's the sign bit?
0                         ⍝ 0, positive.
```

| Syntax | Meaning |
| :--- | :--- |
| <code>bits←&nbsp;c.Bit[ixs]</code><br><code>c.Bit[ixs]←&nbsp;vals</code> | **LSB first**. *Retrieves* or *sets* **one or more** bits of `c` following (extended) APL indexing conventions. Positive indices select bits from the least significant bit, bit `⎕IO`, up; negative indices (an extension) address from the most significant (sign) bit to the least: `c.Bit[¯1]` is the sign bit. Setting bits ***past*** `c.BitLen` is valid and will grow `c` if not redundant. <small>See examples at `Bits`.</small> |
| <code>bits←&nbsp;c.Bits</code><br><code>c.Bits←&nbsp;bits</code> | **MSB first**. *Retrieves* or *sets* **all** the bits of `c` as if a two's-complement number with the most-significant (sign) bit first:<br><small>`c.Bits← 1` sets `c` to `¯1`; `a.Bits← 0 1 0 0 1` sets `c` to `9`.<br>`c.Bits ≡ ⌽c.Bit[⍳c.BitLen]` `⋄` `c.Bits[⎕IO] ≡ c.Bit[¯1]`</small> |
| <code>bits←&nbsp;c.ExportBits&nbsp;w</code><br><code>{c}←&nbsp;c.ImportBits&nbsp;bits</code> | Export exactly `w` sign-extended bits (`w=0` uses `BitLen`, the minimum), or import bits (same as `c.Bits← bits`, returning `c`). |
| <code>{c}←&nbsp;{a}&nbsp;c.And&nbsp;b</code><br><code>{c}←&nbsp;{a}&nbsp;c.Or&nbsp;b</code><br><code>{c}←&nbsp;{a}&nbsp;c.Xor&nbsp;b</code> | Bitwise `a ∧ b`<br>Bitwise `a ∨ b`<br>Bitwise `a ≠ b`<br><small>`∆Z` forms: `a ∧∘⊥∆Z b`, `a ∨∘⊥∆Z b`, `a ≠∘⊥∆Z b` (see §8).</small> |
| <code>{c}←&nbsp;c.Com</code> | Bitwise ***not***: `¯1 − c`.<br><small>`∆Z` forms: `~∆Z b` and `~∘⊥∆Z b` (see §8).</small> |
| <code>n←&nbsp;c.PopCount</code><br><code>n←&nbsp;{a}&nbsp;c.HamDist&nbsp;b</code> | Count of `1` bits in `c`, or Hamming distance between `a` and `b`. Returns `gmpz.INFINITY` (`UL_MAX`) when infinite (`c<0` for `PopCount`, or differing signs for `HamDist`). |
| <code>bit←&nbsp;{a}&nbsp;c.TestBit&nbsp;n</code> | Read bit `n` of `a` (`⎕IO`-sensitive). Returns `0` or `1`. |
| <code>{c}←&nbsp;c.SetBit&nbsp;n&nbsp;[val]</code> | Set bit `n` of `c` to `val` (`0` or `1`, default `1`; `⎕IO`-sensitive). Returns `c` for easy chaining. |
| <code>{c}←&nbsp;c.Flip&nbsp;n</code><br><code>bit←&nbsp;c.FlipTest&nbsp;n</code> | Toggle bit `n` of `c` (`⎕IO`-sensitive). `Flip` returns `c`; `FlipTest` returns the bit's ***new*** value (`0`/`1`). |
| <code>pos←&nbsp;{a}&nbsp;c.Iota&nbsp;bit</code><br><code>pos←&nbsp;{a}&nbsp;c.Scan&nbsp;(start&nbsp;bit)</code> | Lowest index (`≥ ⎕IO`, or `≥ start`) matching `bit∊0 1`, honoring `⎕IO`. Returns `gmpz.INF` (<small>`gmpz.UL_MAX`, unadjusted for `⎕IO`</small>) if none exists. |

---

<a id="primes"></a>

## **7. Primes, Number Theory & Random Numbers**

<small>

```apl
   c← gmpz.New 100
   c.NextPrime c      ⍝ c ← 101
   c.ProbabPrime 0    ⍝ 0 means 24 reps; p(error) < 3.55E¯15  
2                     ⍝ 2: definitely prime
   gmpz.RandSeed 42   ⍝ Seed for shared RNG (0: from system entropy)
   ⌷c.RandB 64        ⍝ Uniform in [⎕IO, ⎕IO-1+2⁶⁴]
```

</small>

| Syntax | Meaning |
| :--- | :--- |
| <code>rc←&nbsp;c.ProbabPrime&nbsp;reps<br>rc←&nbsp;c.ProbabPrime&nbsp;0</code> | Miller-Rabin primality test. `reps` a non-neg integer.<br>Returns:&nbsp;&nbsp;&nbsp; `2` (definitely prime) &nbsp;&nbsp;&nbsp; `1` (probably prime) &nbsp;&nbsp;&nbsp; `0` (composite).<br><small>`24` reps (the default when `0`) has a likelihood of error \< *3.55 × 10⁻¹⁵*.<br>Suggested reps between 15 and 50.</small>|
| <code>{c}←&nbsp;c.NextPrime&nbsp;b</code><br><code>{c}←&nbsp;c.PrevPrime&nbsp;b</code> | Set `c` to the next prime `> b` or greatest prime `<b` (GMP 6.3+). `PrevPrime` signals `noPrevPrimeÊ` if `b ≤ 2`. |
| <code>(c&nbsp;rc)←&nbsp;c.PrevPrime2&nbsp;b</code> | Like `PrevPrime`, returning `(c rc)` where `rc` is `2`/`1` (or `0` with `c` meaningless when `b ≤ 2`). Never errors. |
| <code>{c}←&nbsp;{a}&nbsp;c.PowM&nbsp;(e&nbsp;m)</code> | `c← m\|a*e` (modular exponentiation; `e` and `m` may be any size `gmpz`/int/string). Signals `divZÊ` if `m=0`; `powÊ` if `e<0` or `m<0`. |
| <code>rc←&nbsp;{a}&nbsp;c.Invert&nbsp;m</code> | Sets `c← a⁻¹ mod m` and returns `1` if the inverse exists, else `0` (`c` meaningless). Signals `divZÊ` if `m=0`; `powÊ` if `m<0`. |
| <code>rc←&nbsp;{a}&nbsp;c.Jacobi&nbsp;b</code> | Jacobi symbol `(a/b)` → `¯1`, `0`, or `1`; `c` is unchanged. `b` must be odd (`badAplÊ` if even). |
| <code>bool←&nbsp;{a}&nbsp;c.Congruent&nbsp;(b&nbsp;m)</code> | `1` if `a ≡ b (mod m)`, else `0` (for `m=0`, tests `a=b`). `c` is unchanged. |
| <code>{c}←&nbsp;{n}&nbsp;c.Bin&nbsp;k</code> | Binomial coefficient `C(n, k)` (`n` may be negative; integer `0 ≤ k ≤ UL_MAX`). APL's `k!n` is `n c.Bin k`. |
| <code>{c}←&nbsp;c.Fib&nbsp;n</code><br><code>{c}←&nbsp;c.Primorial&nbsp;n</code> | `n`-th Fibonacci number (`Fib 0` is 0, `Fib 1` is 1) or product of all primes `≤ n` (integer `0 ≤ n ≤ UL_MAX`). |
| <code>rem←&nbsp;c.SqrtRem&nbsp;b</code> | Sets `c← ⌊√b` and returns **new** *mpz* `rem← b−c*2`. Signals `sqrtNegÊ` if `b<0`. |
| <code>st←&nbsp;{a}&nbsp;c.GcdExt&nbsp;b</code> | Sets `c← a∨b` and returns **new** `gmpz` pair `s t` satisfying `(a×s) + (b×t) = c`. |
| <code>bool←&nbsp;c.IsSquare</code></code> | `1` if `c` is a perfect square (`≥0`). |
| <code>bool←&nbsp;c.IsPower</code> |  `1` if `c` is a perfect power `x*k` (`k>1`), |
| <code>{c}←&nbsp;{rso}&nbsp;c.Rand&nbsp;b</code><br><code>{c}←&nbsp;{rso}&nbsp;c.RandB&nbsp;nbits</code> | Uniform random integer in, respectively:<br>[`⎕IO`, `⎕IO+b-1`], where `b>0`;<br>[`⎕IO`, `⎕IO+¯1+2`<sup>`nbits`</sup>], where (`0≤nbits≤UL_MAX`).<small><br>Honors `⎕IO`. See `RSNew` and `RandSeed` for info on `rso`, a *random state object*.</small> |
| <code>prior← {rso}&nbsp;gmpz.RandSeed&nbsp;seedU8</code> | Initialise the random number generator as a Mersenne Twister from the specified U8 integer or (if `0`) from system entropy. `gmpz.RandSeed 0` is the default. If `{rso}` is not specified, initialises for the class, affecting all `Rand` and `RandB` calls. Returns the `prior` seed value as a string. |
| <code>rso←&nbsp;gmpz.RSNew&nbsp;seedU8</code> | Create an independent random state object `rso` using the U8 integer `seedU8` as its seed (see `RandSeed`). Normally, users will not need a private `rso` object. |

---

<a id="delta-z"></a>

## **8. `∆Z`, An Idiomatic *gmpz* Operator**

`∆Z` wraps `gmpz` methods in standard APL primitive syntax without modifying its operands. `∆Z` comes from mathematics *ℤ* or **Z**, which represents all the integers (from German *Zahlen* "numbers"), *i.e.* even really big ones.
Every `gmpz` result is an *independent object* without side effects, making `∆Z` calls completely thread-safe, at the cost of some overhead. For convenience, `∆Z` is exported into the parent namespace (`##`) when `gmpz` loads. <small>See file **gmpz/examples** for code samples using `∆Z`.</small>

```apl
   x← 2 *∆Z 100      ⍝ New gmpz: 2*100
   10 |∆Z (x +∆Z 5)  ⍝ New gmpz: 10 | (x + 5)
   10 |∆Z >∆Z x      ⍝ New gmpz: 10 | (x + 1)
   7 <∆Z x           ⍝ APL boolean: 1
   ⍕∆Z !∆Z 30        ⍝ Decimal string of≡ !30 <==> ⌷!∆Z 30
```

| Dyadic | Meaning | Monadic | Meaning |
| :--- | :--- | :--- | :--- |
| <code>a&nbsp;+∆Z&nbsp;b</code><br><code>a&nbsp;-∆Z&nbsp;b</code><br><code>a&nbsp;×∆Z&nbsp;b</code> | `a+b`<br>`a−b`<br>`a×b` | <code>-∆Z&nbsp;b</code><br><code>×∆Z&nbsp;b</code> | Negate (`−b`)<br>Signum (`¯1`, `0`, `1`) |
| <code>a&nbsp;÷∆Z&nbsp;b</code> | `⌊a÷b` (floored) | | |
| <code>a&nbsp;÷∘\|∆Z&nbsp;b</code> | <small>Returns 2 *mpz's*:</small><br>`(⌊a÷b) (b\|a)` | | |
| <code>a&nbsp;!∆Z&nbsp;b</code> | <small>APL Binomial:</small> `a!b`<br><small>GMP:</small> `b c.Bin a` | <code>!∆Z&nbsp;b</code> | Factorial `!b`<br>where `0≤ b ≤UL_MAX` |
| | | <code>?∆Z&nbsp;b</code> | `b>0`: `Rand b`; `b<0`: `RandB \|b`; `b=0`: return seed |
| <code>a&nbsp;*∆Z&nbsp;b</code> | `a*b`<br>`b∊0..UL_MAX`, or `b←÷n` | | |
| <code>a&nbsp;&lt;∆Z&nbsp;b</code><br>`≤ ≥ >`<br>`a =∆Z b`<br>`a ≠∆Z b` | <small>APL Boolean:</small> `a<b`.... <br><small>Likewise</small><br><small>Test equality.</small><br><small>Test inequality</small>| <code>&lt;∆Z&nbsp;b</code><br><code>&gt;∆Z&nbsp;b</code> | Decrement (`b−1`)<br>Increment (`b+1`) |
| | | <code>~∆Z&nbsp;b</code><br><code>~∘⊥∆Z&nbsp;b</code> | Bitwise NOT (`¯1 − b`, `b.Com`).<br><small>The `∘⊥` form matches the dyadic logicals below; plain `~` is the same operation.</small> |
| <code>a&nbsp;∨∆Z&nbsp;b</code><br><code>a&nbsp;∧∆Z&nbsp;b</code> | <small>GCD:</small> `a∨b`<br><small>LCM:</small> `a∧b` | | |
| <code>a&nbsp;∧∘⊥∆Z&nbsp;b</code><br><code>a&nbsp;∨∘⊥∆Z&nbsp;b</code><br><code>a&nbsp;≠∘⊥∆Z&nbsp;b</code><br><br><br><br><br> | <small>Bitwise (logical) AND:</small> `a∧b` (`c.And`)<br><small>Bitwise OR:</small> `a∨b` (`c.Or`)<br><small>Bitwise XOR:</small> `a≠b` (`c.Xor`)<br><small>The `∘⊥` distinguishes the logical operations from plain `∨`/`∧` (GCD/LCM) and plain `≠` (comparison, above). Two's-complement, infinite sign extension, as in §6.</small> | | |
| <code>a&nbsp;\|∆Z&nbsp;b</code> | Residue `a\|b` (`a` is modulus) | <code>\|&thinsp;∆Z&nbsp;b</code> | Absolute value |
| <code>a&nbsp;⌽∆Z&nbsp;b</code> | Binary shift `b` by `a` bits (`Shift`). <small>Equiv. to `b×2*a`.</small> |||
| <code>a&nbsp;⌈∆Z&nbsp;b</code><br><code>a&nbsp;⌊∆Z&nbsp;b</code> | Max `a⌈b`<br>Min `a⌊b` | | |
| <code>a&nbsp;⊥∆Z&nbsp;b</code> | Decode <small>string `b` in base `a` into a new *mpz*:</small> <br>`a gmpz.New b` | <code>⊥∆Z&nbsp;b</code> | Decode <small>base-10 `b` into a new *mpz*:</small><br>`gmpz.New b` |
| | | <code>⍎∆Z&nbsp;b</code> | Convert to ≤34-digit APL int.<br><small>See `IntDF`.</small> |
| | | <code>⎕VFI&nbsp;∆Z&nbsp;b</code> | <small>See `VFI`.</small>
| <code>a&nbsp;⊤∆Z&nbsp;b</code><br><code>a&nbsp;⍕∆Z&nbsp;b</code> | Encode/format <small>`b` as an APL string in base `a`:</small> `a gmpz.Get b`</small> | <code>⊤∆Z&nbsp;b</code><br><code>⍕∆Z&nbsp;b</code> | Encode/format <small>`b` as a base-10 APL string</small><br>`gmpz.Get b`|
| <small><br><code>m&nbsp;\|∘×∆Z&nbsp;(a&nbsp;b)</code><br><code>a&nbsp;×∘\|∆Z&nbsp;(b&nbsp;m)</code> | Modular product (`MulM`)<br><small>APL Style:</small> `m\|a×b`<br><small>GMP Style:</small> `(a×b)\|⍨m` | | |
| <small><br><code>m&nbsp;\|∘*&thinsp;∆Z&nbsp;(b&nbsp;e)</code><br><code>a&nbsp;\*∘\|&thinsp;∆Z&nbsp;(b&nbsp;m)</code> | Modular power (`PowM`)<br><small>APL Style:</small> `m\|b*e`<br><small>GMP Style:</small> `(a*b)\|⍨m` | | |
| <small><code>a&nbsp;+∘×∆Z&nbsp;(b1&nbsp;b2)</code><br><code>a&nbsp;-∘×∆Z&nbsp;(b1&nbsp;b2)</code> | <small>AddMul:</small> `a + b1×b2`<br><small>SubMul:</small> `a − b1×b2` | | |
| | | <code>⎕UCS&nbsp;∆Z&nbsp;b</code> | `gmpz` ↔ Unicode string via UTF-8 |
| | | <code>⎕OR&nbsp;∆Z&nbsp;b</code> | `gmpz` ↔ Frozen array<br><small>(`Freeze` / `Thaw`)</small> |
| <code>a&nbsp;⍳∆Z&nbsp;i</code> | Lowest bit index of `a` equal to `i` (`UL_INF` if none) | | |
| <code>a&nbsp;⌷∆Z&nbsp;b</code> | `b.Bit[a]`: Bit `a` of `b` | <code>⌷∆Z&nbsp;b</code> | `b.Bits`: Two's-complement bit vector |
| <code>a&nbsp;≢∆Z&nbsp;b</code> | Base-`a` string length of `b` <small>(`StrLenInBase`)</small>. <small> To compare equality, see `a =∆Z b`. |<code>≢∆Z&nbsp;b</code> | Base-10 string length of `b` (`b.StrLen`). |
| <code>a&nbsp;○&thinsp;∆Z&nbsp;b</code> | `a=1`: next prime `p>b`<br>`a=¯1`: prior prime `p<b`<br>`a=0`: `ProbabPrime b` | <code>○&thinsp;∆Z&nbsp;b</code> | Is `b` a prime?<br><small>`2`=*yes*, `1`=*probably*, `0`=*nope*</small> |
|<code>a&nbsp;⎕AT&thinsp;∆Z&nbsp;b</code>| Return attributes `a` of `b` (`a` one or more attribute indices).<small> See `b.Attr`</small> |<code>⎕AT&thinsp;∆Z&nbsp;b</code>| Return all attributes of *mpz*&nbsp;`b`.|

<a id="delta-zx"></a>

### **8A. `∆ZX`, a Higher-Performing Variant of `∆Z`**

`∆ZX` is a variant of  `∆Z`, *viz.* `∆Z`<small>e</small></small>`X`<small>tended</small></small>. 

| Syntax | Details | Example |
| :----- | :------: | :------ | 
| `r← a op ∆ZX c⊢ b`<br>`r← a (op ∆ZX c) b` | `c` <small>(a *gmpz* object)</small> | `r← 10 *∆ZX c⊢ 3`<br>`r← 10 (*∆ZX c) 3` |

`∆ZX` requires a right operand `c`, which is a *gmpz* object used in place of any dynamically allocated gmpz object `∆Z` might use. `∆ZX` is otherwise ***identical*** to `∆Z`. It sacrifices a bit of simplicity for performance closer to that of *gmpz* methods:
* <small>`∆ZX`&mdash; across a range of benchmarks&mdash; takes about 1.6 times a direct *method* call for ordinary dyadic operations,  higher (about 3×) only for the cheapest monadic ops (`Neg`, `Inc`, `Com`, `Sqrt`), where there is almost no *GMP* work to hide the dispatch. `RandB`, at 1.93×, is not in that group, and string operands and heavy operations (`PowM`, `NextPrime`) sit near 1.0×, because parsing and *GMP* dominate.
* `∆Z`, which allocates a fresh *mpz* object for many calls, runs 6-7 times a basic *method* call, so reusing a destination with `∆ZX` is often worthwhile. For APL-valued results (`Bits`, `TestBit`, `StrLen`, `ProbabPrime`, `Freeze`, `Signum`, `Attr`) the two operators cost more-or-less the same. </small>



---

<a id="thread-safety"></a>

## **9. Thread Safety & Multi-Core Isolates**

* **Dyalog Threads (`&`)**: Internally-shared scratch buffers, RNG state (`Rand`, `RandB`, `RandSeed`), and `∆Z` expressions are thread-safe, using  Dyalog's `:Hold` where required. If two threads mutate the *same* `gmpz` instance concurrently, the user must guard that instance with `:Hold` or give each thread its own `Copy`.

* **True Multi-Core Parallelism (via Dyalog's `isolate` workspace)**: Dyalog threads multiplex on one OS thread and block during actual *GMP mpz* (`⎕NA`) calls. To run heavy GMP routines (`NextPrime`, `ProbabPrime`, `PowM`, large `Fac`) across multiple CPU cores in separate OS processes, use Dyalog's `isolate` workspace. Here are a few tips: 

  1. Load `gmpz` inside isolates (`workers`) using **`2 workers.⎕FIX`**; with left arg `2`, `⎕FIX` returns the character name `'#.gmpz'`, avoiding forbidden cross-process class references.

  2. **Never pass `gmpz` instances across isolate boundaries**—each isolate has its own address space. Serialize instead via **`c.Freeze`/`c.Thaw…`** (**`⎕OR ∆Z…`**) for fastest binary transfer. You may also use `c.Bits` or *base-62 strings* (`62 c.Get c` or `62 ⍕∆Z c`), depending on your code.

   3. Use threads `&` for fast operations under `5 ms`; use isolates when individual GMP calls take more than `5–10 ms` so multi-core gains outweigh IPC serialization.

> See `gmpz/examples.dyalog` for an example of a computationally-intensive workload that can be spread across a user-specified set of isolates and computational cores.

      
---
      
<a id="errors"></a>

## **10. Errors**
      
Public entry points trap internal failures and re-signal `⎕DMX` at your call site. Set `gmpz.DEBUG← 1` to trace allocations/frees of *mpz* objects; `DEBUG` sets each *mpz* object to display with its pointer address (think of it as a unique id), so you can see when each object is allocated and freed. `DEBUG← 2` will also trace when internal or user random state objects (`rso`'s) are allocated or freed. Finally, setting `DEBUG← 2` in the class file before loading will trace the loading (`⎕NA`) of each *mpz* "raw" method (function), as well as showing the allocation of three internal scratchpad *mpz* objects.
      
| Error Name | `EN` | Cause |
| :--- | :---: | :--- |
| `noGmpÊ` | 22 | `libgmp` or `libc` shared library not found |
| `gmpLoadÊ` | 11 | One or more GMP routines failed to bind (GMP `< 6.3`?) |
| `badInitÊ` | 11 | `malloc` or `mpz_init` failed |
| `badAplÊ` | 11 | Non-integer/vector APL value, `>34` digits, even `b` in `Jacobi`, or base outside `2…62` |
| `badObjÊ` | 11 | Invalid integer string or freed/null `gmpz` pointer |
| `badIntÊ` | 11 | Too big for target APL type (`Int`: C `long`; `IntDF`: 34 digits; `Float`: 1024 bits) |
| `badBitsÊ` | 11 | `Bits← ` or `ImportBits` received non-boolean data |
| `frozLenÊ` | 11 | Object passed to `Thaw` failed a length, shape, or depth check |
| `frozDRÊ` | 11 | Object passed to `Thaw` has an invalid data representation |
| `badBitValÊ` | 11 | Bit value is not `0` or `1` |
| `badBitIxÊ` | 3 | Bit index `<⎕IO` or `>UL_MAX` |
| `baseXtraÊ` | 11 | Left `base` given with a non-string argument |
| `divZÊ` | 11 | Zero divisor or zero modulus (`Div`, `DivRem`, `DivExact`, `MulM`, `PowM`, `Invert`) |
| `powÊ` | 11 | Invalid exponent, root, or negative modulus (`Pow`, `PowM`, `Invert`) |
| `powNegBaseÊ` | 11 | Even root of a negative number |
| `shiftÊ` | 11 | Non-integer shift or `\|h\| >UL_MAX` |
| `facBadÊ` | 11 | Negative, non-integer, or `>UL_MAX` argument to `Fac` |
| `badUInt32Ê` | 11 | Value must be a small non-negative APL integer (e.g. `reps` for `ProbabPrime` beyond the 32-bit range *GMP* accepts) |
| `noPrevPrimeÊ` | 11 | `PrevPrime` called with argument `≤ 2` |
| `propSetÊ` | 11 | Indexed assignment `a.Bits[i]← ` (use `a.Bit[i]← `) |
| `badUIntÊ` | 11 | Argument `<0` or `>UL_MAX` (`Bin`, `Fib`, `Primorial`) |
| `sqrtNegÊ` | 11 | `Sqrt` or `SqrtRem` of a negative number |
| `randÊ` | 11 | Non-positive bound in `Rand` or invalid bit count in `RandB` |
| `randSeedÊ` / `randStateÊ` | 11 | Invalid seed (`<0` or `>UL_MAX`) or RNG state allocation failure |
| `unknownÊ` | 11 | Unsupported primitive glyph passed to `∆Z` |

---

<a id="constants"></a>

## **11. Referenced Constants**

| Constant Name | Value | Notes |
| :--- | :--- | :--- |
| `INFINITY`<br>`INF` | `UL_MAX` | Maximum-possible index.<br>See `Iota`, `Scan`, and `⍳∆Z`. |
| `UL_MAX` | `UI64_MAX` <small>on mac/linux</small><br>`UI32_MAX` <small>on windows</small> | Largest C-<small>language</small> *unsigned* "long integer" |
| `IL_MAX` | `¯1+ 2* 63` <small>on mac/linux</small><br>`¯1+ 2* 31` <small>on windows</small> | Largest C-<small>language</small> *signed* "long integer" |
| `UI64_MAX` | `¯1+ 2* 64` | Largest 64-bit unsigned integer |
| `UI32_MAX` | `¯1+ 2* 32` | Largest 32-bit unsigned integer |
| `I128_MAX` | `¯1+ 10* 34` | 34 decimal digits: largest exact APL integer <small>(`⎕FR=1287`)</small>. |

<a id="appendix-a"></a>

## **Appendix A: Worked Examples** (`gmpz/examples.dyalog`)
      
`gmpz/examples.dyalog` provides three self-contained demonstrations—key generation, Unicode UTF-8 encoding/decoding, modular exponentiation, modular inverse, and parallel prime searches across isolates—using both the method API and `∆Z`: 
      
```apl
      ]load gmpz/examples

   ⍝  Using gmpz in-place methods
      examples.Rsa '🐱 This is a cat 🐱'

   ⍝  Using the primitive-style ∆Z operator       
      examples.Diffie '🐱 This is a cat 🐱'    

   ⍝  Parallel prime searches across isolates
      examples.TestIsos¨ 1 4 6 10
```

<a id="appendix-b"></a>

## **Appendix B: Benchmarks**

<small> 


<b><i>gmpz</i> Method Calls vs. <code>∆ZX</code> vs. <code>∆Z</code> Operators</b><br>
<small> 3 runs were done for each case&mdash; ≥100 ms per run&mdash; on a Macbook Air 2025.</small>

</small>
<small><small>

| Case | Bits | Method µs | ∆ZX µs | ∆Z µs | ∆ZX rel | ∆Z rel |
|---|---:|---:|---:|---:|---:|---:|
| Add gmpz | 64 | 26.37&nbsp;| 35.48&nbsp;| 184.24&nbsp;| 1.346&nbsp;| 6.988&nbsp;|
| Add gmpz | 256&nbsp;| 27.10&nbsp;| 36.46&nbsp;| 184.24&nbsp;| 1.345&nbsp;| 6.799&nbsp;|
| Add gmpz | 4096&nbsp;| 27.51&nbsp;| 36.95&nbsp;| 184.24&nbsp;| 1.343&nbsp;| 6.698&nbsp;|
| Add gmpz | 32768&nbsp;| 28.24&nbsp;| 38.00&nbsp;| 184.90&nbsp;| 1.346&nbsp;| 6.548&nbsp;|
| Add APL int | 4096&nbsp;| 23.23&nbsp;| 32.80&nbsp;| 180.34&nbsp;| 1.412&nbsp;| 7.762&nbsp;|
| Add string | 256&nbsp; |41.67&nbsp; |    49.48&nbsp; |   197.92&nbsp;|   1.188&nbsp;|    4.750&nbsp;|
| Add string  | 4096&nbsp; |    46.88&nbsp; |    49.48&nbsp; |   197.92&nbsp;|   1.056&nbsp; |   4.222&nbsp;|
| Mul gmpz | 64&nbsp;| 28.08&nbsp;| 38.00&nbsp;| 185.87&nbsp;| 1.354&nbsp;| 6.620&nbsp;|
| Mul gmpz | 256&nbsp;| 27.99&nbsp;| 38.00&nbsp;| 192.06&nbsp;| 1.358&nbsp;| 6.860&nbsp;|
| Mul gmpz | 4096&nbsp;| 29.05&nbsp;| 38.74&nbsp;| 189.78&nbsp;| 1.333&nbsp;| 6.532&nbsp;|
| Mul gmpz | 32768&nbsp;| 48.67&nbsp;| 57.29&nbsp;| 205.73&nbsp;| 1.177&nbsp;| 4.227&nbsp;|
| Mul APL int | 4096&nbsp;| 23.52&nbsp;| 33.28&nbsp;| 180.34&nbsp;| 1.415&nbsp;| 7.668&nbsp;|
| Mul string | 4096&nbsp;| 47.28&nbsp;| 56.15&nbsp;| 208.98&nbsp;| 1.188&nbsp;| 4.420&nbsp;|
| Div (b half bits) | 256&nbsp;| 33.94&nbsp;| 43.62&nbsp;| 194.66&nbsp;| 1.285&nbsp;| 5.736&nbsp;|
| Div (b half bits) | 4096&nbsp;| 34.51&nbsp;| 44.19&nbsp;| 201.82&nbsp;| 1.281&nbsp;| 5.849&nbsp;|
| DivRem (quotient) | 4096&nbsp;| 185.22&nbsp;| 201.17&nbsp;| 351.56&nbsp;| 1.086&nbsp;| 1.898&nbsp;|
| Res (mod half bits) | 4096&nbsp;| 30.19&nbsp;| 41.10&nbsp;| 191.41&nbsp;| 1.361&nbsp;| 6.340&nbsp;|
| Gcd | 256&nbsp;| 28.81&nbsp;| 39.39&nbsp;| 189.45&nbsp;| 1.367&nbsp;| 6.576&nbsp;|
| Gcd | 4096&nbsp;| 40.53&nbsp;| 51.11&nbsp;| 199.22&nbsp;| 1.261&nbsp;| 4.916&nbsp;|
| Cmp Lt gmpz | 256&nbsp;| 25.15&nbsp;| 36.78&nbsp;| 185.22&nbsp;| 1.463&nbsp;| 7.366&nbsp;|
| Cmp Lt gmpz | 4096&nbsp;| 25.23&nbsp;| 36.87&nbsp;| 186.20&nbsp;| 1.461&nbsp;| 7.381&nbsp;|
| Cmp Lt string | 4096&nbsp;| 40.04&nbsp;| 54.04&nbsp;| 226.56&nbsp;| 1.350&nbsp;| 5.659&nbsp;|
| Shift left bits/4&nbsp;| 4096&nbsp;| 36.05&nbsp;| 55.34&nbsp;| 175.78&nbsp;| 1.535&nbsp;| 4.876&nbsp;|
| Shift right bits/4&nbsp;| 4096&nbsp;| 24.45&nbsp;| 37.19&nbsp;| 183.92&nbsp;| 1.521&nbsp;| 7.521&nbsp;|
| Pow ^16&nbsp;| 256&nbsp;| 14.32&nbsp;| 28.81&nbsp;| 174.80&nbsp;| 2.011&nbsp;| 12.205&nbsp;|
| Pow 2^100000&nbsp;| 100000&nbsp;| 14.16&nbsp;| 26.69&nbsp;| 174.15&nbsp;| 1.885&nbsp;| 12.299&nbsp;|
| PowM | 256&nbsp;| 49.32&nbsp;| 66.08&nbsp;| 218.10&nbsp;| 1.340&nbsp;| 4.422&nbsp;|
| PowM | 2048&nbsp;| 1325.52&nbsp;| 1338.54&nbsp;| 1497.40&nbsp;| 1.010&nbsp;| 1.130&nbsp;|
| Sqrt | 4096&nbsp;| 13.31&nbsp;| 40.53&nbsp;| 191.73&nbsp;| 3.046&nbsp;| 14.410&nbsp;|
| Neg | 4096&nbsp;| 7.61&nbsp;| 25.88&nbsp;| 174.80&nbsp;| 3.401&nbsp;| 22.973&nbsp;|
| Inc | 4096&nbsp;| 8.46&nbsp;| 29.70&nbsp;| 178.06&nbsp;| 3.510&nbsp;| 21.038&nbsp;|
| Bits export | 256&nbsp;| 97.66&nbsp;| 109.05&nbsp;| 109.38&nbsp;| 1.117* | 1.120&nbsp;|
| Bits export | 4096&nbsp;| 1125.00&nbsp;| 1132.81&nbsp;| 1127.60&nbsp;| 1.007* | 1.002&nbsp;|
| TestBit mid | 4096&nbsp;| 16.19&nbsp;| 33.94&nbsp;| 33.69&nbsp;| 2.095* | 2.080&nbsp;|
| StrLen | 4096&nbsp;| 25.72&nbsp;| 36.46&nbsp;| 35.89&nbsp;| 1.418* | 1.396&nbsp;|
| Fac n | 100&nbsp;| 14.57&nbsp;| 23.80&nbsp;| 170.90&nbsp;| 1.634&nbsp;| 11.732&nbsp;|
| Fac n | 1000&nbsp;| 16.93&nbsp;| 25.96&nbsp;| 175.46&nbsp;| 1.534&nbsp;| 10.365&nbsp;|
| NextPrime | 256&nbsp;| 86.75&nbsp;| 101.89&nbsp;| 251.30&nbsp;| 1.174&nbsp;| 2.897&nbsp;|
| NextPrime | 1024&nbsp;| 4302.08&nbsp;| 4312.50&nbsp;| 4468.75&nbsp;| 1.002* | 1.039&nbsp;|
| ProbabPrime | 1024&nbsp;| 18.72&nbsp;| 28.97&nbsp;| 29.05&nbsp;| 1.548* | 1.552&nbsp;|
| RandB bits | 256&nbsp;| 19.41&nbsp;| 37.35&nbsp;| 179.36&nbsp;| 1.925&nbsp;| 9.241&nbsp;|
| RandB bits | 4096&nbsp;| 19.57&nbsp;| 37.60&nbsp;| 180.01&nbsp;| 1.921&nbsp;| 9.198&nbsp;|
| Lcm | 256&nbsp;| 28.48&nbsp;| 39.63&nbsp;| 182.62&nbsp;| 1.391&nbsp;| 6.411&nbsp;|
| Com (bitwise not) | 4096&nbsp;| 7.83&nbsp;| 28.97&nbsp;| 172.53&nbsp;| 3.699&nbsp;| 22.026&nbsp;|
| AddMul | 4096&nbsp;| 32.71&nbsp;| 60.06&nbsp;| 204.43&nbsp;| 1.836&nbsp;| 6.249&nbsp;|
| MulM | 4096&nbsp;| 56.97&nbsp;| 74.22&nbsp;| 218.75&nbsp;| 1.303&nbsp;| 3.840&nbsp;|
| String export | 4096&nbsp;| 19.69&nbsp;| 46.06&nbsp;| 45.08&nbsp;| 2.339* | 2.289&nbsp;|
| String import | 4096&nbsp;| 19.78&nbsp;| 29.62&nbsp;| 178.39&nbsp;| 1.498&nbsp;| 9.021&nbsp;|
| Freeze | 4096&nbsp;| 17.78&nbsp;| 31.49&nbsp;| 31.58&nbsp;| 1.771* | 1.776&nbsp;|
| Thaw | 4096&nbsp;| 12.33&nbsp;| 27.75&nbsp;| 168.95&nbsp;| 2.251&nbsp;| 13.703&nbsp;|
| Signum | 4096&nbsp;| 11.88&nbsp;| 20.55&nbsp;| 20.71&nbsp;| 1.729* | 1.743&nbsp;|
| Iota bit 0&nbsp;| 4096&nbsp;| 19.45&nbsp;| 38.00&nbsp;| 182.29&nbsp;| 1.954&nbsp;| 9.372&nbsp;|
| Attr | 4096&nbsp;| 46.96&nbsp;| 64.13&nbsp;| 61.20&nbsp;| 1.366* | 1.303&nbsp;|
| PrevPrime | 256&nbsp;| 79.59&nbsp;| 95.21&nbsp;| 238.28&nbsp;| 1.196&nbsp;| 2.994&nbsp;|

µs/op, mean of 3 batches of at least 100 ms (`benchGZ.Go 100`); rel = relative to method (=1).

- Average rel (to method): ∆ZX **1.609**, ∆Z **6.905**
- Geomean rel (to method): ∆ZX **1.529**, ∆Z **5.206**

-------

</small></small>\*<small><small> **∆ZX rel** and **∆Z rel** are within *5%* of each other; that's negligible.


</small></small>

<a id="appendix-c"></a>

## **Appendix C: Direct Calls to GMP's Integer Routines**

Every GMP integer routine *gmpz* binds is callable directly through the public `gmpz.RAW` namespace, for anything the method layer does not wrap — or when you want the raw call with no conversion or checking in between. The APL name is the first column of the table below, so `Add` in the table is `gmpz.RAW.Add`. Arguments are passed exactly as in C, destination first, and a routine with no return type leaves its result in the first `mpz` argument:

```apl
      a← gmpz.New '123456789' 
      b← gmpz.New '987654321' 
      c← gmpz.New0
      {}gmpz.RAW.Add c.ptr a.ptr b.ptr      ⍝ c ← a + b  
      ⌷c
1111111110
   ⍝  Cmp returns a properly signed I4, not necc. ¯1, 0, 1.
      ×gmpz.RAW.Cmp a.ptr b.ptr           ⍝ ×Cmp is like APL × (signum)
¯1
```

The minimum you need to know about pointers:

- `c.ptr` is the raw C address of the object's internal *mpz_t*. It is managed entirely by *gmpz*: the object allocates, initialises, clears, and frees it. Never call `RAW.Init`, `RAW.Clear`, or `RAW.Free` on a managed pointer, and never use a pointer after its object has been deleted.
- Every `P` argument must be the `.ptr` of a live *gmpz* object (the destination included — create it first with `gmpz.New`/`gmpz.New0`), except for the random routines.
- Random routines `URandomM`, `URandomB`, and the `Rand…` rows at the end of the table, use a random state object pointer *gmp_randstate_t*, not an *mpz_t*. To initialise, `rso← gmpz.RSNew seed_long`, then pass `rso.ptr` as required (e.g. as the 2nd arg to `URandomM` and `URandomB`).
- **Warning!** Keep the APL objects themselves referenced for as long as you use their pointers; a bare pointer does not keep its object alive. Once the object goes out of scope, the pointer is invalid or worse!
- There is no conversion and no checking at this level: operands must already be `mpz` pointers or machine integers of the stated type, and a wrong pointer will corrupt memory or crash the session. In particular, `UL`/`IL` are C `unsigned`/`signed long` — 64-bit on Unix, 32-bit on Windows — while `U8`/`I8` are always 64-bit, `I4` is a C `int`, and `F8` is a C `double`.
- As in C, the destination may generally be one of the operands (`{}gmpz.RAW.Add a.ptr a.ptr b.ptr` is `a+←b`), and routines whose names end in `U` take an unsigned machine integer as the last operand instead of an `mpz`.

The table is the binding table `mpzTable` from the APL source. For further information, check the **GMP** documentation.

| APL name<br><small>(`gmpz.RAW.…`)</small> | GMP routine<br><small>(\_\_gmpz\_…)</small> | Returns | Arguments | Notes |
|---|---|---|---|---|
| `Abs` | abs |  | P P |  |
| `Add` | add |  | P P P |  |
| `AddMul` | addmul |  | P P P |  |
| `AddMulU` | addmul_ui |  | P P UL |  |
| `AddU` | add_ui |  | P P UL |  |
| `Clear` | clear |  | P |  |
| `Cmp` | cmp | I4 | P P | <0, 0, >0. Use ×…Cmp… for Signum |
| `CmpI` | cmp_si | I4 | P IL | compare to a signed machine int |
| `CmpAbs` | cmpabs | I4 | P P | compare absolute values |
| `UPowU` | ui_pow_ui |  | P UL UL | rop← base*exp (both unsigned ints) |
| `Div` | fdiv_q |  | P P P | Floored division |
| `DivRemU` | fdiv_qr_ui | UL | P P P UL |  |
| `DivRem` | fdiv_qr |  | P P P P |  |
| `Divisible` | divisible_p | I4 | P P |  |
| `DivU` | fdiv_q_ui |  | P P UL |  |
| `ExportU4` | export |  | >U4[] >U8&nbsp;I4&nbsp;U8&nbsp;I4&nbsp;U8&nbsp;P | Exports unsigned |
| `ExportI4` | export |  | >I4[] >U8 I4 U8 I4 U8 P | Exports signed |
| `Fac` | fac_ui |  | P UL |  |
| `FRem` | fdiv_r |  | P P P | Floored remainder |
| `FRemU` | fdiv_r_ui |  | P P UL | Floored remainder |
| `Gcd` | gcd |  | P P P |  |
| `GcdU` | gcd_ui |  | P P UL |  |
| `GetStr` | get_str |  | =0C[] I4 P | You provide buffer based on `SizeInBase`. Handles null termination automatically |
| `GetU` | get_ui | UL | P | Return U8 on Mac, Linux; U4 on Windows.  |
| `ImportU4` | import |  | P U8 I4 U8 I4 U8 <U4[] |  |
| `ImportI4` | import |  | P U8 I4 U8 I4 U8 <I4[] |  |
| `Init` | init |  | P | To zero (void) |
| `GetI` | get_si | IL | P | Raw get; valid only if IntFits (see Int) |
| `Invert` | invert | I4 | P P P | Modular inverse: rop = a^-1 mod m |
| `FitsL` | fits_slong_p | I4 | P | mpz_fits_slong_p returns int, not I8 |
| `Jacobi` | jacobi | I4 | P P | Jacobi symbol (a/b) -> returns -1, 0, 1 |
| `Lcm` | lcm |  | P P P |  |
| `LcmU` | lcm_ui |  | P P UL |  |
| `Mul` | mul |  | P P P |  |
| `MulU` | mul_ui |  | P P UL |  |
| `Neg` | neg |  | P P |  |
| `NextPrime` | nextprime |  | P P |  |
| `PowU` | pow_ui |  | P P UL |  |
| `UPowU` | ui_pow_ui |  | P UL UL | Both args UL |
| `PowM` | powm |  | P P P P | Modular exponentiation: rop← base^exp mod mod |
| `PrevPrime` | prevprime | I4 | P P | GMP ≥ 6.3. Returns 2 definitely, 1 probably prime, 0 if none (op ≤ 2) |
| `ProbabPrime` | probab_prime_p | I4 | P I4 | 2 definitely, 1 probably, 0 not |
| `Root` | root | I4 | P P UL | nonzero return ⇒ exact |
| `Set` | set |  | P P |  |
| `SetI` | set_si |  | P IL |  |
| `SetStr` | set_str | I4 | P <0C1[] I4 | Handles null termination. |
| `ShiftL` | mul_2exp |  | P P UL | Shift left by n bits |
| `ShiftR` | tdiv_q_2exp |  | P P UL | Shift right by n bits, truncating toward zero |
| `Size` | size | U8 | P |  |
| `SizeInBase` | sizeinbase | U8 | P I4 | size_t: 64-bit on Win64 and Unix64 alike, so stays U8 |
| `Sub` | sub |  | P P P |  |
| `SubU` | sub_ui |  | P P UL |  |
| `SubMul` | submul |  | P P P |  |
| `SubMulU` | submul_ui |  | P P UL |  |
| `TstBit` | tstbit | I4 | P UL | Look at the actual bits of an mpz (big integer) |
| `SetBit` | setbit |  | P UL |  |
| `ClrBit` | clrbit |  | P UL |  |
| `Scan1` | scan1 | UL | P UL | UL_MAX if there is no such bit |
| `Scan0` | scan0 | UL | P UL |  |
| `ComBit` | combit |  | P UL | flip one bit (one's complement of that bit) |
| `And` | and |  | P P P |  |
| `Or` | ior |  | P P P | inclusive or |
| `Xor` | xor |  | P P P |  |
| `Com` | com |  | P P | bitwise NOT: -x-1 in two's-complement |
| `PopCount` | popcount | UL | P | number of 1 bits; UL_MAX if negative |
| `HamDist` | hamdist | UL | P P | differing bits; UL_MAX if signs differ |
| `BinU` | bin_ui |  | P P UL | rop← C(n,k), n any integer, k unsigned |
| `FibU` | fib_ui |  | P UL |  |
| `Primorial` | primorial_ui |  | P UL | product of the primes ≤ n |
| `Sqrt` | sqrt |  | P P | the sqrt |
| `SqrtRem` | sqrtrem |  | P P P | root, remainder; op must be ≥ 0 |
| `PerfectSquare` | perfect_square_p | I4 | P |  |
| `PerfectPower` | perfect_power_p | I4 | P |  |
| `GcdExt` | gcdext |  | P P P P P | g s t a b:  a*s + b*t = g |
| `DivExact` | divexact |  | P P P | only valid if the division is exact |
| `DivExactU` | divexact_ui |  | P P UL |  |
| `Congruent` | congruent_p | I4 | P P P | a ≡ b (mod m) |
| `GetD` | get_d | F8 | P | truncated double |
| `ShiftRF` | fdiv_q_2exp |  | P P UL | shift right, FLOORED |
| `URandomM` | urandomm |  | P P* P | random # < the ceiling.<br>**See note above.** |
| `URandomB` | urandomb |  | P P* UL | Random # based on bits.<br>**See note above.** |
| `RandInitDef` | randinit_default |  | P* | the default— Mersenne<br>Prefix _\_\_gmp\_.<br>**ADVANCED USERS.** |
| `RandSeedU` | randseed_ui |  | P* UL | seed state with unsigned int. Prefix \_\_gmp\_.<br>**ADVANCED USERS.** |
| `RandClear` | randclear |  | P* | Prefix \_\_gmp\_.<br>**ADVANCED USERS** |
* **P** is a gmpz pointer *only*.
* **P\*** is a random state object pointer *only*.
* **UL** is our local descriptor for a U8 on Mac/Linux, U4 on Windows.

<a id="licence"></a>

## **Licence**

*gmpz* is released under the **MIT License**; see the `LICENSE` file.

*gmpz* is an interface to the *GMP* library, which is not part of *gmpz* and is licensed separately under the **GNU LGPL v3 or later** (with parts under the GNU GPL v2 or later). *gmpz* links to *GMP* dynamically at run time; distributing *gmpz* together with a copy of *GMP* is subject to *GMP*'s own licence terms.
