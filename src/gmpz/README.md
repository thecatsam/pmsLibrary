## ***gmpz***: A Dyalog APL class with an APL-style helper operator *GI*

* Backed by GMP mpz calls (libgmp)  •  Nov 2026 Edition (2026-11-30)
* For Dyalog APL v20 or later (developed with v21) and GMP 6.3 or later. 
* [Tested on macOS; designed for macOS, Linux, and Windows]


## **0\. Setup**

```
   ]load gmpz/gmpz
[*GMPZ*]
   ⎕FR ⎕PP← 1287 34        ⍝  Optional. (See notes below).
```

* Requires Dyalog APL v20 or later (64-bit)
* Requires the GMP 6.3 shared library (*libgmp*) or later.
   * Install it from https://gmplib.org/ in a standard location so `gmpz` can find it.
   * `PrevPrime` uses **mpz\_prevprime**, which does not exist in earlier GMP versions; an older library fails with signal `gmpLoadÊ`.
* Inside the class, (`⎕IO ⎕ML ⎕PP ⎕FR)← 0 1 34 1287`. 
* Some routines like `Add` will use 64-bit integers directly (without conversion), which may be more efficient.
   * Set `⎕FR←1287` in your own session if you want to pass 64-bit integers directly to *gmpz* routines. Numeric literals of more than 16 digits are read using the `⎕FR` in force when the code is fixed or entered, so for big constants in saved code, ***use strings.***

## **1\.  Creating and reading values**

```
   a← ⎕NEW gmpz                         ⍝ a set to 0
   a← gmpz.New0                         ⍝ Also: a set to 0
   b← gmpz.New ¯2                       ⍝ b set to ¯2 from an APL integer
   a← ⎕NEW gmpz '¯1234567 89012345678'  ⍝ from a string: (¯) or (-) ok. 
   a← ⎕NEW gmpz '2 345 678'             ⍝ Blanks after 1st digit ok (and ignored)!
   a← ⎕NEW gmpz ('bee cafe' 16)         ⍝ from a hex string 0XBEECAFE
   ⌷a                                   ⍝ show value of a in decimal string form
174
   b← 16 gmpz.New 'bee cafe'            ⍝ Also: from a hex string 0XBEECAFE
   a← ⎕NEW gmpz ('10101110' 2)          ⍝ from a signed string in base 2 (174 dec.)
   a b c← gmpz.New¨ 0 1 2               ⍝ Initialise 3 items: a, b, and c as 0 1 2
⍝  
   b.Set a                              ⍝ copy the value of another gmpz into b
   16 b.Set 'bee cafe'                  ⍝ Set b to a new string value (in base 16)
   b.Bits←0 1 0 1 0 1 1 1 0             ⍝ b reset from booleans in two's complement (174 dec.)
   c← a.Copy                            ⍝ c, a new, independent gmpz copying a's value
   ⌷c                                   ⍝ Show value of c in decimal string form
174 
```

**Assignment aliases *vs* copies.** <br>`b← a` makes `b` and `a` the *same* object, so `b.Inc` changes `a` too. Use `b← a.Copy` for an independent copy.

| Syntax | Result |
| :---- | :---- |
| `str← ⌷c`<br>`str← c.String` | `c` in base 10 as a string (any length). `⌷` is the default property. |
| `c← ⎕NEW gmpz`<br>`c← gmpz.New0` | Create a **new** *gmpz* object `c`, with value `0`. |
| <code>c←&nbsp;⎕NEW&nbsp;gmpz&nbsp;b</code><br><code>c←&nbsp;gmpz.New&nbsp;b</code><br><code>c←&nbsp;base&nbsp;gmpz.New&nbsp;b</code> | Create a **new** *gmpz* object `c` from `b` (see `c.Set` for what `b` may be). With `base`, `b` must be a string in that base (2…62). `⎕NEW gmpz (b base)` is the same. |
| `{c}← {base} c.Set b` | Overwrite `c` with `b`.  Returns `c` itself, so calls chain: `(c.Set 5).Inc`.<br><small>`b` is a *gmpz* object, an APL *integer*, a *float*/*decimal float* with an integer value, an *integer string* (base 10, or `base` if given), or an APL *boolean vector* of at least 2 items (two's complement, leading bit is the sign).</small> |
| `d← c.Copy` | A **new**, independent *gmpz* `d` with the same value as `c`. (Plain `d← c` only aliases.) |
| `int← c.IntL` | `c` as a C *long* (Unix: 64-bit; Windows: 32-bit) APL integer. Error `badIntÊ` if it doesn't fit. Always a decimal float (`⎕DR` 1287). |
| `int← c.IntDF` | `c` as an APL integer in decimal-float form: exact up to 34 digits (±`¯1+10*34`). Error `badIntÊ` if it can't be represented exactly. Always a decimal float (`⎕DR` 1287). |
| `ok int← c.VFI` | `1 n` if `c` fits in 34 decimal digits (see `IntDF`), else `0 0`. Never errors. Like APL `⎕VFI`. |
| `str← c.GetInBase n` | `c` as a string in base `n` (2 ≤ `n` ≤ 62). <small> `c.GetInBase 62` can be used to save a *gmpz*'s value efficiently in a file, without concerns about file encoding, since it only uses letters (a-z, A-Z) and digits. Its inverse is `62 c.Set`.</small> |
| <code>str←&nbsp;{base}&nbsp;gmpz.Get&nbsp;b</code> | `b` (a *gmpz*, an APL integer or a *decimal* string) as a string in `base` (default 10). |
| `int← c.StrLen` | Number of characters in `⌷c`, including any leading *minus sign* (`¯`). Same as `≢⌷c`, without building the string. |
| <code>int←&nbsp;c.StrLenInBase&nbsp;n</code> | Same as `≢c.GetInBase n` but faster. 2 ≤ `n` ≤ 62. |
| `int← c.BitLen` | Minimum bits to hold `c` in two's complement, *including the sign bit*. Equals `≢c.Bits`, but *faster*. |
| `int← c.Signum` | The sign of `c`: `¯1`, `0`, or `1`. |
| `f← c.Float` | `c` as an approximate APL float. Signals `badIntÊ` if `c` has more than 1024 bits. |
| `bool← c.Even`<br>`bool← c.Odd` | 1 or 0 (visible). |
| `bool← c.Bit[i1 i2…]` | Read bits at the given indices. See §5. |
| `c.Bit[i1 i2…]← bool` | Write bits at the given indices. See §5. |
| `bool← c.Bits` | All of `c` as a boolean vector in two's complement, sign bit first. Equivalent to `⌽c.Bit[⍳c.BitLen]`, but faster. <small>A very efficient way to save *mpz* values in the workspace for use in a future session. Its inverse is `c.Bits← bool`.</small> |
| `c.Bits← bool` | Replace all of `c` with a two's-complement boolean vector (leading bit is the sign). `c.Bits←1` sets `¯1`; an empty vector sets `0`. Same as `c.ImportBits bool`.  <small>See `bool← c.Bits`.</small>|
| <code>bits←&nbsp;c.ExportBits&nbsp;w</code> | As `c.Bits` but exactly `w` bits wide (sign-extended), `w ≥ c.BitLen`. `0` means the minimum.  |
| <code>{c}←&nbsp;c.ImportBits&nbsp;bits</code> | Same as `c.Bits← bits`. Returns `c` (shy **alias**). |
| <code>{c}←&nbsp;c.ImportUnicode&nbsp;s</code> | Import APL char vector `s` (or `⎕UCS s`) into `c` via *UTF‑8*. Returns `c` (shy **alias**). |
| `s← c.ExportUnicode` | `c` converted to an APL char vector (Unicode string) via *UTF‑8*. |
| `int← c.ptr` | Address of the underlying *gmpz* object. Use with care to avoid ***destabilizing*** APL. |

**IntL or IntDF?** IntL is the machine *long* integer (64-bit on Unix or Mac; 32-bit on Windows). IntDF can be as big as an APL *decimal float* can hold exactly (34 digits). To display or manipulate in APL, set  <code>⎕FR&nbsp;⎕PP←1287&nbsp;34</code> in your session. Use `VFI` to test safely.

**Memory:** A *gmpz* object and its GMP storage are allocated for you. They are freed automatically when the object goes out of scope, when `⎕EX` is executed on the object, when the workspace is cleared, or when the session ends. The random-number state is created the first time you call Rand, RandB or RandSeed; it is similarly managed.

**Tracing.** Set `gmpz.DEBUG←1` in the session to trace subsequent allocations and frees. Setting `DEBUG←2` in the class source (before loading *gmpz*)) also traces the random state object allocations/frees and displays the library binding for all *gmpz* functions.

**Not saved with the workspace.** *gmpz* objects hold raw C pointers: they should ***never*** be used after a `)LOAD` or `⎕OR` and never loaded via `)COPY` or `⎕CY`: you ***must*** create them anew in each session to safely continue.  (You can import and export them efficiently as APL booleans (see `obj.Bits`) or as strings (see `⌷obj`).

**Resources.** When making calls, check argument sizes carefully: GMP stops the whole process if it runs out of memory. Methods such as `Fac`, `Pow`, `Shift` and `RandB` will gleefully accept arguments up to `¯1+2*64` that may require exabytes of data, so a mistyped argument (say `c.Fac 1E12`) will end your session *with prejudice*. 

## **2\.  The operating model**

Most methods operate in place on a `gmpz` class instance. The receiver (the *target*) is written `c` throughout; the arguments are `a` (left) and `b` (right). Every method's syntax is given in the tables in APL trad-function form. The generic shape, with `Fn` standing for any method name, is:

`{d}← {a} c.Fn b`

* `{a}` — the left argument `a` is **optional**. Where a table shows `{a}`, omitting it defaults `a` to the receiver `c`. A plain `a` (no braces) is **required**.
* `{d}←` — the result `d` is **shy** (not displayed in the session). A plain `d←` result is visible.
* **`{c}←` — the result is the receiver `c` itself: an *alias*, not a copy.** The method overwrites `c` in place and returns that same object (shy), so calls **chain**: `c.Copy.SetBit 5` copies `c`, sets bit 5 of the copy, and returns that copy; `(c.Set 5).Inc` sets `c` to 5 then increments it. Only `New`, `New0` and `Copy` (and the shy `rem`/`st`/`rso` results below) return a *new* object.
* Shy results that are **not** the receiver use a different name: `rem` (DivRem, SqrtRem — a new *gmpz*), `st` (GcdExt — a pair of new *gmpz*'s), `rso` (RSNew — a new random-state object), `old` (RandSeed — a string).

```
   c← gmpz.New ⎕D[?100⍴10]     ⍝ c is some big number
   c.Add b                     ⍝ c ← c + b.
   a c.Add b                   ⍝ c ← a + b.  c's value replaced.
   ⌷(c.Set 5).Inc              ⍝ c ← 5 ⋄ c+← 1 ⋄  ⎕←'6'
```

Arguments (`a`, `b`) may each be:

* a *gmpz* object (used directly, never copied);
* an APL integer (positive or negative, a whole-number scalar of up to 34 digits when `⎕FR←1287`; beyond a C long, it is converted through its decimal string — pass a string directly for anything bigger);
* an integer string. Both APL and standard minus signs '`¯-`' are accepted on input; the APL sign '`¯`' is returned on string output.

An argument may repeat another argument or the receiver: `c c.Mul c` is safe: it means `c← c×c` just like `c.Mul c`. To augment `c`, use `a c.AddMul b` and `a c.SubMul b`.

Non-gmpz arguments are copied into hidden scratch *gmpz* objects for efficiency. All `gmpz` calls (including those via the APL-style operator `GI`) are thread-safe via APL `:Hold`. Concurrent mutations of your own `gmpz` objects are your responsibility.

A non-integer APL number signals `badAplÊ`, as does a numeric vector (including a boolean vector, except where a boolean vector is the documented input, as for `Set`/`Bits`). A single scalar 0 or 1 is just an integer.

**Which methods take what:**

* **Dyadic, left argument defaults to the receiver:** `Add, Sub, Mul, MulM, Div, DivRem, Gcd, Lcm, Divexact, Pow, PowM, Invert, Jacobi, And, Or, Xor, HamDist, TestBit, Scan, Iota, Congruent, Cmp, Lt, Le, Eq, Ne, Ge, Gt, Bin` (Bin's left argument is `n`). Syntax: `{c}← {a} c.Fn b`, logically `c← a Fn b`, or `c← c Fn b` if `a` is omitted. (`Invert`, `Jacobi`, the comparisons, `TestBit`, `Scan`, `Iota`, `HamDist` and `Congruent` return a visible value instead of `{c}`; see their rows.)
* **Dyadic, left argument required:** `Res` (`m c.Res b`), `Shift`/`ShiftFloor` (`h c.Shift b`), `AddMul`/`SubMul` (augment: `c+← a×b`, `c-← a×b`). Logically `c← a Fn b`; there is no default.
* **Niladic, in place:** `Neg, Abs, Com, Inc, Dec, Sqrt`. To set `c` to `−b`, write `(c.Set b).Neg`; to set `c` to `|b`, write `(c.Set b).Abs`.
* **Right argument only** (a value is built from it; it does not default to the receiver): `Fac, Fib, Primorial, NextPrime, PrevPrime, PrevPrime2, SqrtRem, Rand, RandB, ProbabPrime, Divisible`. Logically `c← Fn b`. To use the receiver's current value, pass it: `c.NextPrime c`.
* **Mutating bit methods** (`SetBit, Flip, FlipTest`) act on the receiver only (no left argument). To change a bit of another *gmpz*, call the method on that object (or a `Copy` of it): `d← c.Copy.SetBit 25` copies `c`, sets the bit in the copy, and returns that copy. (`SetBit n 0` clears a bit; there is no separate `ClrBit` method.)

## **3\.  Arithmetic methods (in place)**

`{a}`: if `a` is omitted, it defaults to the receiver `c`. `{c}←` returns `c` itself (shy **alias**, chainable) — see §2.

| Syntax                |  Notes |
| :------------------------------------------------------------------- | :---- |
| <code>{c}←&nbsp;{a}&nbsp;c.Add&nbsp;b</code> | `c ← a + b` |  |
| `{c}← {a} c.Sub b` | `c ← a − b`. |
| `{c}← {a} c.Mul b` | `c ← a × b` |
| <code>{c}←&nbsp;{a}&nbsp;c.MulM&nbsp;(b&nbsp;m)</code> | `c ← m\|a×b`.  Modular multiplication (not a GMP intrinsic; intermediates are space-intensive). If `m=0`, signals `divZÊ`.  |
| `{c}← a c.AddMul b` | `c+← a×b`. Increments `c`.  |
| `{c}← a c.SubMul b` | `c-← a×b`. Decrements `c`.  |
| `{c}← {a} c.Div b` | `c ← ⌊a ÷ b`. Floored (rounds toward ¯∞), like APL's `⌊a÷b`. Signals `divZÊ` if `b` is 0. |
| `rem← {a} c.DivRem b` | `c ← ⌊a÷b`, returns `rem ← b\|a`. Same floored quotient as `Div`. `rem` is a **new** *gmpz* (shy), not an APL integer and not an alias. `divZÊ` if `b` is 0. |
| `{c}← m c.Res b` | `c ← m\|b`. APL residue, floored (sign follows `m`). `0\|b` is `b`, as in APL. |
| `{c}← {a} c.Gcd b` | `c ← a∨b`. Greatest common divisor, `≥0`.  |
| `{c}← {a} c.Lcm b` | `c ← a∧b`. Least common multiple, `≥0`. |
| `{c}← {a} c.Divexact b` | `c ← a ÷ b`. Fast division, but valid only when `b` divides `a` exactly (otherwise the result is undefined). `divZÊ` if `b=0`.  |
| `{c}← {a} c.Pow n` | `c ← a*n`. `n` must be a non-negative APL integer fitting in a C unsigned long (`powÊ` otherwise).  |
| `{c}← {a} c.Pow ÷n` | `c ← ⌊a*÷n`. `n`-th root, truncated toward 0. `n` must be a positive integer; if `a<0`, `n` must be odd.  |
| `{c}← c.Sqrt` | `c ← ⌊c*0.5`. Square root in place (niladic). Signals `sqrtNegÊ` if `c<0`.  |
| `{c}← {a} c.PowM (e m)` | `c ← m\|a*e`. Modular exponentiation. `e` and `m` may be *gmpz*, integer or string. If `e<0` or `m<0`, signals `powÊ`; if `m=0`, signals `divZÊ`.  |
| `rc← {a} c.Invert m` | `c ← a⁻¹ mod m`. Returns 1 if the inverse exists, 0 if not (then `c` is meaningless). `m` must be positive: `m<0` signals `powÊ`; `m=0` signals `divZÊ`. Visible result; `c` is overwritten. |
| `{c}← h c.Shift b` | `c ← b × 2*h`. Binary shift. `h>0` left, `h<0` right (truncating toward 0). Left argument `h` is **required**; it may be an integer, integer string or *gmpz* (non-integers signal `shiftÊ`).  |
| <code>{c}←&nbsp;h&nbsp;c.ShiftFloor&nbsp;b</code> | `c ← ⌊b × 2*h`. Like `Shift`, but a right shift *floors* (toward ¯∞): `¯1 c.ShiftFloor ¯7` is `¯4`, where `Shift` gives `¯3`.  |
| `{c}← c.Neg` | `c ← −c`. Niladic. For `c← −b`: `(c.Set b).Neg`.  |
| `{c}← c.Abs` | `c ← \|c`. Niladic. For `c← \|b`: `(c.Set b).Abs`.  |
| `{c}← c.Fac n` | `c ← !n`. `n ≥ 0`; `n` may be an integer, string or *gmpz*, at most `¯1+2*64` (Windows: `¯1+2*32`), else `facBadÊ`.  |
| `{c}← c.Inc` | `c+← 1`. Niladic.  |
| `{c}← c.Dec` | `c-← 1`. Niladic.  |
| `bool← c.Divisible b` | `1` if `b` divides `c`, else `0`. If `b=0`, the result is `1` only if `c` is 0. Visible result; `c` is unchanged. |

```
    c← ⎕NEW gmpz
    2 c.Pow 200                    ⍝ c ← 2*200
    c.Mul 3                        ⍝ c ← c × 3
    1000 c.Res c                   ⍝ c ← 1000|c
    ¯7 c.Shift c                   ⍝ c ← c ÷ 2*7, i.e. shift bits right.
    c.Pow ÷2                       ⍝ c ← √c (truncated toward 0)
    c.Fac 100                      ⍝ c ← !100
    r← ⎕NEW gmpz
    7 r.PowM 128 13                ⍝ r ← 13|7*128
    c.Neg                          ⍝ c ← -c
```

**Floored division:** Div, DivRem and Res are floored (round toward ¯∞), matching APL's `⌊⍺÷⍵` and `⍺|⍵`. This differs from C, where integer division `/` truncates toward zero. Right Shift truncates toward zero, so that identity holds for Div/Res but not for right Shift. The n-th root, `Pow ÷n`, also truncates toward zero, which only matters for negative `a` with odd `n`.

## **4\.  Comparison**

There are no `<` or `>` methods — use the named forms below or use `<GI`, `>GI`, etc. If `a` is omitted, it defaults to the receiver. If `b` is an APL integer in the signed 64-bit range, a fast(er) signed-integer comparison is used.

| Syntax | APL equivalent | Returns |
| :---- | :---- | :---- |
| <code>rc←&nbsp;{a}&nbsp;c.Cmp&nbsp;b</code> | `×a−b` | `¯1, 0 or 1` |
| `rc← {a} c.Lt b` | `a < b` | `0 or 1` |
| `rc← {a} c.Le b` | `a ≤ b` | `0 or 1` |
| `rc← {a} c.Eq b` | `a = b` | `0 or 1` |
| `rc← {a} c.Ne b` | `a ≠ b` | `0 or 1` |
| `rc← {a} c.Ge b` | `a ≥ b` | `0 or 1` |
| `rc← {a} c.Gt b` | `a > b` | `0 or 1` |

```
   c.Gt 100                       ⍝ is c > 100 ?
1
   '1234567890123456' c.Eq y      ⍝ string vs gmpz
0
```

## **5\.  Retrieving and manipulating bits**

`a.Bit[ix]` reads or writes individual bits in place. The least significant bit is at index `0` if `⎕IO=0`, and at index `1` if `⎕IO=1`.

```
a← ⎕NEW gmpz 15             ⍝ 1111₂
a.Bit[0 1 2]← 0             ⍝ a is now 8 (1000₂)
a.Bit[3]                    ⍝ → 1
a.Bit[0 1 2]← 1 0 1         ⍝ set several bits at once → a is 13 (1101₂)
a.Bit[0 2 3]                ⍝ read several bits → 1 1 1
a.Bit[2]← 0                 ⍝ clear bit 2 → a is 9 (1001₂)
a.BitLen                    ⍝ 5: bits in two's complement, including the sign bit
a.Bits                      ⍝ 0 1 0 0 1   (sign bit first, then most-significant first)
```

| Form | Meaning |
| :---- | :---- |
| `bit← c.Bit[n]` | Read bit (boolean value) at index `n`.  |
| `c.Bit[n]← b` | Set bit at index `n` to `b`, a boolean (1 or 0). |
| `bits← c.Bit[n1 n2 n3]` | Read bits at indices `n1 n2 n3`. Indices may be positive or negative. Honours `⎕IO` for positive indices, which select bits from low to high. Negative indices select from the ***high-order*** bits. Index `¯1` is the first HOB, i.e. the sign. |
| <code>a.Bit[n1&nbsp;n2&nbsp;n3]←&nbsp;1&nbsp;0&nbsp;1</code><br><code>a.Bit[n1&nbsp;n2&nbsp;n3]←&nbsp;1</code> | Set one or more bits (one value per index, or one value for all). Honours `⎕IO` for positive indices, which select bits from low to high. Negative indices select from the high-order bits. Index `¯1` is the first HOB, i.e. the sign. |
| `bits← c.Bits` | **All** bits as a boolean vector in two's complement, sign bit first (the reverse of `c.Bit[⍳c.BitLen]`). |
| `c.Bits← 1 0 1` | Replace **all** the bits of object `c`; the leading bit is the sign. `c.Bits←1` sets `c` to `¯1`; an empty vector sets it to `0`. |
| `bits← c.ExportBits w` | As `c.Bits` but exactly `w` bits wide (sign-extended), `w ≥ c.BitLen`. `0` means the minimum. |
| `{c}← c.ImportBits bits` | Same as `c.Bits← bits`. Returns `c` (shy **alias**). |

Values assigned to bits must be `0` or `1` (else `badBitValÊ`). Setting a bit beyond the current length to 1 is valid; the object grows automatically. Clearing high-order bits shrinks it.

Note: Although GMP stores values internally in sign-magnitude form, all bitwise operations and shifts emulate infinite-width two's complement arithmetic. Non-negative integers are treated as having an infinite prefix of 0 bits and negative integers an infinite prefix of 1 bits, while left and right bit shifts correspond to exact multiplication and (truncating) division by `2*b`.

### **Whole-number bitwise operations**

| Syntax | Meaning |
| :---- | :---- |
| `{c}← {a} c.And b` | `c ← a ∧ b`, bit by bit.  |
| `{c}← {a} c.Or b` | `c ← a ∨ b`, bit by bit.  |
| `{c}← {a} c.Xor b` | `c ← a ≠ b`, bit by bit.  |
| `{c}← c.Com` | `c ←` bitwise NOT of `c` (that is, `¯1−c`). Niladic, in place.  |
| `n← c.PopCount` | Number of 1 bits. A negative number has infinitely many, so the result is `gmpz.INFINITE` (Unix: `¯1+2*64`; Windows: `¯1+2*32`). Visible; `c` unchanged. |
| <code>n←&nbsp;{a}&nbsp;c.HamDist&nbsp;b</code> | Hamming distance: the number of bit positions where `a` and `b` differ (`gmpz.INFINITE` if exactly one is negative). Visible; `c` unchanged. |

### **Bit methods (alternatives to the Bit property)**

All of these honour the caller's ⎕IO for their bit positions. A position below `⎕IO` signals `badBitIxÊ`.

| Syntax | Meaning |
| :---- | :---- |
| `bit← {a} c.TestBit n` | Returns (visible) bit `n` (`1`\|`0`) of `a` (`c` if omitted). `a` may be a *gmpz*, APL integer, or integer string (read-only). |
| `{c}← c.SetBit n [val]` | Sets bit `n` of `c` to `val` (`1`\|`0`; default `1`): `c.SetBit 5` or `c.SetBit 5 0` (the latter clears the bit). Returns `c` (shy **alias**, chainable: `c.Copy.SetBit 5`). Subsumes GMP's *setbit* and *clrbit*. |
| `{c}← c.Flip n` | Complements bit `n` of `c`. Returns `c` (shy **alias**). |
| `bit← c.FlipTest n` | Complements bit `n` of `c`, and returns the new ***value*** of that bit (visible). |
| `pos← {a} c.Iota bit` | Returns (visible) the index of the lowest bit equal to `bit` (`0` or `1`), counted in your `⎕IO`. Like APL `a⍳bit`. |
| <code>pos←&nbsp;{a}&nbsp;c.Scan&nbsp;(start&nbsp;bit)</code> | Like `Iota`, but begins the search at index `start` (in your `⎕IO`). |

When a searched-for bit is not found, Iota and Scan return `gmpz.INFINITE` (`¯1+2*64` on *Unix* systems, `¯1+2*32` on *Windows*), *not* adjusted for `⎕IO`.

## **6\.  Random numbers**

Uses GMP's Mersenne Twister; its state is created on first use of a random number function and seeded from system entropy by default (it can be changed via RandSeed). Rand and RandB are `⎕IO`-sensitive.

```
   c← ⎕NEW gmpz '123456789012345678901234567890'
   gmpz.RandSeed 42                            ⍝ seed (like gmp_randseed_ui)
   r← ⎕NEW gmpz
   r.Rand c                                    ⍝ r ← uniform in 0 ≤ r < c
   ⌷r.RandB 256                                ⍝ r ← uniform in 0 ≤ r ≤ 2*256−1
```

| Syntax | Meaning |
| :---- | :---- |
| `{c}← {rso} c.Rand b` | Sets `c` to a uniform random integer in `0 ≤ r < b` (`⎕IO←0`) or `1 ≤ r ≤ b` (`⎕IO←1`). Honours `⎕IO`. Optional `rso` is a ***random state object*** (see below). Returns `c` (shy **alias**). Signals `randÊ` if `b ≤ 0`. |
| `{c}← {rso} c.RandB nbits` | Sets `c` to a uniform random integer in `0 ≤ r < 2*nbits` (`⎕IO←0`), shifted by `⎕IO` as for `Rand`. Honours `⎕IO`. Returns `c` (shy **alias**). Signals `randÊ` if `nbits < 0`. |
| `rso← gmpz.RSNew seedU8` | Creates a **new** random-state object seeded with `seedU8` (shy result). Pass it as the left argument of `Rand`, `RandB` and `RandSeed`. |
| <code>old←&nbsp;{rso}&nbsp;gmpz.RandSeed&nbsp;seedU8</code> | Seeds with an unsigned `seedU8`; returns the old seed (shy) as a string. `RandSeed 0` reseeds from system entropy. |

By default, there is a shared *random-state object*, `rso`, for all calls 
to methods `Rand, RandB,` and `RandSeed`;
all calls to these methods for any object alter that shared state. The user can establish any number of additional
`rso`'s using the call 

&emsp;&ensp;`rso← gmpz.RSNew seedU8`, where `seedU8` is an unsigned integer.

`RSNew` creates a new `rso` and calls `RandSeed seedU8` (see above).
That new `rso` can be passed as the *left* argument to each of the methods above. ***Non-shared `rso`'s are explored no further here.***

## **7\.  Primes and number theory**

```
⍝  rc: 2 definitely prime, 1 probably prime, 0 not prime
   rc← c.ProbabPrime ⍬        ⍝ ⍬ or 0: default of 24 (Miller-Rabin reps).
   rc← c.ProbabPrime 15       ⍝ See note below.
   c.NextPrime n              ⍝ c ← next prime > n
   c.PrevPrime n              ⍝ c ← greatest prime < n. See below.
   (c rc)← c.PrevPrime2 n     ⍝ Equiv to ⌽(c.ProbabPrime 0)(c.PrevPrime n)
   rc← {a} c.Jacobi b         ⍝ Jacobi symbol (a/b): ¯1, 0 or 1. 
                              ⍝ b must be odd (badAplÊ if even).
   rc← {a} c.Invert m         ⍝ modular inverse (see §3)
```

| Syntax | Meaning |
| :---- | :---- |
| <code>rc←&nbsp;c.ProbabPrime&nbsp;reps</code> | Tests the receiver `c`. Returns `2` (definitely prime), `1` (probably prime), or `0` (not prime), visible. `reps` is required: `⍬` or `0` means the default 24; 15–50 is usual. |
| `{c}← c.NextPrime b` | Sets `c` to the next (pseudo)prime greater than `b`. Returns `c` (shy **alias**). |
| `{c}← c.PrevPrime b` | Sets `c` to the greatest (pseudo)prime strictly less than `b`. Returns `c` (shy **alias**). Signals `noPrevPrimeÊ` if there is none (`b ≤ 2`). |
| `(c rc)← c.PrevPrime2 b` | Like `PrevPrime`, but returns the pair `c rc` (visible): `c` is the receiver (an **alias**, overwritten) and `rc` is the certainty (`2`/`1`, or `0` with `c` meaningless if there is no previous prime). Never signals `noPrevPrimeÊ`. |
| `rc← {a} c.Jacobi b` | Jacobi symbol `(a/b)`: `¯1`, `0` or `1` (visible). `b` must be odd (`badAplÊ` if even). `c` is unchanged. |
| `rc← {a} c.Invert m` | Modular inverse; see §3. |

* `c.ProbabPrime n` performs `n` iterations of various tests to increase the confidence that the number `c` is prime. By default, when `n` is shown as `0` or `⍬`, `24` such tests are conducted; reasonable values of `n` are typically between `15` and `50`. ProbabPrime returns `2` (**definitely prime**), `1` (**possibly prime**), or `0` (**not prime**).

* `PrevPrime` relies on GMP's mpz\_prevprime (GMP 6.3+), which sets `c` to the greatest prime strictly less than `n`. If there is no such prime (`n` is `2`), PrevPrime signals `noPrevPrimeÊ`.

* `PrevPrime2` returns `mpz rc` where `rc` is the `ProbabPrime` return code. If there is no previous prime, the result is `2 0`.

* For `ProbabPrime`, `Jacobi` (when `a` is omitted), and `Divisible`, `c` is the number being tested.

### **Further number theory**

| Syntax | Meaning |
| :---- | :---- |
| `{c}← {n} c.Bin k` | `c ← n choose k` (`n` defaults to `c`; `n` may be negative — the generalised binomial). `k` a non-negative integer (`badUIntÊ` otherwise). APL's `k!n` is `n c.Bin k`.  |
| `{c}← c.Fib n` | `c ←` the n-th Fibonacci number (`Fib 0` is 0, `Fib 1` is 1).  |
| `{c}← c.Primorial n` | `c ←` the product of all primes ≤ n.  |
| `rem← c.SqrtRem b` | Sets `c ← ⌊√b` and returns a **new** *gmpz* `rem ← b − c*2` (shy). Signals `sqrtNegÊ` if `b<0`. |
| `st← {a} c.GcdExt b` | Extended gcd: sets `c ← a∨b` and returns the pair `st ← s t` of **new** *gmpz* coefficients (shy), such that `(a×s)+(b×t) = c`. |
| `bool← c.IsSquare` | Is `c` a perfect square? (`0` is a perfect square; negative integers are not.) Visible; `c` unchanged. |
| `bool← c.IsPower` | True if `c` is a perfect power `c ≡ x*k`, where `x>0` and `k>1`. (GMP defines `0` and `1` as perfect powers; `x<0` only if `k` is an odd power.) Visible; `c` unchanged. |
| <code>bool←&nbsp;{a}&nbsp;c.Congruent&nbsp;(b&nbsp;m)</code> | Is `a ≡ b (mod m)`? With `m=0`, true only if `a=b`. Visible; `c` unchanged. |

```
   c← ⎕NEW gmpz
   240 c.GcdExt 46                ⍝ c is 2;  returns s t with 240×s + 46×t = 2
   ⌷52 c.Bin 5                    ⍝ 2598960
   ⌷c.Fib 100                     ⍝ 354224848179261915075
```

## **8\.  The GI operator: primitive-style, non-destructive**

GI wraps the methods so they read like APL primitives. Arguments are never modified; a new gmpz is returned (comparisons, and several monadic and dyadic forms marked below, return APL integer values). GI is also defined in the namespace that holds gmpz, so it can be used from anywhere. Every result is a fresh object with no shared scratch state, so `GI` calls are thread-safe and a result never changes under a later `GI` call.

```
    x← 2 *GI 100                   ⍝ 2*100
    y← x +GI 1                     ⍝ x + 1
    z← 10 |GI y                    ⍝ 10|y   (left is the modulus)
    ⌷ !GI 30                       ⍝ factorial, shown as a string 
    ⊥GI 30                         ⍝ returns APL string '30'
    7 <GI x                        ⍝ comparison → 0/1
```


| Dyadic | Meaning | Monadic | Meaning  |
| :---- | :---- | :---- | :---- |
| `a +GI b` | `a+b` | | |
| `a -GI b` | `a−b` | `-GI b` | negate |
| `a ×GI b` | `a×b` |  `×GI b` | signum (APL int) |
| | |  `?GI b` | random number:<br><small>if `b>0`, in \[`0`,&nbsp;`b`);<br>if `b<0`, in \[`0`,&nbsp;`2*\|b`) (`RandB`).<br>if `b=0`, returns the current random seed.</small> | | |
| `a ÷GI b` | `⌊a÷b` (floored) | | |
| `a ÷∘\|GI b` | division and remainder: a 2-vector of new gmpz's, <small>see note \[1\].</small> | | | 
| `a !GI b` | `a!b` as in APL: `b` choose `a` (`3!GI 5` is `10`) | `!GI b` | factorial |
| `a *GI b` | `a*b` <small>(`b` may be `÷n`)</small> |
| `a <GI b` | Like APL `⍺<b`.  | `<GI b` | `b−1` |
| `≤ = ≥ > ≠` | Like `a<GI b`, returning `0` or `1` | `>GI b` | `b+1` |
| `a ∨GI b` | <small>greatest common divisor</small>, `a∨b` |
| `a ∧GI b` | <small>lowest common multiple</small>, `a∧b` | | |
| `a \|GI b` | `a\|b` (`a` is the modulus) |  `\|GI b` | absolute value |
| `a ≢GI b` | length of the string of `b` in base `a` (APL int) | `≢GI b` | string length (`b.StrLen`, an APL int) |
| | | `⍎GI b` | `b` as an APL int (`IntDF`); signals an error if it does not fit | 
| | | <code>⎕VFI&nbsp;GI&nbsp;b</code> | `ok int` as `b.VFI`, never errors |
| `a ⌽GI b` | shift `b` by `a` bits, `a` a pos. or neg. int |
| `a *∘\|GI (e m)` | `m\|a*e` (PowM) | |
| `a ×∘\|GI (b m)` | `m\|a×b`. Not an intrinsic; uses Mul and Mod| |
| `m \|∘*GI (a b)` | `m\|a*b` (PowM) | 
| `m \|∘×GI (a b)` | `m\|a×b`.| | | 
| `a +∘×GI (b1 b2)` | `a+b1×b2` (AddMul; fresh result) |
| `a -∘×GI (b1 b2)` | `a-b1×b2` (SubMul; fresh result) |
| `a ⍳GI i` | position of the lowest bit of `a` equal to `i` (`0` or `1`); `¯1+2*64` if none (APL int) | 
| | |  `⎕UCS GI b` | `b` a *gmpz*: Convert gmp int to APL Unicode string via *UTF-8*;<br>`b` a char or int vector: Convert string `s` (or `⎕UCS s`) to a *gmpz* int via *UTF-8*. |
| `a ⌷GI b` | bit `a` of `b` (`b.Bit[a]`; APL `0`or `1`). <small>Access low-order bits first. See note \[2\].</small>| `⌷GI b` | `b` as a two's complement bit vector, `b.Bits`. <small>Sign bit and high-order bits first.</small> See note \[2\].|
| | | `~GI b` | bitwise NOT of `b`, i.e. `¯1−b` |
| `a ⌈GI b` | the larger of `a` and `b`  |
| `a ⌊GI b` | the smaller of `a` and `b` |
| `a ⊥GI b` | ***decode:*** convert obj `b` ***to an APL integer string*** in base `a` |`⊥GI b` | ***decode:*** convert obj `b` to an APL integer string in base `10` |
| `a ⊤GI b` | ***encode:*** convert the base `a` object `b` to a gmpz  | `⊤GI b` | ***encode:*** convert the base `10` object `b`  to a gmpz |
| <code>a&nbsp;○GI&nbsp;b</code><br><code>○</code> <small><small>is the APL *circle*</small></small>|<code>a=&nbsp;1</code>: <small> returns *next* prime after `b`</small>;<br>`a=¯1`: <small>returns prime *previous* to `b`</small>;<br><code>a=&nbsp;0</code>: <small>determines if `b` is probably a prime (iter'ns:: 24) |  `○GI b` | Is `b`  probably prime (iter'ns: 24)? Returns an APL int: `2` (probably), `1` (may be), `0` (not) prime.|

Note \[1\]: `(mpz mpz)← a ÷∘|GI b` returns two gmpz's: `( (⌊a÷b), (⌊b|a) )` (calls `DivRem`).

Note \[2\]: `⌷GI` accesses APL boolean values. Compare `⌷` applied to a *gmpz* object, which returns a base-10 string.

Use *gmpz* methods directly when you want to avoid allocating a new object per operation. An unsupported glyph signals `unknownÊ`.

## **9\.  Errors**

Errors in public methods are trapped and re-signalled up the line, so ⎕DMX points at your code.

| Name | EN | Meaning |
| :---- | :---- | :---- |
| noGmpÊ | 22 | GMP library not found |
| gmpLoadÊ | 11 | A GMP routine failed to bind (library older than 6.3?) |
| badInitÊ | 11 | Unable to create object |
| badAplÊ | 11 | Invalid APL value (not a whole-number scalar, or too many digits), or a base outside 2…62 |
| badObjÊ | 11 | Can't convert to a gmpz (e.g. bad string, released object) |
| badIntÊ | 11 | Doesn't fit the requested APL integer type (IntL: C long; IntDF: 34 digits) |
| badBitsÊ | 11 | Bits← vector contains something other than 0 and 1 |
| badBitValÊ | 11 | Bit value must be 0 or 1 |
| badBitIxÊ | 3 | Invalid bit index (below ⎕IO, or too large) |
| baseXtraÊ | 11 | A base was given with a value that is not a string |
| divZÊ | 11 | Division by 0 |
| powÊ | 11 | Invalid power / root / modulus |
| shiftÊ | 11 | Shift value must be an integer |
| facBadÊ | 11 | Factorial of a negative integer, a non-integer, or a value over 2\*64-1 (Windows: 2\*32-1) |
| primeÊ | 11 | Bad reps argument for ProbabPrime |
| noPrevPrimeÊ | 11 | PrevPrime of a number ≤ 2 |
| propSetÊ | 11 | Tried to assign to `a.Bits[i]`; use `a.Bit[i]` |
| badUIntÊ | 11 | Value must be a non-negative integer no larger than a C unsigned long (Bin, Fib, Primorial) |
| sqrtNegÊ | 11 | SqrtRem of a negative number |
| randSeedÊ | 11 | Seed can't be converted to an unsigned integer |
| randÊ | 11 | Arg must be positive (Rand bound ≤ 0, or RandB bits `< 0`) |
| randStateÊ | 11 | Unable to initialise random # state |
| unknownÊ | 11 | Unsupported glyph in GI |

## **10\.  Quick reference and gotchas**

1. In `a c.Op b`, `c` is the destination and is overwritten and `a` is the left argument; in `c.Op b` the receiver is both the left argument and the destination.
2. Res (`|`), Shift/ShiftFloor (`⌽`) and AddMul/SubMul require a left argument; most other dyadic methods default it to the receiver. Neg, Abs, Com, Inc, Dec and Sqrt are niladic. Fac, Fib, Primorial, NextPrime, PrevPrime, PrevPrime2, SqrtRem, Rand, RandB, ProbabPrime and Divisible take only a right argument (plus an optional `rso` for Rand/RandB).
3. Shy results print nothing in the session: every `{c}←` in-place method (arithmetic, `Set`, `SetBit`, `Flip`, `ImportBits`, `ImportUnicode`, `Rand`, `RandB`, …) returns `c` itself as an **alias** and can be chained; `DivRem`/`SqrtRem` (`rem`), `GcdExt` (`st`), `RSNew` (`rso`) and `RandSeed` (`old`) return shy *new* values. Assign the result, or use `⌷` to see a value. Predicates and queries (`Even`, `Odd`, `Divisible`, `TestBit`, `FlipTest`, `Iota`, `Scan`, `ProbabPrime`, `IsSquare`, `IsPower`, `Congruent`, `Cmp` and friends, `Signum`, `Jacobi`, `Invert`, `PopCount`, `HamDist`) are visible and leave `c` unchanged (except `Invert`, which overwrites `c`).
4. Pow's exponent must be an APL non-negative integer `n` or `÷n` (for roots, as in APL). Negative exponents are invalid.
5. DivRem divisors may be any supported argument type and must be non-zero (`divZÊ` if **0**).
6. Use `⌷a` to see the final (string) value. It is more efficient to keep working with gmpz objects, so that no unnecessary conversions to and from strings are needed.
7. Strings may use the high minus `¯` on input; it is converted to `-` by gmpz utilities.
8. The base (2 through 62) can be specified when importing numeric strings; it is not allowed for other argument types.
9. `a.IntL` only succeeds when the value fits a C long (signed 64-bit); `a.IntDF` allows up to 34 digits. Use **VFI** to test safely. Set `⎕FR←1287` in your session if you manipulate integers beyond `2*53`.
10. Copy, don't assign: `b←a` aliases; `b←a.Copy` copies.
11. `⎕IO`: only the bit-position methods (Bit, TestBit, SetBit, Flip, FlipTest, Iota, Scan) and Rand/RandB depend on `⎕IO`.
12. Objects are lost on `)SAVE`/`)LOAD`; huge arguments can exhaust memory and stop the session (see §1).
13. **Thread safety:** Class-level scratch buffers, `Rand`, `RandB`, `RandSeed`, and `GI` expressions are thread-safe across Dyalog threads (`&`). If two threads mutate the ***same*** *gmpz* instance concurrently, guard access to that instance with `:Hold` (or give each thread its own copy).

## **11\.  Multi-Core Execution with Dyalog Isolates**

Dyalog APL threads (`&`) multiplex cooperatively on a single OS interpreter thread and block on `⎕NA` calls. To run CPU-intensive *gmpz* routines (such as `NextPrime`, `ProbabPrime`, `PowM`, or large `Fac`) in true parallel fashion across multiple CPU cores, use Dyalog's built-in `isolate` workspace, which runs each worker in a separate OS process. Details follow.

### Setup & Serialization Rules

* **Load *gmpz* inside each isolate using `2 isos.⎕FIX`:** Passing left argument `2` tells `⎕FIX` to return the character name `'#.gmpz'` rather than a class reference (isolates forbid returning class or function references across process boundaries).
* **Never pass *gmpz* instances across isolate boundaries:** Each isolate has its own OS address space and `libgmp` instance, so raw C pointers (`⍙ptr`) cannot cross IPC boundaries. Serialize values as **Base-62 strings** (`x.GetInBase 62`, `62 p.Set str`) for moderate integers, or **two's-complement bit vectors** (`x.Bits`, `p.Bits← bits`) for very large integers.
* **Reuse a persistent worker pool:** Create `N` isolates once, fix *gmpz* and your worker functions into them, and close the pool with `_← isos.Close` when finished.

```apl
   'isolate' ⎕CY 'isolate'

   ⍝ 1. Spin up 4 worker processes and load gmpz + worker function into each
   isos← isolate.New¨ 4⍴⊂''
   _← 2 isos.⎕FIX ⊂'gmpz/gmpz.dyalog'

   ∇ resStr← seedStr PrimeWorker offset; p; i
     p← gmpz.New0
     62 p.Set ∊seedStr
     p.Add offset
     :For i :In ⍳40
        p.NextPrime p
     :EndFor
     resStr← p.GetInBase 62
   ∇
   _← isos.⎕FX ⊂⎕NR 'PrimeWorker'

   ⍝ 2. Dispatch across all 4 OS cores (returns futures immediately)
   seedStr← (1536 (gmpz.New 0).Shift 2).GetInBase 62
   futures← (4⍴⊂seedStr) isos.PrimeWorker 100000× ⍳4
   primes← (62∘gmpz.New)¨ ⍕¨futures       ⍝ Realize futures and rebuild local gmpz objects
   _← isos.Close
```

### When to Use Isolates vs. Threads (`&`)

* **Use Dyalog Threads (`&`)** for fast, fine-grained arithmetic (`Add`, `Mul`, `RandB`, `GI` expressions) or when workers share mutable *gmpz* instances via `:Hold`.
* **Use Isolates (`isolate.New`)** when individual GMP operations take **> 5–10 ms** of CPU time so true multi-core execution easily outweighs IPC serialization overhead.
On a Mac with 4 "performance" cores (and 6 "efficiency" cores), large GMP operations saw a speedup of 3.4 fold with 4 isolates.  Speedups improved only a small amount with 5 or even 10 isolates. For smaller uneven tasks, a larger number of isolates might achieve greater speedups: benchmark and see!

## **Appendix: Example Code** 

We provide two examples: one, demonstrating *gmpz* methods and the other, 
the use of the *GI* operator. Both show (simplified) encryption/decryption algorithms,
which are natural use cases for large integer calculations. Both demonstrate: 

* initialization of objects,
* random prime generation,
* modular arithmetic,
* modular inverse, and 
* memory cleanup.


### Load the examples:

The `examples` namespace (from file **gmpz/examples.dyalog**) includes instructions for demonstrating key generation, encoding, and decoding of a Unicode string using two common methods: RSA and Diffie-Hellman. The examples are not meant to be production-level code.


```
     ]load gmpz/examples
∘ examples.Rsa  An example using gmpz method calls
                Encoding/decoding a message using RSA encoding

  examples.Rsa '🐱 This is a cat 🐱'

∘ examples.Diffie: An example using the GI "Apl-style" interface
                   A Diffie-Hellman key exchange
  examples.Diffie '🐱 This is a cat 🐱'

#.examples
```


