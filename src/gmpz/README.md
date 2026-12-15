## ***gmpz***: Multiple-Precision Integers for Dyalog APL<br><small><small>Dec 2026 Edition (2026-12-10)</small></small>

* An APL interface to the *GMP* library's ***mpz*** (multiple-precision integer) routines
* Requires **Dyalog APL v20+** (64-bit; developed on v21) and **GMP 6.3+** (`libgmp`)
* Tested on macOS; designed for macOS, Linux, and Windows

<div style="background-color: #f0f4f8; padding: 16px; border-radius: 6px; border-left: 4px solid #0066cc;">

**Note:** This is a shaded box with custom background color, padding, and a left accent border.

</div>

## Contents

- [0. Setup & Quick Start](#setup)
- [1. How `gmpz` Maps C GMP to Dyalog APL](#mapping)
- [2. Creating, Converting & Inspecting Values](#creating)
- [3. Arithmetic, Powers & Roots](#arithmetic)
- [4. Comparisons](#comparisons)
- [5. Bits & Bitwise Logic](#bits)
- [6. Primes, Number Theory & Random Numbers](#primes)
- [7. `∆Z`, An Idiomatic *gmpz* Operator](#delta-z)
  - [7A. `∆ZX`, a Higher-Performing Variant of `∆Z`](#delta-zx)
- [8. Thread Safety & Multi-Core Isolates](#thread-safety)
- [9. Errors](#errors)
- [10. Referenced Constants](#constants)
- [Appendix A: Worked Examples](#appendix-a)
- [Appendix B: Benchmarks](#appendix-b)

<a id="setup"></a>


## **0. Setup & Quick Start**

Install the GMP 6.3+ shared library, **gmplib**, from https://gmplib.org in a standard system location <small>(**/opt/homebrew/opt/gmp/lib**, **/usr/local/opt/gmp/lib**, **/usr/lib**,</small> or in your path). `PrevPrime` binds `mpz_prevprime`, which requires GMP 6.3 or later; an older library signals the error `gmpLoadÊ`.

```apl
     ]load gmpz/gmpz            ⍝ Load gmpz
[*GMPZ*]                         
      a← gmpz.New '123456789'   ⍝ Set a← string int
      b← 16 gmpz.New 'bee cafe' ⍝ Set b← base 16 int
      ⌷b                        ⍝ See b in base 10.
200198910
   ⍝  Style 1: Efficient update in place
      a.Add b                   ⍝ a+← b
      a.Mul 2                   ⍝ a×← 2  ⍝ See also Shift
      ⌷a                        ⍝ See a's new val 
647311398     
   ⍝  Style 2: ∆Z, an "apl-style" operator 
      ⌷(¯1⌽∆Z a) -∆Z b          ⍝ ¯1⌽∆Z a ("binary shift") <=>  a÷ 2                            
123456789                       ⍝ And we have our original value
   ⍝  Move an mpz integer into APL as a set of bits  
      bits← a.Bits              ⍝ 647311398 as APL bits
0 1 0 0 1 1 0 1 0 0 1 0 1 0 1 0 0 1 1 0 0 0 0 0 0 1 0 0 1 1 0
```

> **Note on terminology**: <small>We'll use the term ***gmpz*** to refer to the internally defined *class* and its services, and the term ***mpz*** to refer to a *multiple-precision integer*.</small>
> <br>**Note on floating point format `⎕FR`:** <small>Inside the `gmpz` class, `⎕IO ⎕ML ⎕PP ⎕FR ⎕DCT← 0 1 34 1287 0`. Setting `⎕FR← 1287` in your session lets you pass full 64-bit integers up to **2⁶³-1** directly&mdash; that's **16** decimal digits&mdash; without string conversion. Numeric literals are parsed using the `⎕FR` active when code is fixed, so **use strings for large constants in saved code**.</small>

---

<a id="mapping"></a>

## **1. How `gmpz` Maps C GMP to Dyalog APL**

If you already know GMP's `mpz_*` functions, these six conventions explain everything special in the APL wrapper: 

1. **Receiver = Destination**: In the GMP (C-language) library, `mpz_add(c, a, b)` writes `a + b` into `c`. In this APL version, `c` is the receiver: `a c.Add b` overwrites `c` with `a + b`, while `c.Add b` defaults `a` to `c` (`c+← b`).
2. **Chainable (Shy) Aliases**: Mutating methods overwrite `c` in place and return `c` itself, so calls chain without allocating new objects: `c.Copy.SetBit 5` or `(c.Set 5).Inc`. Only `New`, `New0`, `Copy`, `DivRem`/`SqrtRem` (`rem`), `GcdExt` (`st`), `RSNew`, and `∆Z` allocate new objects.
3. **Flexible Operands (`a`, `b`)**: For general arithmetic, comparison, and bitwise methods, operands may be an `mpz` object (used directly, never copied), an APL integer (34 digits if <small>`⎕FR=1287`</small>), or a string (`¯` and `-` are both accepted on input; `¯` is returned on output). Self-aliasing such as `c c.Mul c` is always safe. (Methods wrapping C `unsigned long` parameters &mdash; such as `Pow`, `Fac`, `Bin`, `Fib`, and `Primorial` &mdash; require an APL integer fitting in `0` to `UL_MAX`.)
4. **Native `_ui` / `_si` Fast Paths**: Methods such as `Add`, `Sub`, `Mul`, `Div`, `Pow`, and `Cmp` automatically route to GMP's machine-word routines (`_ui` / `_si`) whenever operands fit in a C `long` (64-bit on Unix/macOS; 32-bit on Windows), avoiding temporary `mpz_t` copies.
5. **APL Semantics Preferred to C Semantics**:
   * `Div`, `Res`, and `ShiftFloor` use **floored** division (toward `¯∞`, matching `⌊⍺÷⍵` and `⍺|⍵`), whereas C `/` and right `Shift` truncate toward zero.
   * `Res` takes the modulus on the left (`m c.Res b`, with `0 c.Res b` returning `b`), matching APL's `⍺|⍵`.
   * `Pow ÷n` computes truncated integer `n`-th roots. While redundant, `Sqrt` is also provided.
   * Bit indexing (`Bit`, `TestBit`, `SetBit`, `Flip`, `FlipTest`, `Iota`, `Scan`) and `Rand`/`RandB` (and their `∆Z` counterparts) honour the caller's `⎕IO`. Everything else is origin-independent.
   * For most methods, when arguments (`a`, `b`) are specified, non-*mpz* objects are converted automatically using pre-allocated temporary *mpz's* for efficiency. Valid objects typically include:
     * *mpz* objects;
     * integer strings (`'¯123'`); 
     * unsigned and signed integers (used directly, in some cases); and
     * boolean vectors (consisting of two or more `1`s and `0`s).
6. **Two Styles&mdash; In-Place Methods vs. the `∆Z` operator**:  
   * Use *gmpz* methods (`a c.Add b`) inside loops to avoid the cost of implicit object allocation on every pass; the destination `c` must always be a valid *mpz* object.
   * Use the `∆Z` operator (`a +∆Z b`) for easy-to-use, APL-style expressions. For most operands, `a` and `b` may be any valid object type. `∆Z` is described in detail in section **7** below.

> **Workspace & Resource Cautions**:
> * **Aliases vs. Copies:** `b← a` creates a second reference to the *same* `mpz`; use `b← a.Copy` for an independent object.
> * **Not Saved Across Sessions**: `mpz` objects hold raw C pointers (`⍙ptr`). Never reuse them after `)LOAD`, `)COPY`, `⎕CY`, or `⎕OR`—serialise instead with&mdash;
>
> <small>
>
>   | Methods<br>***To APL***&nbsp;&hArr;&nbsp;***To gmpz*** | APL type | Notes for APL "side" | Modify<br>Ok? |
>   | :---------------------------------- | :---- | :------- | :---: |
>   | <code>f←&nbsp;c.Freeze&nbsp;&hArr;</code><br>`c.Thaw f` (or `⎕OR ∆Z`) | `f`: APL int vector | Fastest, compact, good for IPC or binary files. | No! |
>   | `b←c.Bits` &hArr; `c.Bits←b` | `b`: APL bool vector | Easy to manipulate bits.<br>Compact but slower to generate. | Yes! |
>   | <code>s←&nbsp;0&nbsp;c.GetInBase&nbsp;62&nbsp;&hArr;</code><br>`62 c.Set s` | `s`: APL char vector | Easy to share, uses only ASCII characters. Great for text files. | Why? |
>
> </small>
>
> * **Memory Limits**: GMP aborts the active APL process when out of memory. Methods like `Fac`, `Pow`, `Shift`, and `RandB` accept arguments up to `UL_MAX` (2⁶⁴-1 on Unix, 2³²-1 on Windows); a typo like `c.Fac 1E12` will terminate your APL session.

---

<small>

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
| <small><code>c←&nbsp;gmpz.New0</code> | Create `c`, a *new* `mpz` instance, initialized to `0`. <code>c←&nbsp;⎕NEW&nbsp;gmpz</code> is an alternative syntax. |
| <small><code>c←&nbsp;{base}&nbsp;gmpz.New&nbsp;b</code> | Create instance `c` from object `b`. <small>See `c.Set` for object *types*. Option `base` (`base∊`2…62) is only valid with string right arguments. An alternative syntax is `a← ⎕NEW gmpz (value base)`.</small> |
|<small><code>{c}←&nbsp;{base}&nbsp;c.Set&nbsp;b</code> | Overwrite `c` with `b`; returns `c`. `b` may be an `mpz`, APL integer/whole float (≤34 digits), string (in `base`, default `10`), or boolean vector (≥2 bits, two's complement). <small>`b` must be a string if `base` (`base∊`2…62) is specified.</small> |
| <small><code>c←&nbsp;gmpz.Coerce&nbsp;b</code> | If `b` is an *mpz* object, sets `c← b` (`c` is an *alias* to `b`). Otherwise, creates a **new** *mpz* `c`, setting its value to `b`. |
| <small><code>d←&nbsp;c.Copy</code> | `d` is an *mpz* copying *mpz* `c` (the expression `d← c` only aliases). <small>Equivalent to `d← gmpz.New c`.</small> |
| <small><code>int←&nbsp;c.IntL</code> | `c` as a signed C `long` <small>(64-bit Unix, 32-bit Windows)</small>. Signals `badIntÊ` if out of range. |
| <code>int←&nbsp;c.IntDF</code> | `c` as an APL decimal float with ≤34 digits, *i.e.* in ±(10³⁴−1). Signals `badIntÊ` if larger. |
| <small><code>ok&nbsp;int←&nbsp;c.VFI</code> | Returns `1 n` if `c` fits in 34 decimal digits<small>, else `0 0`. Never errors. (See `c.IntDF`)</small> |
| <small><code>f←&nbsp;c.Float</code> | Approximate IEEE double (`mpz_get_d`, 53-bit precision). Signals `badIntÊ` if `>1024` bits. |
| <small><code>frozen←&nbsp;c.Freeze</code><br><code>{d}←&nbsp;d.Thaw&nbsp;frozen</code> | Fastest binary serialization: `Freeze` exports an object to APL without bit-unpacking or base conversion; `Thaw` restores the *value* of `c` in object `d`. <small>Ideal for reliably storing *mpz* objects between sessions and communicating with *isolates* or other processes. `frozen` consists of an integer and an integer vector; do not modify it. Also available via `⎕OR ∆Z`.</small> |
| <small><code>str←&nbsp;{<small>aplMinus</small>}&nbsp;c.GetInBase&nbsp;n</code> | `c` as a string in base `n` (2…62). Base 62 is compact and ASCII-safe for text files.<br><small>• If `aplMinus=1` (the default), prefixes `'¯'` to negative numbers.<br>• If `aplMinus=0`, prefixes `'-'` to negative numbers: `str` is guaranteed to contain only ASCII characters: `'¯',⎕D,⎕A,⎕C ⎕A`.</small> |
| <small><code>str←&nbsp;{base}&nbsp;gmpz.Get&nbsp;b</code> | Convert `b` (any valid type) to a string in `base` (default 10). Always uses `'¯'` with negative numbers. |
| <small><code>int←&nbsp;c.StrLen</code><br><code>int←&nbsp;c.StrLenInBase&nbsp;n</code> | Exact character count in base 10 or base `n` (2…62), including any minus sign, without building the string. |
| <small><code>int←&nbsp;c.BitLen</code> | Minimum two's-complement bit width, *including the sign bit* (`BitLen` of `0` is 1; `BitLen` of `8` is 5 <small>[bits `0 1 0 0 0]`</small>; `BitLen` of `¯8` is 4 <small>[bits `1 0 0 0`]</small>). Equals `≢c.Bits`. |
| <small><code>int←&nbsp;c.Signum</code> | Sign of `c`: `¯1`, `0`, or `1`. |
| <small><code>bool←&nbsp;c.Even</code><br><code>bool←&nbsp;c.Odd</code> | Parity tests for *mpz* `c`. Returns `1` or `0`. |
| <small><code>{c}←&nbsp;c.ImportUnicode&nbsp;s</code><br><code>s←&nbsp;c.ExportUnicode</code> | Transforms an APL char vector (or `⎕UCS` integer vector) into an *mpz* integer via UTF-8, or (in reverse) exports it back to an APL char vector. |
| <small><code>int←&nbsp;c.ptr</code> | Raw C address of the `mpz_t` (`0` if already freed). Managed entirely by ***gmpz***. Internal/advanced use only. |
| <small>`c.Attr` | Provides key attributes of an `mpz`:<br><small>[0] # limbs (ints)  &nbsp;&nbsp;&nbsp;&nbsp;&nbsp; [1] signum <br>[2] strlen base 10&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;[3] bitlen <br>[4] int ⎕DR≤326&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;[5] int ⎕DR=1287 </small><br>`c.Attr[1 3 5]` accesses attributes `1`, `3`, and `5`.|
   

---

<a id="arithmetic"></a>

## **3. Arithmetic, Powers & Roots**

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
| <code>{c}← {a}&nbsp;c.Pow&nbsp;n</code> | `c← a*n`. `n` must be an APL **integer** `0 ≤ n ≤ UL_MAX`. <small>Powers with larger exponents would likely overrun available memory anyway.</small> |
| <code>{c}← {a}&nbsp;c.Pow&nbsp;÷n</code> | `c← ⌊a*÷n` (`n`-th root, truncated toward `0`). `n` must be a positive integer (`1 ≤ n ≤ UL_MAX`); even roots of negative `a` signal `powNegBaseÊ`. |
| <code>{c}← {a}&nbsp;c.PowM&nbsp;(e&nbsp;m)</code> | Modular Power (`m\|a*e`). Space-efficient. |
| <code>{c}← c.Sqrt</code> | `c← ⌊√c`. Signals `sqrtNegÊ` if `c<0`. |
| <code>{c}← h&nbsp;c.Shift&nbsp;b</code><br><code>{c}← h&nbsp;c.ShiftFloor&nbsp;b</code> | Binary shift `b×2*h` (`h` required, `UL_MAX≥\|h`). Left for `h>0`; right for `h<0`. <small>(`Shift` truncates toward `0`; `ShiftFloor` floors toward `¯∞`).</small> |
| <code>{c}← c.Neg</code><br><code>{c}← c.Abs</code> | `c← −c`. For `c← −b`, write `(c.Set b).Neg`<br>`c← \|c`. |
| <code>{c}← c.Inc</code><br><code>{c}← c.Dec</code> | `c +← 1` <br>`c -← 1` |
| <code>{c}← c.Fac&nbsp;n</code> | `c← !n` for integer `0 ≤ n ≤ UL_MAX` (`facBadÊ` otherwise). |

---

<a id="comparisons"></a>

## **4. Comparisons**

Left argument `{a}` defaults to receiver `c`. If `b` fits in a signed C `long`, GMP's `cmp_si` fast path is used.

| Syntax | APL Equivalent | Returns |
| :--- | :--- | :--- |
| <code>rc←&nbsp;{a}&nbsp;c.Cmp&nbsp;b</code> | `×a − b` | `¯1`, `0`, or `1` |
| <code>rc←&nbsp;{a}&nbsp;c.Lt&nbsp;b</code><br>*Also*: <code>Le</code> &VerticalLine; <code>Eq</code> &VerticalLine; <code>Ne</code> &VerticalLine; <code>Ge</code> &VerticalLine; <code>Gt</code> | `a < b`<br>*Also*: `≤`, `=`, `≠`, `≥`, `>` | `0` or `1` |

---

<a id="bits"></a>

## **5. Bits & Bitwise Logic**

All bitwise operations emulate **infinite-width two's complement** notation: non-negative numbers have an infinite prefix of `0` bits; negative numbers, an infinite prefix of `1` bits. By default, bit operations return the *minimum* number of bits required. 

The `Bit` method allows you to access one or more specific bits in an `mpz` object, with the lowest positive index referencing the *least-significant* bit and the least negative index `¯1` referencing the *most significant bit*, the sign bit.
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
| <code>bits←&nbsp;c.Bit[ixs]</code><br><code>c.Bit[ixs]←&nbsp;vals</code> | **LSB first**. *Retrieves* or *sets* **one or more** bits of `c` following (extended) APL indexing conventions. Positive indices select bits from the least significant bit, bit `⎕IO`, up; negative indices (an extension) address from the most significant (sign) bit to the least: `c.Bit[¯1]` is the sign bit. Setting bits ***past*** `c.BitLen` grows `c` automatically. <small>See examples at `Bits`.</small> |
| <code>bits←&nbsp;c.Bits</code><br><code>c.Bits←&nbsp;bits</code> | **MSB first**. *Retrieves* or *sets* **all** the bits of `c` as if a two's-complement number with the most-significant (sign) bit first:<br><small>`c.Bits← 1` sets `c` to `¯1`; `a.Bits← 0 1 0 0 1` sets `c` to `9`.<br>`c.Bits ≡ ⌽c.Bit[⍳c.BitLen]` `⋄` `c.Bits[⎕IO] ≡ c.Bit[¯1]`</small> |
| <code>bits←&nbsp;c.ExportBits&nbsp;w</code><br><code>{c}←&nbsp;c.ImportBits&nbsp;bits</code> | Export exactly `w` sign-extended bits (`w=0` uses `BitLen`, the minimum), or import bits (same as `c.Bits← bits`, returning `c`). |
| <code>{c}←&nbsp;{a}&nbsp;c.And&nbsp;b</code><br><code>{c}←&nbsp;{a}&nbsp;c.Or&nbsp;b</code><br><code>{c}←&nbsp;{a}&nbsp;c.Xor&nbsp;b</code> | Bitwise `a ∧ b`<br>Bitwise `a ∨ b`<br>Bitwise `a ≠ b` |
| <code>{c}←&nbsp;c.Com</code> | Bitwise ***not***: `¯1 − c`. |
| <code>n←&nbsp;c.PopCount</code><br><code>n←&nbsp;{a}&nbsp;c.HamDist&nbsp;b</code> | Count of `1` bits in `c`, or Hamming distance between `a` and `b`. Returns `gmpz.INFINITY` (`UL_MAX`) when infinite (`c<0` for `PopCount`, or differing signs for `HamDist`). |
| <code>bit←&nbsp;{a}&nbsp;c.TestBit&nbsp;n</code> | Read bit `n` of `a` (`⎕IO`-sensitive). Returns `0` or `1`. |
| <code>{c}←&nbsp;c.SetBit&nbsp;n&nbsp;[val]</code> | Set bit `n` of `c` to `val` (`0` or `1`, default `1`; `⎕IO`-sensitive). Returns `c` for easy chaining. |
| <code>{c}←&nbsp;c.Flip&nbsp;n</code><br><code>bit←&nbsp;c.FlipTest&nbsp;n</code> | Toggle bit `n` of `c` (`⎕IO`-sensitive). `Flip` returns `c`; `FlipTest` returns the bit's ***new*** value (`0`/`1`). |
| <code>pos←&nbsp;{a}&nbsp;c.Iota&nbsp;bit</code><br><code>pos←&nbsp;{a}&nbsp;c.Scan&nbsp;(start&nbsp;bit)</code> | Lowest index (`≥ ⎕IO`, or `≥ start`) matching `bit∊0 1`, honoring `⎕IO`. Returns `gmpz.INF` (<small>`gmpz.UL_MAX`, unadjusted for `⎕IO`</small>) if none exists. |

---

<a id="primes"></a>

## **6. Primes, Number Theory & Random Numbers**

<small>

```apl
   c← gmpz.New 100
   c.NextPrime c      ⍝ c ← 101
   c.ProbabPrime 0    ⍝ 0 means 24 reps; p(error) < 3.55E¯15  
2                     ⍝ 2: definitely prime
   gmpz.RandSeed 42   ⍝ Seed for shared RNG (0: from system entropy)
   ⌷c.RandB 64        ⍝ Uniform in ⎕IO … ⎕IO + ¯1 + 2*64
```

</small>

| Syntax | Meaning |
| :--- | :--- |
| <code>rc←&nbsp;c.ProbabPrime&nbsp;reps<br>rc←&nbsp;c.ProbabPrime&nbsp;0</code> | Miller-Rabin primality test. `reps` a non-neg integer.<br>Returns:&nbsp;&nbsp;&nbsp; `2` (definitely prime) &nbsp;&nbsp;&nbsp; `1` (probably prime) &nbsp;&nbsp;&nbsp; `0` (composite).<br><small>`24` reps (the default when `0`) has a likelihood of error \< *3.55 × 10⁻¹⁵*.<br>Suggested reps between 15 and 50.</small>|
| <code>{c}←&nbsp;c.NextPrime&nbsp;b</code><br><code>{c}←&nbsp;c.PrevPrime&nbsp;b</code> | Set `c` to the next prime `> b` or greatest prime `< b` (GMP 6.3+). `PrevPrime` signals `noPrevPrimeÊ` if `b ≤ 2`. |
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
| <code>{c}←&nbsp;{rso}&nbsp;c.Rand&nbsp;b</code><br><code>{c}←&nbsp;{rso}&nbsp;c.RandB&nbsp;nbits</code> | Uniform random integer in, respectively:<br>`⎕IO … (⎕IO+¯1+b)`, where `b>0`;<br>`⎕IO … (⎕IO+¯1+2*nbits)`, where (`0≤nbits≤UL_MAX`).<small><br>Honors `⎕IO`. See `RSNew` and `RandSeed` for info on `rso`, a *random state object*.</small> |
| <code>prior← {rso}&nbsp;gmpz.RandSeed&nbsp;seedU8</code> | Initialise the random number generator as a Mersenne Twister from the specified U8 integer or (if `0`) from system entropy. `gmpz.RandSeed 0` is the default. If `{rso}` is not specified, initialises for the class, affecting all `Rand` and `RandB` calls. Returns the `prior` seed value as a string. |
| <code>rso←&nbsp;gmpz.RSNew&nbsp;seedU8</code> | Create an independent random state object `rso` using the U8 integer `seedU8` as its seed (see `RandSeed`). Normally, users will not need a private `rso` object. |

---

<a id="delta-z"></a>

## **7. `∆Z`, An Idiomatic *gmpz* Operator**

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
| <code>a&nbsp;÷∘\|∆Z&nbsp;b</code> | <small>Returns 2 `mpz`'s:</small><br>`(⌊a÷b) (b\|a)` | | |
| <code>a&nbsp;!∆Z&nbsp;b</code> | <small>APL Binomial:</small> `a!b`<br><small>GMP:</small> `b c.Bin a` | <code>!∆Z&nbsp;b</code> | Factorial `!b`<br>where `0≤ b ≤UL_MAX` |
| | | <code>?∆Z&nbsp;b</code> | `b>0`: `Rand b`; `b<0`: `RandB \|b`; `b=0`: return seed |
| <code>a&nbsp;*∆Z&nbsp;b</code> | `a*b`<br>`b∊0..UL_MAX`, or `b←÷n` | | |
| <code>a&nbsp;&lt;∆Z&nbsp;b</code><br>`≤ ≥ > ≠`<br>`a =∆Z b` | <small>APL Boolean:</small> `a<b`.... <br>...<br><small>Test equality. </small>| <code>&lt;∆Z&nbsp;b</code><br><code>&gt;∆Z&nbsp;b</code> | Decrement (`b−1`)<br>Increment (`b+1`) |
| | | <code>~∆Z&nbsp;b</code> | Bitwise NOT (`¯1 − b`) |
| <code>a&nbsp;∨∆Z&nbsp;b</code><br><code>a&nbsp;∧∆Z&nbsp;b</code> | <small>GCD:</small> `a∨b`<br><small>LCM:</small> `a∧b` | | |
| <code>a&nbsp;\|∆Z&nbsp;b</code> | Residue `a\|b` (`a` is modulus) | <code>\|&thinsp;∆Z&nbsp;b</code> | Absolute value |
| <code>a&nbsp;⌽∆Z&nbsp;b</code> | Binary shift `b` by `a` bits (`Shift`). <small>Equiv. to `b×2*a`.</small> |||
| <code>a&nbsp;⌈∆Z&nbsp;b</code><br><code>a&nbsp;⌊∆Z&nbsp;b</code> | Max `a⌈b`<br>Min `a⌊b` | | |
| <code>a&nbsp;⊥∆Z&nbsp;b</code> | Decode <small>string `b` in base `a` into a new `mpz`:</small> <br>`a gmpz.New b` | <code>⊥∆Z&nbsp;b</code> | Decode <small>base-10 `b` into a new `mpz`:</small><br>`gmpz.New b` |
| | | <code>⍎∆Z&nbsp;b</code> | Convert to ≤34-digit APL int.<br><small>See `IntDF`.</small> |
| | | <code>⎕VFI&nbsp;∆Z&nbsp;b</code> | <small>See `VFI`.</small>
| <code>a&nbsp;⊤∆Z&nbsp;b</code><br><code>a&nbsp;⍕∆Z&nbsp;b</code> | Encode/format <small>`b` as an APL string in base `a`:</small><br>`a gmpz.Get b`</small> | <code>⊤∆Z&nbsp;b</code><br><code>⍕∆Z&nbsp;b</code> | Encode/format <small>`b` as a base-10 APL string</small><br>`gmpz.Get b`|
| <small><code>m&nbsp;\|∘×∆Z&nbsp;(a&nbsp;b)</code><br><code>a&nbsp;×∘\|∆Z&nbsp;(b&nbsp;m)</code> | Modular product (`MulM`)<br><small>APL Style:</small> `m\|a×b`<br><small>GMP Style:</small> `(a×b)\|⍨m` | | |
| <small><code>m&nbsp;\|∘*&thinsp;∆Z&nbsp;(b&nbsp;e)</code><br><code>a&nbsp;\*∘\|&thinsp;∆Z&nbsp;(b&nbsp;m)</code> | Modular power (`PowM`)<br><small>APL Style:</small> `m\|b*e`<br><small>GMP Style:</small> `(a*b)\|⍨m` | | |
| <small><code>a&nbsp;+∘×∆Z&nbsp;(b1&nbsp;b2)</code><br><code>a&nbsp;-∘×∆Z&nbsp;(b1&nbsp;b2)</code> | <small>AddMul:</small> `a + b1×b2`<br><small>SubMul:</small> `a − b1×b2` | | |
| | | <code>⎕UCS&nbsp;∆Z&nbsp;b</code> | `gmpz` ↔ Unicode string via UTF-8 |
| | | <code>⎕OR&nbsp;∆Z&nbsp;b</code> | `gmpz` ↔ Frozen array<br><small>(`Freeze` / `Thaw`)</small> |
| <code>a&nbsp;⍳∆Z&nbsp;i</code> | Lowest bit index of `a` equal to `i` (`UL_INF` if none) | | |
| <code>a&nbsp;⌷∆Z&nbsp;b</code> | `b.Bit[a]`: Bit `a` of `b` | <code>⌷∆Z&nbsp;b</code> | `b.Bits`: Two's-complement bit vector |
| <code>a&nbsp;≢∆Z&nbsp;b</code> | Base-`a` string length of `b` <small>(`StrLenInBase`)</small>. <small> To compare equality, see `a =∆Z b`. |<code>≢∆Z&nbsp;b</code> | Base-10 string length of `b` (`b.StrLen`). |
| <code>a&nbsp;○&thinsp;∆Z&nbsp;b</code> | `a=1`: next prime `p>b`<br>`a=¯1`: prior prime `p<b`<br>`a=0`: `ProbabPrime b` | <code>○&thinsp;∆Z&nbsp;b</code> | Is `b` a prime?<br><small>`2`=*yes*, `1`=*probably*, `0`=*nope*</small> |
|<code>a&nbsp;⎕AT&thinsp;∆Z&nbsp;b</code>| Return attributes `a` of `b` (`a` one or more attribute indices).<small> See `b.Attr`</small> |<code>⎕AT&thinsp;∆Z&nbsp;b</code>| Return all attributes of *mpz*&nbsp;`b`.|

<a id="delta-zx"></a>

### **7A. `∆ZX`, a Higher-Performing Variant of `∆Z`**

`∆ZX` is a variant of  `∆Z`, *viz.* `∆Z`<small><small>e</small></small>`X`<small><small>tended</small></small>. 

| Syntax | Details | Example |
| :-----: | :------: | :------: | 
| `r← a op ∆ZX c⊢ b`<br>`r← a (op ∆ZX c) b` | `c`<br><small>(a *gmpz* object)</small> | `r← 10 *∆ZX c⊢ 3`<br>`r← 10 (*∆ZX c) 3` |

<small>

* `∆ZX` typically costs about 1.2–1.5× a direct *method* call for ordinary dyadic operations (median 1.40× in the table below), rising to 3–4× only for the cheapest monadic ops (`Neg`, `Inc`, `Com`, `RandB`); `∆Z`, which allocates a fresh result, runs a median 6.9× method, so reusing a destination with `∆ZX` is typically about five times faster than `∆Z`. For APL-valued results (`Bits`, `TestBit`, `StrLen`, `ProbabPrime`, `Freeze`, `Signum`, `Attr`) the two operators cost the same, since the destination is only used as scratch space.
* `∆ZX` requires a right operand `c`, which is a *gmpz* object used in place of any dynamically allocated gmpz object used
in `∆Z`. It thus sacrifices a bit of simplicity for near *gmpz* method performance. 
* `∆ZX` is otherwise ***identical*** to `∆Z`.

</small>

---

<a id="thread-safety"></a>

## **8. Thread Safety & Multi-Core Isolates**

* **Dyalog Threads (`&`)**: Internally-shared scratch buffers, RNG state (`Rand`, `RandB`, `RandSeed`), and `∆Z` expressions are thread-safe via `:Hold`. If two threads mutate the *same* `gmpz` instance concurrently, guard that instance with `:Hold` or give each thread its own `Copy`.

* **True Multi-Core Parallelism (`isolate`)**: Dyalog threads multiplex on one OS thread and block during actual *GMP mpz* (`⎕NA`) calls. To run heavy GMP routines (`NextPrime`, `ProbabPrime`, `PowM`, large `Fac`) across multiple CPU cores in separate OS processes, use Dyalog's `isolate` workspace: 

  1. Load `gmpz` inside isolates (`workers`) using **`2 workers.⎕FIX`** (left argument `2` returns the character name `'#.gmpz'`, avoiding forbidden cross-process class references).

  2. **Never pass `gmpz` instances across isolate boundaries**—each isolate has its own address space. Serialize via **`c.Freeze`/`c.Thaw…`** (**`⎕OR ∆Z…`**) for fastest binary transfer, **`c.Bits`**, or **base-62 strings** (`62 c.Get c` or `62 ⍕∆Z c`).

| **Example** |
| :--- |
| This code partitions a fixed computational workload of `240` prime searches across `nWorkers` parallel OS processes (Dyalog isolates), running `60` sequential iterations per worker when called with `4` workers. For large relatively-independent tasks (as in this case), you might expect a wallclock speedup that approaches the number of computationally-capable cores. |

<small>

```apl
     ∇ {primes}← TestIsos nWorkers
        ; chunk; futures; itersEach; portions; primes
        ; seedState; t0; totIters; ∆t; workers;  ⎕IO
       ⎕IO← 0
       'isolate' ⎕CY 'isolate'               ⍝ Grab isolate code
    ⍝  Initiate our workers (isolates) 
       workers← isolate.New¨ nWorkers⍴⊂''               
       _← 2 workers.⎕FIX ⊂'gmpz/gmpz.dyalog' ⍝ ship gmpz code to each 
       _← workers.⎕FX ⊂⎕NR 'PrimeWorker'     ⍝ ship worker code
    ⍝  Initialise data in home task  
       totIters← 240                         ⍝ Fixed total work
       itersEach← ⌈totIters ÷ nWorkers
       chunk← ⌈1E6 ÷ nWorkers 
    ⍝  Generate an initial mpz value and freeze it via ⎕OR ∆Z so it can be shipped to each isolate.
       seedState← ⎕OR ∆Z (1536 ⌽∆Z 2)                 
    ⍝  Apportion work to each worker 
       portions← (⊂itersEach),¨ chunk× ⍳nWorkers  ⍝ Work each
    ⍝  Start the clock 
       t0← ⎕AI[2]                            ⍝ Wallclock in ms   
    ⍝  Ship the work (lhs) and assignment (rhs) to each
    ⍝  Each runs its own assignment through PrimeWorker code            
       futures← seedState⊂⍛workers.PrimeWorker portions  
    ⍝  Gather results from workers and thaw each via ⎕OR ∆Z
       primes← ⎕OR ∆Z¨ futures
    ⍝  Stop the clock
       ∆t← ⌊0.5 + ⎕AI[2]- t0                 ⍝ Elapsed in ms                
    ⍝  Report 
       ⎕← ∊(
        'With ',(2 0⍕nWorkers),' workers'
        ' (', (3 0⍕itersEach), ' iters each)'
        ' elapsed time was ',(4 0⍕∆t),' ms'
       )
     ∇
     ∇ resState← seedState PrimeWorker (nIters offset); p; i
       p← gmpz.New0.Thaw seedState ⋄ p.Add offset
       :For i :In ⍳nIters
           p.NextPrime p
       :EndFor
       resState← p.Freeze
     ∇
  ⍝  Let's run the test with 1, 4, 6, and 10 workers/isolates
     TestIsos¨ 1 4 6 10  
With  1 workers (240 iters each) elapsed time was 6998 ms
With  4 workers ( 60 iters each) elapsed time was 2106 ms
With  6 workers ( 40 iters each) elapsed time was 1591 ms
With 10 workers ( 24 iters each) elapsed time was 1386 ms               
```

</small>

   * *(Rule of thumb: use threads `&` for fast operations `<5 ms`; use isolates when individual GMP calls take `>5–10 ms` so multi-core gains outweigh IPC serialization.)*
      
---
      
<a id="errors"></a>

## **9. Errors**
      
Public entry points trap internal failures and re-signal `⎕DMX` at your call site. Set `gmpz.DEBUG← 1` to trace allocations/frees of *mpz* objects; `DEBUG` sets each *mpz* object to display with its pointer address (think of it as a unique id), so you can see when each object is allocated and freed. `DEBUG← 2` will also trace when internal or user random state objects (`rso`'s) are allocated or freed. Finally, setting `DEBUG← 2` in the class file before loading will trace the loading (`⎕NA`) of each *mpz* "raw" method (function), as well as showing the allocation of three internal scratchpad *mpz* objects.
      
| Error Name | `EN` | Cause |
| :--- | :---: | :--- |
| `noGmpÊ` | 22 | `libgmp` or `libc` shared library not found |
| `gmpLoadÊ` | 11 | One or more GMP routines failed to bind (GMP `< 6.3`?) |
| `badInitÊ` | 11 | `malloc` or `mpz_init` failed |
| `badAplÊ` | 11 | Non-integer/vector APL value, `>34` digits, even `b` in `Jacobi`, or base outside `2…62` |
| `badObjÊ` | 11 | Invalid integer string or freed/null `gmpz` pointer |
| `badIntÊ` | 11 | Too big for target APL type (`IntL`: C `long`; `IntDF`: 34 digits; `Float`: 1024 bits) |
| `badBitsÊ` | 11 | `Bits← ` or `ImportBits` received non-boolean data |
| `frozLenÊ` | 11 | Object passed to `Thaw` failed a length, shape, or depth check |
| `frozDRÊ` | 11 | Object passed to `Thaw` has an invalid data representation |
| `badBitValÊ` | 11 | Bit value is not `0` or `1` |
| `badBitIxÊ` | 3 | Bit index `< ⎕IO` or `> UL_MAX` |
| `baseXtraÊ` | 11 | Left `base` given with a non-string argument |
| `divZÊ` | 11 | Zero divisor or zero modulus (`Div`, `DivRem`, `DivExact`, `MulM`, `PowM`, `Invert`) |
| `powÊ` | 11 | Invalid exponent, root, or negative modulus (`Pow`, `PowM`, `Invert`) |
| `powNegBaseÊ` | 11 | Even root of a negative number |
| `shiftÊ` | 11 | Non-integer shift or `\|h\| > UL_MAX` |
| `facBadÊ` | 11 | Negative, non-integer, or `> UL_MAX` argument to `Fac` |
| `primeÊ` | 11 | Invalid `reps` for `ProbabPrime` |
| `noPrevPrimeÊ` | 11 | `PrevPrime` called with argument `≤ 2` |
| `propSetÊ` | 11 | Indexed assignment `a.Bits[i]← ` (use `a.Bit[i]← `) |
| `badUIntÊ` | 11 | Argument `< 0` or `> UL_MAX` (`Bin`, `Fib`, `Primorial`) |
| `sqrtNegÊ` | 11 | `Sqrt` or `SqrtRem` of a negative number |
| `randÊ` | 11 | Non-positive bound in `Rand` or invalid bit count in `RandB` |
| `randSeedÊ` / `randStateÊ` | 11 | Invalid seed (`< 0` or `> UL_MAX`) or RNG state allocation failure |
| `unknownÊ` | 11 | Unsupported primitive glyph passed to `∆Z` |

---

<a id="constants"></a>

## **10. Referenced Constants**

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
| Add gmpz | 64 | 26.37 | 35.48 | 184.24 | 1.346 | 6.988 |
| Add gmpz | 256 | 27.10 | 36.46 | 184.24 | 1.345 | 6.799 |
| Add gmpz | 4096 | 27.51 | 36.95 | 184.24 | 1.343 | 6.698 |
| Add gmpz | 32768 | 28.24 | 38.00 | 184.90 | 1.346 | 6.548 |
| Add APL int | 4096 | 23.23 | 32.80 | 180.34 | 1.412 | 7.762 |
| Add string | 256  |41.67  |    49.48  |   197.92 |   1.188 |    4.750 |
| Add string  | 4096  |    46.88  |    49.48  |   197.92 |   1.056  |   4.222 |
| Mul gmpz | 64 | 28.08 | 38.00 | 185.87 | 1.354 | 6.620 |
| Mul gmpz | 256 | 27.99 | 38.00 | 192.06 | 1.358 | 6.860 |
| Mul gmpz | 4096 | 29.05 | 38.74 | 189.78 | 1.333 | 6.532 |
| Mul gmpz | 32768 | 48.67 | 57.29 | 205.73 | 1.177 | 4.227 |
| Mul APL int | 4096 | 23.52 | 33.28 | 180.34 | 1.415 | 7.668 |
| Mul string | 4096 | 47.28 | 56.15 | 208.98 | 1.188 | 4.420 |
| Div (b half bits) | 256 | 33.94 | 43.62 | 194.66 | 1.285 | 5.736 |
| Div (b half bits) | 4096 | 34.51 | 44.19 | 201.82 | 1.281 | 5.849 |
| DivRem (quotient) | 4096 | 185.22 | 201.17 | 351.56 | 1.086 | 1.898 |
| Res (mod half bits) | 4096 | 30.19 | 41.10 | 191.41 | 1.361 | 6.340 |
| Gcd | 256 | 28.81 | 39.39 | 189.45 | 1.367 | 6.576 |
| Gcd | 4096 | 40.53 | 51.11 | 199.22 | 1.261 | 4.916 |
| Cmp Lt gmpz | 256 | 25.15 | 36.78 | 185.22 | 1.463 | 7.366 |
| Cmp Lt gmpz | 4096 | 25.23 | 36.87 | 186.20 | 1.461 | 7.381 |
| Cmp Lt string | 4096 | 40.04 | 54.04 | 226.56 | 1.350 | 5.659 |
| Shift left bits/4 | 4096 | 36.05 | 55.34 | 175.78 | 1.535 | 4.876 |
| Shift right bits/4 | 4096 | 24.45 | 37.19 | 183.92 | 1.521 | 7.521 |
| Pow ^16 | 256 | 14.32 | 28.81 | 174.80 | 2.011 | 12.205 |
| Pow 2^100000 | 100000 | 14.16 | 26.69 | 174.15 | 1.885 | 12.299 |
| PowM | 256 | 49.32 | 66.08 | 218.10 | 1.340 | 4.422 |
| PowM | 2048 | 1325.52 | 1338.54 | 1497.40 | 1.010 | 1.130 |
| Sqrt | 4096 | 13.31 | 40.53 | 191.73 | 3.046 | 14.410 |
| Neg | 4096 | 7.61 | 25.88 | 174.80 | 3.401 | 22.973 |
| Inc | 4096 | 8.46 | 29.70 | 178.06 | 3.510 | 21.038 |
| Bits export | 256 | 97.66 | 109.05 | 109.38 | 1.117* | 1.120 |
| Bits export | 4096 | 1125.00 | 1132.81 | 1127.60 | 1.007* | 1.002 |
| TestBit mid | 4096 | 16.19 | 33.94 | 33.69 | 2.095* | 2.080 |
| StrLen | 4096 | 25.72 | 36.46 | 35.89 | 1.418* | 1.396 |
| Fac n | 100 | 14.57 | 23.80 | 170.90 | 1.634 | 11.732 |
| Fac n | 1000 | 16.93 | 25.96 | 175.46 | 1.534 | 10.365 |
| NextPrime | 256 | 86.75 | 101.89 | 251.30 | 1.174 | 2.897 |
| NextPrime | 1024 | 4302.08 | 4312.50 | 4468.75 | 1.002* | 1.039 |
| ProbabPrime | 1024 | 18.72 | 28.97 | 29.05 | 1.548* | 1.552 |
| RandB bits | 256 | 19.41 | 37.35 | 179.36 | 1.925 | 9.241 |
| RandB bits | 4096 | 19.57 | 37.60 | 180.01 | 1.921 | 9.198 |
| Lcm | 256 | 28.48 | 39.63 | 182.62 | 1.391 | 6.411 |
| Com (bitwise not) | 4096 | 7.83 | 28.97 | 172.53 | 3.699 | 22.026 |
| AddMul | 4096 | 32.71 | 60.06 | 204.43 | 1.836 | 6.249 |
| MulM | 4096 | 56.97 | 74.22 | 218.75 | 1.303 | 3.840 |
| String export | 4096 | 19.69 | 46.06 | 45.08 | 2.339* | 2.289 |
| String import | 4096 | 19.78 | 29.62 | 178.39 | 1.498 | 9.021 |
| Freeze | 4096 | 17.78 | 31.49 | 31.58 | 1.771* | 1.776 |
| Thaw | 4096 | 12.33 | 27.75 | 168.95 | 2.251 | 13.703 |
| Signum | 4096 | 11.88 | 20.55 | 20.71 | 1.729* | 1.743 |
| Iota bit 0 | 4096 | 19.45 | 38.00 | 182.29 | 1.954 | 9.372 |
| Attr | 4096 | 46.96 | 64.13 | 61.20 | 1.366* | 1.303 |
| PrevPrime | 256 | 79.59 | 95.21 | 238.28 | 1.196 | 2.994 |

µs/op, mean of 3 batches of at least 100 ms (`benchGZ.Go 100`); rel = relative to method (=1).

- Average rel (to method): ∆ZX **1.609**, ∆Z **6.905**
- Geomean rel (to method): ∆ZX **1.529**, ∆Z **5.206**

-------

</small></small>\*<small><small> **∆ZX rel** and **∆Z rel** are within *5%* of each other; that's negligible.


</small></small>