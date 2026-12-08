## ***gmpz***: Arbitrary-Precision Integers for Dyalog APL

* Backed by GMP `mpz` calls (`libgmp`) • Nov 2026 Edition (2026-11-30)
* Requires **Dyalog APL v20+** (64-bit; developed on v21) and **GMP 6.3+** (`libgmp`)
* Tested on macOS; designed for macOS, Linux, and Windows

---

## **0. Setup &  Quick Start**

Install the GMP 6.3+ shared library (`libgmp`) from [gmplib.org](https: //gmplib.org/) in a standard system location <small>(`/opt/homebrew/opt/gmp/lib`, `/usr/local/opt/gmp/lib`, `/usr/lib`, or `PATH`)</small>. `PrevPrime` binds `mpz_prevprime`, which requires GMP 6.3 or later; anolder library signals `gmpLoadÊ`.

```apl

     ]load gmpz/gmpz            ⍝ Load gmpz
[*GMPZ*]                         
      a← gmpz.New '123456789'   ⍝ Set a← string int
      b← 16 gmpz.New 'bee cafe' ⍝ Set b← base 16 int
      ⌷b                        ⍝ See b in base 10.
200198910
   ⍝  One option: update in place
      a.Add b                   ⍝ a+← b
      a.Mul 2                   ⍝ a×← 2 
      ⌷a                        ⍝ See a's new val 
647311398     
   ⍝  Apply GI, an "apl-style" operator 
      ⌷(¯1⌽GI a) -GI b          ⍝ ¯1⌽GI a <=>  a÷ 2                            
123456789                       ⍝ And we have our original value
```

> **Note on <small>`⎕FR← 1287`</small>:** Inside the `gmpz` class, `⎕IO ⎕ML ⎕PP ⎕FR ⎕DCT← 0 1 34 1287 0`. Setting <small>`⎕FR← 1287`</small> in your session lets you pass full 64-bit integers up to 2⁶³-1 directly without string conversion. Numeric literals longer than 16 digits are parsed using the `⎕FR` active when code is fixed, so **use strings for large constants in saved code**.

---

## **1. How `gmpz` Maps C GMP to Dyalog APL**

If you already know GMP's `mpz_*` functions, these six conventions explain everything special in the APL wrapper: 

1. **Receiver = Destination (`rop`)**: In the GMP (C-language) library, `mpz_add(c, a, b)` writes `a + b` into `c`. In this APL version, `c` is the receiver: `a c.Add b` overwrites `c` with `a + b`, while `c.Add b` defaults `a` to `c` (`c+← b`).
2. **Chainable (Shy) Aliases**:  Mutating methods overwrite `c` in place and return `c` itself, so calls chain without allocating new objects: `c.Copy.SetBit 5` or `(c.Set 5).Inc`. Only `New`, `New0`, `Copy`, `DivRem`/`SqrtRem` (`rem`), `GcdExt` (`st`), `RSNew`, and `GI` allocate new objects.
3. **Flexible Operands (`a`, `b`)**:  For general arithmetic, comparison, and bitwise methods, operands may be a `gmpz` object (used directly, never copied), an APL integer (34 digits if <small>`⎕FR=1287`</small>), or a string (`¯` and `-` are both accepted on input; `¯` is returned on output). Self-aliasing such as `c c.Mul c` is always safe. (Methods wrapping C `unsigned long` parameters &mdash; such as `Pow`, `Fac`, `Bin`, `Fib`, and `Primorial` &mdash; require an APL integer fitting in `0` to `UL_MAX`.)
4. **Native `_ui` / `_si` Fast Paths**:  Methods such as `Add`, `Sub`, `Mul`, `Div`, `Pow`, and `Cmp` automatically route to GMP's machine-word routines (`_ui` / `_si`) whenever operands fit in a C `long` (64-bit on Unix/macOS; 32-bit on Windows), avoiding temporary `mpz_t` copies.
5. **APL Semantics Preferred to C Semantics**:
* `Div`, `Res`, and `ShiftFloor` use **floored** division (toward `¯∞`, matching `⌊⍺÷⍵` and `⍺|⍵`), whereas C `/` and right `Shift` truncate toward zero.
* `Res` takes the modulus on the left (`m c.Res b`, with `0 c.Res b` returning `b`), matching APL's `⍺|⍵`.
* `Pow ÷n` computes truncated integer `n`-th roots. While redundant, `Sqrt` is also provided.
* Bit indexing (`Bit`, `TestBit`, `SetBit`, `Flip`, `FlipTest`, `Iota`, `Scan`) and `Rand`/`RandB` honor the caller's `⎕IO`. Everything else is origin-independent.
6. **Two Styles&mdash; In-Place Methods vs. the `GI` operator**:  

* Use *gmpz* methods (`a c.Add b`) inside loops to avoid the cost of implicit object allocation on every pass; 
* Use the `GI` operator (`a +GI b`) for easy-to-use, APL-style expressions.

> **Workspace & Resource Cautions**:
> * **Aliases vs. Copies:** `b← a` creates a second reference to the *same* `gmpz`; use`b← a.Copy` for an independent object.
> * **Not Saved Across Sessions**:  `gmpz` objects hold raw C pointers (`⍙ptr`). Never reuse them after `)LOAD`, `)COPY`, `⎕CY`, or `⎕OR`—serialise  instead with&mdash;
>
>   | Methods<br>***To APL*** &hArr; ***To gmpz*** |Type<br>Returned to APL | Notes for APL "side" | Modify<br>Ok? |
>   | :---------------------------------- | :---- | :------- | :---: |
>   |  `f← c.Freeze` &hArr; `c.Thaw f` | `f`: APL int vector | Fastest, compact, good for IPC or binary files. | No! |
>   | `b←c.Bits` &hArr; `c.Bits←b` | `b`: APL bool vector | Easy to manipulate bits.<br>Compact but slower to generate. | Yes! |
>   | `s← 0 c.GetInBase 62` &hArr;<br>`62 c.Set s`| `s`: APL char vector | Easy to share, uses only ascii characters.<br>Great for text files.| Why? |
>
> * **Memory Limits**:  GMP aborts the active process when out of memory. Methods like `Fac`, `Pow`, `Shift`, and `RandB` accept arguments up to `UL_MAX` (2⁶⁴-1 on Unix, 2³²-1 on Windows); a typo like `c.Fac 1E12` will terminate your session.

---

## **2. Creating, Converting & Inspecting Values**

```apl
   a← gmpz.New0                        ⍝ a set to 0
   b← gmpz.New '¯1234567 890123456'    ⍝ Blanks after 1st digit are ignored
   c← 16 gmpz.New 'bee cafe'           ⍝ Base 16 → 200198910
   d← 2 gmpz.New '10101110'            ⍝ Base 2  → 174
   d.Bits← 0 1 0 1 0 1 1 1 0           ⍝ Two's complement vector → 174
   e← d.Copy                           ⍝ Independent copy
```

| Syntax | Result & Notes |
| :--- | :--- |
| <code>str←&nbsp;⌷c</code><br><code>str←&nbsp;c.String</code> | Base-10 string of any length (`¯` for negative). `⌷` is APL's ***materialise***. |
| <code>c←&nbsp;gmpz.New0</code> | Create `c`, a **new** `gmpz` instance, initialized to `0`. <code>c←&nbsp;⎕NEW&nbsp;gmpz</code> is an alternative syntax. |
| <code>c←&nbsp;{base}&nbsp;gmpz.New&nbsp;b</code> | Create instance `c` from object `b`. <small>See `c.Set` for object *types*. Option `base` (`base∊`2…62) is only valid with string right arguments. An alternative syntax is `a← ⎕NEW gmpz (value base)`.</small>|
| <code>{c}←&nbsp;{base}&nbsp;c.Set&nbsp;b</code> | Overwrite `c` with `b`; returns`c`. `b` may be a `gmpz`, APL integer/whole float (≤34 digits), string (in `base`, default `10`), or boolean vector (≥2 bits, two's complement). <small>`b` must be a string if `base` (`base∊`2…62) is specified.</small> |
| <code>d←&nbsp;c.Copy</code> | `d` is a *gmpz* copying *gmpz* `c` (the expression `d← c` only aliases).  <small> Equivalent to `d← gmpz.New c`.</small>|
| <code>int←&nbsp;c.IntL</code> | `c` as a signed C `long` (64-bit Unix, 32-bit Windows). Signals `badIntÊ` if out of range. |
| <code>int←&nbsp;c.IntDF</code> | `c` as an exact 34-digit APL decimal float (`±¯1+10*34`). Signals `badIntÊ` if larger. |
| <code>ok&nbsp;int←&nbsp;c.VFI</code> | Returns `1 n` if `c` fits in 34 decimal digits <small>, else `0 0`. Never errors. (See `c.IntDF`)</small>|
| <code>f←&nbsp;c.Float</code> | Approximate IEEE double (`mpz_get_d`, 53-bit precision). Signals `badIntÊ` if `>1024` bits. |
| <code>frozen←&nbsp;c.Freeze</code><br><code>{d}←&nbsp;d.Thaw&nbsp;frozen</code> | Fastest binary serialization: `Freeze` exports an object to APL without bit-unpacking or base conversion; `Thaw` restores the *value* of `c` in object `d`. <small>Ideal for reliably storing *gmpz* objects between sessions and communicating with `isolate`s or other processes. `frozen` is a 32-bit integer vector; do not modify it.</small>  |
| <code>str←&nbsp;{<small>aplMinus</small>}&nbsp;c.GetInBase&nbsp;n</code> | `c` as a string in base `n` (2…62). Base 62 is compact and ASCII-safe for text files.  If `aplMinus=1` (the default), prefixes `'¯'` to negative numbers; if`aplMinus=0`, prefixes`'-'` to negative numbers &mdash; `str` is guaranteed to contain only ASCII characters: <small>`'¯',⎕D,⎕A,⎕C ⎕A`.|
| <code>str←&nbsp;{base}&nbsp;gmpz.Get&nbsp;b</code> | Convert `b` (`gmpz`, APL integer, or decimal string) to a string in `base` (default 10). Always uses `'¯'` with negative numbers.|
| <code>int←&nbsp;c.StrLen</code><br><code>int←&nbsp;c.StrLenInBase&nbsp;n</code> | Exact character count in base 10 or base `n` (2…62), including any minus sign, without building the string. |
| <code>int←&nbsp;c.BitLen</code> | Minimum two's-complement bit width, *including the sign bit* (`BitLen` of `0` is 1; `BitLen` of `8` is 5 <small>[bits `0 1 0 0 0]`</small>; `BitLen` of`¯8` is 4 <small>[bits `1 0 0 0`]</small>). Equals `≢c.Bits`. |
| <code>int←&nbsp;c.Signum</code> | Sign of `c`: `¯1`, `0`, or `1`. |
| <code>bool←&nbsp;c.Even</code><br><code>bool←&nbsp;c.Odd</code> | Parity tests for *gmpz* `c`. Returns `1` or `0`. |
| <code>{c}←&nbsp;c.ImportUnicode&nbsp;s</code><br><code>s←&nbsp;c.ExportUnicode</code> | Transform an APL char vector (or `⎕UCS` integer vector) into its numeric form and pack via UTF-8 into *gmpz*  `c` , or (in reverse) export `c` back to an APL char vector. |
| <code>int←&nbsp;c.ptr</code> | Raw C address of the `mpz_t` (`0` if already freed). Internal/advanced use only. |

---

## **3. Arithmetic, Powers & Roots**

```apl
   c← gmpz.New 0
   2 c.Pow 200          ⍝ c ← 2*200
   c.Mul 3              ⍝ c ← c × 3
   1000 c.Res ¯7        ⍝ c ← 1000|c
   c.ShiftFloor c       ⍝ c ← ⌊c ÷ 2*7
   c.Pow ÷2             ⍝ c ← ⌊√c
```

| Syntax                         | Operation & Notes |
|:----------------------------------------- | :--- |
| <code>{c}←&nbsp;{a}&nbsp;c.Add&nbsp;b</code><br><code>{c}←&nbsp;{a}&nbsp;c.Sub&nbsp;b</code><br><code>{c}←&nbsp;{a}&nbsp;c.Mul&nbsp;b</code> | `c← a + b`<br>`c← a − b`&nbsp;<small>Each uses a fast path when `b` fits in an unsigned long (UL) integer.</small><br>`c← a × b`|
| <code>{c}←&nbsp;{a}&nbsp;c.MulM&nbsp;(b&nbsp;m)</code> | `c← m\|a×b` (uses `Mul` followed by `Res`). Signals `divZÊ` if `m=0`. |
| <code>{c}←&nbsp;a&nbsp;c.AddMul&nbsp;b</code><br><code>{c}←&nbsp;a&nbsp;c.SubMul&nbsp;b</code> | `c +← a×b` or `c -← a×b` (`a` is required). |
| <code>{c}←&nbsp;{a}&nbsp;c.Div&nbsp;b</code> | `c← ⌊a ÷ b` (floored toward `¯∞`, matching APL `⌊a÷b`). Signals `divZÊ` if `b=0`. |
| <code>rem←&nbsp;{a}&nbsp;c.DivRem&nbsp;b</code> | Sets `c← ⌊a÷b` and returns **new** *gmpz* `rem← b\|a`. Signals `divZÊ` if `b=0`. |
| <code>{c}←&nbsp;m&nbsp;c.Res&nbsp;b</code> | `c← m\|b` (`m` required). Floored residue (sign follows `m`); `0 c.Res b` returns `b`. |
| <code>{c}←&nbsp;{a}&nbsp;c.Divexact&nbsp;b</code> | `c← a ÷ b`. Fast exact division—valid *only* when `b` divides `a` evenly. Signals `divZÊ` if `b=0`. |
| <code>bool←&nbsp;c.Divisible&nbsp;b</code> | `1` if `b` divides `c`, else `0` (`0` is divisible by `0`). `c` is unchanged. |
| <code>{c}←&nbsp;{a}&nbsp;c.Gcd&nbsp;b</code><br><code>{c}←&nbsp;{a}&nbsp;c.Lcm&nbsp;b</code> | `c← a∨b` (greatest common divisor, `≥0`) or `c← a∧b` (least common multiple, `≥0`). |
| <code>{c}←&nbsp;{a}&nbsp;c.Pow&nbsp;n</code> | `c← a*n`. `n` must be an APL **integer**  `0`≤ `n` ≤ `UL_MAX`. <small>Powers with larger exponents would likely overrun available memory anyway.</small> |
| <code>{c}←&nbsp;{a}&nbsp;c.Pow&nbsp;÷n</code> | `c← ⌊a*÷n` (`n`-th root, truncated toward `0`). `n` must be a positive integer (`1 ≤ n ≤ UL_MAX`); evenroots of negative `a` signal `powNegBaseÊ`. |
| <code>{c}←&nbsp;{a}&nbsp;c.PowM&nbsp;(e&nbsp;m)</code> | Modular Power. See below. |
| <code>{c}←&nbsp;c.Sqrt</code> | `c← ⌊√c` (niladic, in place). Signals `sqrtNegÊ` if `c<0`. |
| <code>{c}←&nbsp;h&nbsp;c.Shift&nbsp;b</code><br><code>{c}←&nbsp;h&nbsp;c.ShiftFloor&nbsp;b</code> | Binary shift `b×2*h` (`h` required, `ULMAX≥\|h`). Left for `h>0`; rightfor `h<0`.  <small>(`Shift` truncates toward `0`; `ShiftFloor` floors toward `¯∞`).</small> |
| <code>{c}←&nbsp;c.Neg</code><br><code>{c}←&nbsp;c.Abs</code> | `c← −c`.  For `c← −b`, write `(c.Set b).Neg`<br>`c← \|c`. |
| <code>{c}←&nbsp;c.Inc</code><br><code>{c}←&nbsp;c.Dec</code> | `c +← 1` <br>`c -← 1`  |
| <code>{c}←&nbsp;c.Fac&nbsp;n</code> | `c← !n` for integer `0 ≤ n ≤ UL_MAX` (`facBadÊ` otherwise). |

---

## **4. Comparisons**

Left argument `{a}` defaults to receiver `c`. If `b` fits in a signed C `long`, GMP's `cmp_si` fast path is used.

| Syntax | APL Equivalent | Returns |
| :--- | :--- | :--- |
| <code>rc←&nbsp;{a}&nbsp;c.Cmp&nbsp;b</code> | `×a − b` | `¯1`, `0`, or `1`|
| <code>rc←&nbsp;{a}&nbsp;c.Lt&nbsp;b</code><br>*Also*: <code>Le</code> &VerticalLine; <code>Eq</code> &VerticalLine; <code>Ne</code> &VerticalLine; <code>Ge</code> &VerticalLine; <code>Gt</code> | `a < b`<br>*Also*: `≤`, `=`, `≠`, `≥`, `>` | `0` or `1`|

---

## **5. Bits & Bitwise Logic**

All bitwise operations emulate **infinite-width two's complement** (non-negative numbers have an infinite prefix of `0` bits; negative numbers, an infinite prefix of `1` bits). Positive bit indices honor the caller's `⎕IO`; negative indices in `Bit[...]` count from the high-order sign bit (`¯1` is the sign bit).

```apl
   a← ⎕NEW gmpz 15        ⍝ 1111₂
   a.Bit[0 1 2]← 0        ⍝ a is now 8 (1000₂)
   a.Bit[0 1 2]← 1 0 1    ⍝ a is now 13 (1101₂)
   a.Bits                 ⍝ (MSB / sign bit first)
0 1 1 0 1
```

| Syntax | Meaning |
| :--- | :--- |
| <code>bits←&nbsp;c.Bit[ixs]</code><br><code>c.Bit[ixs]←&nbsp;vals</code> | **LSB first**. *Retrieves* or *sets* **one or more** bits of `c` following (extended) APL indexing conventions. Positive indices select bits from the least significant bit, bit `⎕IO`, up; negative indices (an extension) address from the most significant (sign) bit to the least: `c.Bit[¯1]` is the sign bit. Setting bits ***past*** `c.BitLen` grows `c` automatically. <small>See examples at `Bits`.</small>|
| <code>bits←&nbsp;c.Bits</code><br><code>c.Bits←&nbsp;bits</code> |  **MSB first**. *Retrieves* or *sets* **all** the bits of `c` as if a two's-complement number with the most-signficant (sign) bit first:<br><small>`c.Bits← 1` sets `c` to `¯1`; ` a.Bits← 0 1 0 0 1` sets `c` to `9`.<br>`c.Bits ≡ ⌽c.Bit[⍳c.BitLen]` `⋄` `c.Bits[⎕IO] ≡ c.Bit[¯1]`|
| <code>bits←&nbsp;c.ExportBits&nbsp;w</code><br><code>{c}←&nbsp;c.ImportBits&nbsp;bits</code> | Export exactly `w` sign-extended bits (`w=0` uses `BitLen`, the minimum), or import bits (same as `c.Bits← bits`, returning `c`). |
| <code>{c}←&nbsp;{a}&nbsp;c.And&nbsp;b</code><br><code>{c}←&nbsp;{a}&nbsp;c.Or&nbsp;b</code><br><code>{c}←&nbsp;{a}&nbsp;c.Xor&nbsp;b</code> | Bitwise `a ∧ b`<br>Bitwise `a ∨ b`<br>Bitwise `a ≠ b` |
| <code>{c}←&nbsp;c.Com</code> | Bitwise ***not***: `¯1 − c`. |
| <code>n←&nbsp;c.PopCount</code><br><code>n←&nbsp;{a}&nbsp;c.HamDist&nbsp;b</code> | Count of `1` bits in `c`, or Hamming distance between `a` and `b`. Returns `gmpz.INFINITY` (`UL_MAX`) when infinite (`c<0` for `PopCount`, or differing signs for `HamDist`). |
| <code>bit←&nbsp;{a}&nbsp;c.TestBit&nbsp;n</code> | Read bit `n` of `a` (`⎕IO`-sensitive).  Returns `0` or `1`.|
| <code>{c}←&nbsp;c.SetBit&nbsp;n&nbsp;[val]</code> | Set bit `n` of `c` to `val` (`0` or `1`, default `1`; `⎕IO`-sensitive). Returns `c` for easy chaining. |
| <code>{c}←&nbsp;c.Flip&nbsp;n</code><br><code>bit←&nbsp;c.FlipTest&nbsp;n</code> | Toggle bit `n` of `c` (`⎕IO`-sensitive). `Flip` returns `c`; `FlipTest` returns the bit's ***new*** value (`0`/`1`). |
| <code>pos←&nbsp;{a}&nbsp;c.Iota&nbsp;bit</code><br><code>pos←&nbsp;{a}&nbsp;c.Scan&nbsp;(start&nbsp;bit)</code> | Lowest index (`≥ ⎕IO`, or `≥ start`) matching `bit∊0 1`, honoring `⎕IO`. Returns `gmpz.INFINITY` (<small>`gmpz.UL_MAX`, unadjusted for `⎕IO`</small>) if none exists. |

---

## **6. Primes, Number Theory & Random Numbers**

```apl
   c← gmpz.New 100
   c.NextPrime c      ⍝ c ← 101
   c.ProbabPrime 0    ⍝ 0 means 24 reps; p(error) < 3.55E¯15  
2                     ⍝ 2: definitely prime
   gmpz.RandSeed 42   ⍝ Seed for shared RNG (0: from system entropy)
   ⌷c.RandB 64        ⍝ Uniform in ⎕IO … ⎕IO + ¯1 + 2*64
```

| Syntax | Meaning |
| :--- | :--- |
| <code>rc←&nbsp;c.ProbabPrime&nbsp;reps</code> | Miller-Rabin primality test on `c` (`reps`: `0` means 24; 15–50 typical). Returns `2` (definitely prime), `1` (probably prime), or `0` (composite). |
| <code>{c}←&nbsp;c.NextPrime&nbsp;b</code><br><code>{c}←&nbsp;c.PrevPrime&nbsp;b</code> | Set `c` to the next prime `> b` or greatest prime `< b` (GMP 6.3+). `PrevPrime` signals `noPrevPrimeÊ` if `b ≤ 2`. |
| <code>(c&nbsp;rc)←&nbsp;c.PrevPrime2&nbsp;b</code> | Like `PrevPrime`, returning `(c rc)` where `rc` is `2`/`1` (or `0` with `c` meaningless when `b ≤ 2`). Never errors. |
| <code>{c}←&nbsp;{a}&nbsp;c.PowM&nbsp;(e&nbsp;m)</code> | `c← m\|a*e` (modular exponentiation; `e` and `m` may be any size `gmpz`/int/string). Signals `divZÊ` if `m=0`; `powÊ` if `e<0` or `m<0`. |
| <code>rc←&nbsp;{a}&nbsp;c.Invert&nbsp;m</code> | Sets `c← a⁻¹ mod m` and returns `1` if the inverse exists, else `0` (`c` meaningless). Signals `divZÊ` if `m=0`; `powÊ` if `m<0`. |
| <code>rc←&nbsp;{a}&nbsp;c.Jacobi&nbsp;b</code> | Jacobi symbol `(a/b)` → `¯1`, `0`, or `1`; `c` is unchanged. `b` must be odd (`badAplÊ` if even). |
| <code>bool←&nbsp;{a}&nbsp;c.Congruent&nbsp;(b&nbsp;m)</code> | `1` if `a ≡ b (mod m)`, else `0` (for `m=0`, tests `a=b`). `c` is unchanged. |
| <code>{c}←&nbsp;{n}&nbsp;c.Bin&nbsp;k</code> | Binomial coefficient `C(n, k)` (`n` may be negative; integer`0 ≤ k ≤ UL_MAX`). APL's `k!n` is `n c.Bin k`. |
| <code>{c}←&nbsp;c.Fib&nbsp;n</code><br><code>{c}←&nbsp;c.Primorial&nbsp;n</code> | `n`-th Fibonacci number (`Fib 0` is 0, `Fib 1` is 1) or product of all primes `≤ n` (integer `0 ≤ n ≤ UL_MAX`). |
| <code>rem←&nbsp;c.SqrtRem&nbsp;b</code> | Sets `c← ⌊√b` and returns **new** *gmpz* `rem← b−c*2`. Signals `sqrtNegÊ` if `b<0`. |
| <code>st←&nbsp;{a}&nbsp;c.GcdExt&nbsp;b</code> | Sets `c← a∨b` and returns **new** `gmpz` pair `s t` satisfying `(a×s) + (b×t) = c`. |
| <code>bool←&nbsp;c.IsSquare</code><br><code>bool←&nbsp;c.IsPower</code> | `1` if `c` is a perfect square (`≥0`) or perfect power `x*k` (`k>1`), else `0`. `c` is unchanged. |
| <code>{c}←&nbsp;{rso}&nbsp;c.Rand&nbsp;b</code><br><code>{c}←&nbsp;{rso}&nbsp;c.RandB&nbsp;nbits</code> | Uniform random integer in respectively:<br><small>`⎕IO … ⎕IO+b-1`, where `b>0`;<br>`⎕IO … ⎕IO+(2*nbits)-1`, where (`0≤nbits≤UL_MAX`).<br>Honors `⎕IO`. See `RSNew` and `RandSeed`.</small> |
| <code>old←&nbsp;{rso}&nbsp;gmpz.RandSeed&nbsp;seedU8</code> | Initialise the random number generator as a Mersenne Twister from the specified U8 integer or (if `0`) from system entropy. `gmpz.Randseed 0` is the default. If `{rso}` is not specified, initialises for the class, affecting all `Rand` and `RandB` calls. Returns the prior seed value as a string.|
| <code>rso←&nbsp;gmpz.RSNew&nbsp;seedU8</code> | Create an independent random state object `rso` using the U8 integer `seedU8` as its seed (see `RandSeed`). Normally, users will not need a private `rso` object. |

---

## **7. The `GI` Operator (Primitive-Style, Non-Destructive)**

`GI` wraps `gmpz` methods in standard APL primitive syntax without modifying its operands. Every `gmpz` result is a **fresh object** with no shared scratch state, making `GI` expressions completely thread-safe. `GI` is also exported into the parent namespace (`##`) when `gmpz` loads.

```apl
   x← 2 *GI 100      ⍝ New gmpz: 2*100
   10 |GI (x +GI 1)  ⍝ New gmpz: 10 | (x + 1)
   7 <GI x           ⍝ APL boolean: 1
   ⌷ !GI 30          ⍝ Decimal string of !30
```

| Dyadic | Meaning | Monadic | Meaning |
| :--- | :--- | :--- | :--- |
| <code>a&nbsp;+GI&nbsp;b</code><br><code>a&nbsp;-GI&nbsp;b</code><br><code>a&nbsp;×GI&nbsp;b</code> | `a+b`<br> `a−b`<br> `a×b` | <code>-GI&nbsp;b</code><br><code>×GI&nbsp;b</code> |<br>Negate (`−b`)<br>Signum |
| <code>a&nbsp;÷GI&nbsp;b</code> | `⌊a÷b` (floored) |||
| <code>a&nbsp;÷∘\|GI&nbsp;b</code> | 2-vector of new `gmpz`s: `(⌊a÷b) (b\|a)` | <code>?GI&nbsp;b</code> | `b>0`: `Rand b`; `b<0`: `RandB \|b`; `b=0`: seed string |
| <code>a&nbsp;!GI&nbsp;b</code> | `b` choose `a` (matches APL `3!5` → 10) | <code>!GI&nbsp;b</code> | Factorial `!b` (`0 ≤ b ≤ UL_MAX`) |
| <code>a&nbsp;*GI&nbsp;b</code> | `a*b` (`b∊0..UL_MAX`, or `b←÷n`) | | |
| <code>a&nbsp;&lt; GI&nbsp;b</code><br>`≤ = ≥ > ≠` | Comparisons → APL `0` or `1` | `<GI b`<br>`>GI b` | Decrement (`b−1`), increment (`b+1`) |
| | | <code>~GI&nbsp;b</code> | Bitwise NOT (`¯1 − b`) |
| <code>a&nbsp;∨GI&nbsp;b</code><br><code>a&nbsp;∧GI&nbsp;b</code> | GCD (`a∨b`), LCM (`a∧b`) | <code>⌷GI&nbsp;b</code> | Two's-complement bit vector (`b.Bits`) |
| <code>a&nbsp;\|GI&nbsp;b</code> | Residue `a\|b` (`a` is modulus) | <code>\|&nbsp;GI&nbsp;b</code>| Absolute value |
|| | <code>⍎GI&nbsp;b</code><br><code>⎕VFI&nbsp;GI&nbsp;b</code> | Convert to 34-digit APL int <small>See `IntDF`,  `VFI`.</small> |
| <code>a&nbsp;⌽GI&nbsp;b</code> | Binary shift `b` by `a` bits (`Shift`). <small>Equiv. to `b×2*a`.</small> | <code>≢GI&nbsp;b</code> | Base-10 string length (`b.StrLen`, APL int) |
| <code>a&nbsp;⌈GI&nbsp;b</code><br><code>a&nbsp;⌊GI&nbsp;b</code> | Maximum or minimum of `a` and `b` | <code>⊥GI&nbsp;b</code> | Decode `b` to base-10 string (`gmpz.Get b`) |
| <code>a&nbsp;*∘\|GI&nbsp;(e&nbsp;m)</code><br><code>m&nbsp;\|∘*GI&nbsp;(a&nbsp;b)</code> | Modular power `m\|a*e` or `m\|a*b` (`PowM`) | <code>⊤GI&nbsp;b</code> | Encode base-10 `b` to new `gmpz` (`gmpz.New b`) |
| <code>a&nbsp;×∘\|GI&nbsp;(b&nbsp;m)</code><br><code>m&nbsp;\|∘×GI&nbsp;(a&nbsp;b)</code> | Modular product `m\|a×b` (`MulM`) | ||
| <code>a&nbsp;+∘×GI&nbsp;(b1&nbsp;b2)</code><br><code>a&nbsp;-∘×GI&nbsp;(b1&nbsp;b2)</code> | `a + b1×b2` or `a − b1×b2` (fresh `gmpz`) | <code>⎕UCS&nbsp;GI&nbsp;b</code> | `gmpz` ↔ Unicode string via UTF-8 |
| <code>a&nbsp;⍳GI&nbsp;i</code> | Lowest bit index of `a` equal to `i` (`UL_MAX` if none) | | |
| <code>a&nbsp;⌷GI&nbsp;b</code> | Bit `a` of `b` (`b.Bit[a]`, APL `0`/`1`) | | |
| <code>a&nbsp;≢GI&nbsp;b</code> | String length of `b` in base `a` (`StrLenInBase`) | | |
| <code>a&nbsp;⊥GI&nbsp;b</code><br><code>a&nbsp;⊤GI&nbsp;b</code> | `a gmpz.Get b` (string in base `a`)<br>`a c.Set b` (new `gmpz` from base-`a` string) | `⊥GI b`<br>`⊤GI b`| `b` → APL num. string in base 10<br>New *gmpz* with value `b` |
| <code>a&nbsp;○GI&nbsp;b</code> | If `a`=1, get next prime after `b`.<br>If `a`=¯1, get prime prior to  `b`.<br> If `a` is 0, tests if `b` is a prime. | <code>○GI&nbsp;b</code> | Is `b` a prime?<br><small>`2`=*yes*, <br>`1`=*probably*,<br>`0`=*nope*</small> |

---

## **8. Thread Safety & Multi-Core Isolates**

* **Dyalog Threads (`&`)**:  Shared scratch buffers (`statics[0..2]`), RNG state (`Rand`, `RandB`, `RandSeed`), and `GI` expressions are thread-safe via `:Hold`. If two threads mutate the *same* `gmpz` instance concurrently, guard that instance with `:Hold` or give each thread its own `Copy`.

* **True Multi-Core Parallelism (`isolate`)**: Dyalog threads multiplex on one OS thread and block during `⎕NA` calls. To run heavy GMP routines (`NextPrime`, `ProbabPrime`, `PowM`, large `Fac`) across multiple CPU cores in separate OS processes, use Dyalog's `isolate` workspace: 

  1. Load `gmpz` inside isolates using **`2 isos.⎕FIX`** (left argument `2` returns the character name `'#.gmpz'`, avoiding forbidden cross-process class references).

  2. **Never pass `gmpz` instances across isolate boundaries**—each isolate has its own `libgmp` address space. Serialize via **`Freeze`/`Thaw`** (fastest binary transfer), **`Bits`**, or **Base-62 strings** (`GetInBase 62`).


```apl
      'isolate' ⎕CY 'isolate'
      isos← isolate.New¨ 4⍴⊂''
      _← 2 isos.⎕FIX ⊂'gmpz/gmpz.dyalog'
      
      ∇ resState← seedState PrimeWorker offset; p; i
         p← gmpz.New0 ⋄ p.Thaw seedState ⋄ p.Add offset
         :For i :In ⍳40 ⋄ p.NextPrime p ⋄ :EndFor
         resState← p.Freeze
      ∇
      _← isos.⎕FX ⊂⎕NR 'PrimeWorker'
      
      seedState← (1536 (gmpz.New 0).Shift 2).Freeze
      futures← (4⍴⊂seedState) isos.PrimeWorker 100000× ⍳4
      primes← { (gmpz.New0).Thaw ⍵ }¨ futures
      ⎕EX 'isos' 
```
      
   * (Rule of thumb: use threads `&` for fast operations `<5 ms`; use isolates when individual GMP calls take `>5–10 ms` so multi-core gains outweigh IPC serialization.)*
      
---
      
## **9. Errors**
      
Public entry points trap internal failures and re-signal `⎕DMX` at your call site. Set `gmpz.DEBUG← 1` to trace allocations/frees of *gmpz* objects; `DEBUG` sets each *gmpz* object to display with its pointer address (think of it as a unique id), so you can see when each object is allocated and freed. `DEBUG← 2` will also trace when internal or user random state objects (`rso`'s) are allocated of freed. Finally, setting `DEBUG← 2` in the class file before loading will trace the loading (`⎕NA`) of each *mpz* "raw" method (function), as well as showing the allocation of three internal scratchpad *gmpz* objects.
      
|Error Name | `EN` | Cause |
| :--- | :---: | :--- |
| `noGmpÊ` | 22 | `libgmp` or `libc` shared library not found |
| `gmpLoadÊ` | 11 | One or more GMP routines failed to bind (GMP `< 6.3`?) |
| `badInitÊ` | 11 | `malloc` or `mpz_init` failed |
| `badAplÊ` | 11 | Non-integer/vector APL value, `>34` digits, even `b` in `Jacobi`, or base outside `2…62` |
| `badObjÊ` | 11 | Invalid integer string or freed/null `gmpz` pointer |
| `badIntÊ` | 11 | Too big for target APL type (`IntL`: C `long`; `IntDF`: 34 digits; `Float`: 1024 bits) |
| `badBitsÊ` | 11 | `Bits← ` or `ImportBits` received non-boolean data |
| `badBitValÊ` | 11 | Bit value is not `0` or `1` |
| `badBitIxÊ` | 3 | Bit index `< ⎕IO` or `> UL_MAX` |
| `baseXtraÊ` | 11 | Left `base` given with a non-string argument |
| `divZÊ` | 11 | Zero divisor or zero modulus (`Div`, `DivRem`, `Divexact`, `MulM`, `PowM`, `Invert`) |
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
| `unknownÊ` | 11 | Unsupported primitive glyph passed to `GI` |
      
      ---

## **10. Referenced Constants**
|Constant Name | Value | Notes |
| :--- | :--- | :--- |
| `INFINITY`<br>`INF` | UL_MAX | maximum-possible index.<br>See `Iota`, `Scan`, and `⍳GI`.  |
| `UL_MAX`  | UI64_MAX <small>on mac/linux</small><br> UI32_MAX <small>on windows</small> | largest C-<small>language</small> *unsigned* "long integer" |
| `IL_MAX` | `¯1+ 2* 63` <small>on mac/linux</small><br>`¯1+ 2* 31` <small>on windows</small> | largest  C-<small>language</small> *signed* "long integer" |
| `UI64_MAX` | `¯1+ 2* 64`| largest 64-bit unsigned integer |
| `UI32_MAX` | `¯1+ 2* 32`|  largest 32-bit unsigned integer |
| `I128_MAX`   | `¯1+ 10* 34` | 33 decimal digits: largest exact APL integer <small>(`⎕FR=1287`)</small>. |

## **Appendix: Worked Examples** (`gmpz/examples.dyalog`)
      
`gmpz/examples.dyalog` provides two self-contained demonstrations—key generation, Unicode UTF-8 encoding/decoding, modular exponentiation, and modular inverse—using both the method API and `GI`: 
      
  ```apl
      ]load gmpz/examples
   ⍝  Using gmpz in-place methods
      examples.Rsa '🐱 This is a cat 🐱'
   ⍝  Using the primitive-style GI operator       
      examples.Diffie '🐱 This is a cat 🐱'    
  ```
