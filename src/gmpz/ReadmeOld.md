## ***gmpz***: A Dyalog APL class with an APL-style helper operator *GI*

* Backed by GMP mpz calls (libgmp)  •  Nov 2026 Edition (2026-11-17)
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
   b.Bits←0 1 0 1 0 1 1 1 0             ⍝ b reset from booleans in twos complement (174 dec.)
   c← a.Copy                            ⍝ c, a new, independent gmpz copying a's value
   ⌷c                                   ⍝ Show value of c in decimal string form
174 
```

**Assignment aliases *vs* copies.** <br>`b← a` makes `b` and `a` the *same* object, so `b.Inc` changes `a` too. Use `b← a.Copy` for an independent copy.

| Call | Result |
| :----------------------------------------- | :---- |
| <code>str←&nbsp;⌷a</code> | `a` in base 10 as a string (any length). |
| `a← ⎕NEW gmpz` <br>`a← gmpz.New0` | Create *gmpz* object `a`, with value `0`. |
| `a← ⎕NEW gmpz value`<br>`a← gmpz.New value` | Create *gmpz* object `a`, setting its value to `value`. See `a.Set` below for details on `value`. |
| <code>a.Set&nbsp; value</code> | Set the *current* value of `a` to `value`:<br>∘  a *gmpz* object,<br>∘  an APL *integer*,<br>∘  a *float* or *decimal float* with an integer value,<br>∘  an *integer string* suitable for base `10`, or<br>∘  an APL *boolean vector* with at least 2 items (`11=⎕DR value`).<br>If *boolean*, it is interpreted as a (large) twos-complement integer whose leading bit is the sign (`1` for negative numbers). Returns `a` itself (shy), so calls can be chained:<br>&emsp;`(a.Set value).Signum`   |
| <code>base &nbsp;a.Set &nbsp;strValue</code> | Overwrite `a` with `strValue`, a numeric string appropriate for the base `base`.  `base ∊` `2`…`62`. |
| <code>c←&nbsp;a.Copy</code> | A new *gmpz* integer `c` with the same value as `a`. |
| <code>int←&nbsp;a.IntL</code> | `a`, a C-language *long* (Unix: 64-bits; Windows: 32-bits), as an APL integer. Error `badIntÊ`, if it doesn't fit.  Always returns a decimal float (`⎕DR` is `1287`).|
| <code>int←&nbsp;a.IntDF</code> | `a` as an APL integer in decimal-float form: exact up to 34 digits (±`¯1+10*34`). Error `badIntÊ`, if it can't be represented exactly. Always returns a decimal float (`⎕DR` is `1287`).|
| <code>ok&nbsp;int←&nbsp;a.VFI</code> | `1 n` if a fits in 34 decimal digits (see IntDF), else `0 0`. Never errors. Like Apl `⎕VFI`. |
| <code>str←&nbsp;a.GetInBase&nbsp;n</code> | `a` as a string in base `n` (2 ≤ `n` ≤ 62). |
| `⌷a` <br>`a.String` | `a` returned as a string in base 10. | 
| <code>str←&nbsp;[base]&nbsp;gmpz.Get&nbsp;b</code> | `str`, a string in the base (default 10); `b` (a *gmpz*, an APL integer or a *decimal* string) ). |
| <code>int←&nbsp;a.StrLen</code> | Number of characters in `⌷a`, including any leading *minus sign* (`¯`). Same as `≢⌷a`, without the overhead of building the string. |
| <code>int←&nbsp;a.StrLenInBase&nbsp;n</code> | Same as `≢a.GetInBase n` but faster. 2 ≤ `n` ≤ 62. |
| <code>int←&nbsp;a.BitLen</code> | Minimum number of bits to hold `a` in two's complement, *including the sign bit*. Equals `≢a.Bits`, but *faster*. |
| <code>int←&nbsp;a.Signum</code> | The sign of object `a`:`¯1`, `0`, or `1`. |
| <code>f←&nbsp;a.Float</code> | `a` as an approximate APL float: `2*64` is `18446744073709552000.` Signals `badIntÊ` if `a` has more than 1024 bits. |
| <code>bool←&nbsp;a.Even</code>, <code>a.Odd</code> | 1 or 0 (explicitly returned). |
| <code>bool←&nbsp;a.Bit[i1&nbsp;i2…]</code> | Read bits at specified indices from low- to high-order bits.  See §5 for details. |
| <code>a.Bit[i1&nbsp;i2…]←&nbsp;bool</code> | Writes bits at specified indices from low- to high-order bits.  See §5 for details.  |
| <code>bool←&nbsp;a.Bits</code> | `a`'s value efficiently returned as a boolean vector in two's complement, sign bit first. `a.Bits`  is equivalent to `⌽a.Bit[⍳a.Bitlen]`, but substantially faster. |
| <code>saveB← a.Bits</code><br> ...<br><code>aNew← gmpz.New saveB</code> | Let's save *gmpz* `a` efficiently as an APL bit string `save`.<br> *... Do other work, expunge `a`, log off, etc. ...*<br>Now, restore `a`'s value as `newA`.  |
| `a.ImportUnicode s` | `s` is an APL char vector (also allowed: `is← ⎕UCS s`) to import into a *gmpz* integer via the *UTF‑8* encoding. |
| `s← a.ExportUnicode` | Returns `s`, an APL char vector (Unicode string) converted from a *gmpz* integer via *UTF‑8*. |
| <code>int←&nbsp;a.ptr</code> | Address of the underlying *gmpz* object. Use with care to avoid ___destabilizing___ APL. |

**IntL or IntDF?** IntL is the machine *long* integer (64-bit on Unix or Mac; 32-bit on Windows). IntDF can be as big as an APL *decimal float* can hold exactly (34 digits). To display or manipulate in APL, set  <code>⎕FR&nbsp;⎕PP←1287&nbsp;34</code> in your session. Use `VFI` to test safely.

**Memory:** A *gmpz* object and its GMP storage are allocated for you. They are freed automatically when the object goes out of scope, when `⎕EX` is executed on the object, when the workspace is cleared, or when the session ends. The random-number state is created the first time you call Rand, RandB or RandSeed; it is similarly managed.

**Tracing.** Set `gmpz.DEBUG←1` in the session to trace subsequent allocations and frees. Setting `DEBUG←2` in the class source (before loading *gmpz*)) also traces the random state object allocations/frees and displays the library binding for all *gmpz* functions.

**Not saved with the workspace.** *gmpz* objects hold raw C pointers: they should ***never*** be used after a `)LOAD` or `⎕OR` and never loaded via `)COPY` or `⎕CY`: you ***must*** create them anew in each session to safely continue.  (You can import and export them efficiently as APL booleans (see `obj.Bits`) or as strings (see `⌷obj`).

**Resources.** When making calls, check argument sizes carefully: GMP stops the whole process if it runs out of memory. Methods such as `Fac`, `Pow`, `Shift` and `RandB` will gleefully accept arguments up to `¯1+2*64` that may require exabytes of data, so a mistyped argument (say `c.Fac 1E12`) will end your session *with prejudice*. 

## **2\.  The operating model**

Most methods operate in place on a `gmpz` class instance. Here, the receiver `c` is overwritten by the result and returned (shy).

```
   c← gmpz.New ⎕D[?100⍴10]     ⍝ c is some big number
   c.Add b                     ⍝ c ← c + b.
   a c.Add b                   ⍝ c ← a + b.  c's value replaced.
   ⌷(c.Set 5).Inc              ⍝ c ← 5 ⋄ c+← 1 ⋄  ⎕←'6' 
```

Operands (a, b) may each be:

* a *gmpz* object (used directly, never copied);
* an APL integer (positive or negative, a whole-number scalar of up to 34 digits when `⎕FR←1287`; beyond a C long, it is converted through its decimal string — return a string directly for anything bigger);
* Both APL and standard minus signs '`¯-`' are accepted on input; the APL sign '`¯`' is returned on string output. 

An operand may repeat another operand or the receiver: `c c.Mul c` is safe: it means `c← c×c` just like `c.Mul c`. If you mean to augment `c`, the special methods `a c.AddMul b` and `a c.SubMul b` do the trick.

Non-gmpz operands are copied into hidden scratch *gmpz* objects for efficiency. All `gmpz` calls (including those via APL-style operator `GI`)
are thread-safe via APL `:Hold`.  Concurrent mutations of your own `gmpz` objects are your responsibility.

A non-integer APL number signals `badAplÊ`, as does a numeric vector (including a boolean vector). A single scalar 0 or 1 is just an integer.

Remember, when `c` is returned, it is `c` itself, not a separate copy.

**Which methods take what:**

* **Dyadic arithmetic** (`Add, Sub, Mul, MulM, Div, DivRem, Gcd, Lcm, Pow, PowM, Invert, And, Or, Xor, Cmp…, Jacobi)`: <br>`c← {a} c.Op b` is logically `c← a Op b` or, if `a` is omitted, `c← c Op b`.
* Left argument required: `Res` and `Shift`: logically, `c← a op b`.
* **Niladic, in place:** `Neg, Abs, Com, Inc, Dec`. To set `c` to `−b`, write: `(c.Set b).Neg`; to set `c` to `|b`, write: `(c.Set b).Abs`: logically, `c← b ⋄ c← |c`.
* **Augments receiver:** `AddMul, SubMul` multiply the required left arg by the right before applying the addition or subtraction: logically, `c+← a × b` or `c-← a × b`.
* **Right argument only** (a value is built from it, so it does not default to the receiver): `Fac, NextPrime, PrevPrime, Rand, RandB, ProbabPrime`: logically, `c← Op b`.<br>To use the receiver, pass it: `c.NextPrime c`
* **Mutating bit methods** (`SetBit, ClrBit, Flip`) act on the receiver only. To change a bit of another gmpz, call the method on that object (or a `Copy` of it):<br>`d← c.Copy.SetBit 25` copies `c`, sets the bit in the copy, and returns that copy.

## **3\.  Arithmetic methods (in place)**

`{a}`: if `a` is omitted, it defaults to the receiver `c`.

| Method | APL Equivalent | Notes |
| :----------------------------------------------------------------------------------------------- | :----------- | :---------- |
| <code>{c}←&nbsp;{a}&nbsp;c.Add&nbsp; b</code> | `c ← a + b` |  |
| <code>{c}←&nbsp;{a}&nbsp;c.Sub&nbsp; b</code> | `c ← a − b` |  |
| <code>{c}←&nbsp;{a}&nbsp;c.Mul&nbsp; b</code> | `c ← a × b` |  |
| <code>{c}←&nbsp;{a}&nbsp;c.MulM&nbsp;b&nbsp;m</code> | `c ← m\|a×b` | Modular multiplication is not part of GMP library, so intermediates are space-intensive. If`m=0`, signals `divZÊ`. |
| <code>{c}← {a}&nbsp;c.Div&nbsp; b</code> | `c ← ⌊a ÷ b` | Floored (rounds toward ¯∞), like APL's `⌊a÷b`. Signals `divZÊ` if b is 0\. |
| <code>rem←&nbsp;{a}&nbsp;c.DivRem&nbsp;m</code> | `c ← ⌊a÷m`, <br>`rem← m\|a` | Same floored quotient as `Div`. The remainder is returned as a new *gmpz* object (shy), not as an APL integer. The divisor may be a *gmpz*, an APL integer or a string — it does not have to fit in 64 bits (the fast unsigned path is used only when it is a non-negative APL integer ≤ `¯1+2*64`. divZÊ if `m` is 0. |
| <code>m&nbsp;c.Res&nbsp;b</code> | `c ← m\|b` | APL residue, floored (sign follows `m`). `0\|b` is `b` as defined by APL. Dyadic only. |
| <code>{c}←&nbsp;{a}&nbsp;c.Gcd&nbsp; b</code> | `c ← a∨b` | `≥0`\. Greatest common divisor. |
| <code>{c}←&nbsp;{a}&nbsp;c.Lcm&nbsp; b</code> | `c ← a∧b` | `≥0`\. Lowest common multiple. |
| <code>{c}←&nbsp;{a}&nbsp;c.Divexact &nbsp;b</code> | `c ← a ÷ b` | Fast division that is only valid when `b` divides `a` exactly (otherwise the result is undefined). `divZÊ` if `b=0`.\. |
| <code>{c}←&nbsp;{a}&nbsp;c.Pow &nbsp;n</code> | `c ← a*n` | `n` must be a non-negative APL integer (not a string or gmpz), and must fit in a C unsigned long (powÊ otherwise).|
| <code>{a}&nbsp;c.Pow&nbsp; ÷n</code> | `c← a* ÷n` | Same as `⌊a*÷n` for `a≥0`;\. `n` must be a positive integer. <br>If `a<0`, `n` must be odd  and the result is the real solution to `⌊a*÷n`. |
| `c.Sqrt` |  `c ← c* 0.5` | Only slightly faster than `c.Pow ÷2`. |
| <code>{a}&nbsp;c.PowM&nbsp;e&nbsp;m</code> | `c ← m\|a*e` | Modular exponentiation&mdash; efficient. `e` and `m` may be gmpz, integer or string. <br>If `e<0` or `m<0`, signals`powÊ`; if`m=0`, signals `divZÊ`. |
| <code>rc←&nbsp;{a}&nbsp;c.Invert&nbsp; m</code> | <code>c&nbsp;←&nbsp;a⁻¹&nbsp;mod&nbsp;m<code> | Returns 1 if the inverse exists, 0 if not (then `c` is meaningless). `m` must be a positive integer.  If `m<0`, signals`powÊ`; if`m=0`, signals `divZÊ`. |
| <code>i&nbsp;c.Shift&nbsp;b</code> | `c ← b × 2*i` | Binary shift. `i>0` left, `i<0` right (truncating toward `0`). Dyadic only. `i`may be an integer, an integer string or a gmpz; non-integers signal `shiftÊ`. |
| <code>i&nbsp;c.ShiftFloor&nbsp;b</code> | <code>c&nbsp;←&nbsp;⌊b&nbsp;×&nbsp;2*i</code> | Like Shift, but a right shift *floors* (toward ¯∞): `¯1 c.ShiftFloor ¯7` is `¯4`, where Shift gives `¯3`. Same for non-negative `b`. |
| <code>c.Neg</code> | `c ← −c` | Niladic. For `c← −b`: `(c.Set b).Neg`. |
| <code>c.Abs</code> | `c ← \|c` | Niladic. For `c← \|b`: `(c.Set b).Abs`. |
| <code>c.Fac&nbsp;n</code> | `c ← !n` | `n` ≥ 0; `n` may be an integer, string or gmpz. `n≤¯1+2*64` (Windows: `n≤¯1+2*32`), else `facBadÊ`. Large results are limited only by memory. |
| <code>c.Inc</code> | `c ← c+1` | Niladic. |
| <code>c.Dec</code> | `c ← c−1` | Niladic. |
| <code>bool←&nbsp;c.Divisible&nbsp;b</code> | `1` if `b` divides `c`, else `0`. | If `b=0`, result is `1` (true) only if `c` is 0. Returns a non-shy result `0` or `1`. |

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

| Method | APL equivalent | Returns |
| :---- | :---- | :---- |
| <code><code>{a}&nbsp;c.Cmp &nbsp;b</code></code> | `×a−b` | `¯1, 0 or 1` |
| <code><code>{a}&nbsp;c.Lt&nbsp; b</code></code> | `a < b` | `0 or 1` |
| <code>{a}&nbsp;c.Le&nbsp; b</code> | `a ≤ b` | `0 or 1` |
| <code>{a}&nbsp;c.Eq&nbsp; b</code> | `a = b` | `0 or 1` |
| <code>{a}&nbsp;c.Ne&nbsp; b</code> | `a ≠ b` | `0 or 1` |
| <code>{a}&nbsp;c.Ge &nbsp;b</code> | `a ≥ b` | `0 or 1` |
| <code>{a}&nbsp;c.Gt &nbsp;b</code> | `a > b` | `0 or 1` |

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
| `a.Bit[n]` | Read bit (boolean value) at index `n`.  |
| `a.Bit[n]← b` | Set  bit at index `n` to `b`, a boolean (1 or 0). |
| `a.Bit[n1 n2 n3]` | Read  bits at indices `n1 n2 n3`. Indices may be positive or negative. Honours `⎕IO` for positive indices, which select bits from low to high. Negative indices select from the ***high-order*** bits. Index `¯1` is the first HOB, i.e. the sign. |
| <code>a.Bit[n1&nbsp;n2&nbsp;n3]←&nbsp;1&nbsp;0&nbsp;1</code><br><code>a.Bit[n1&nbsp;n2&nbsp;n3]←&nbsp;1</code> | Set one or more bits (one value per index, or one value for all). Honours `⎕IO` for positive indices, which select bits from low to high. Negative indices select from the high-order bits. Index `¯1` is the first HOB, i.e. the sign. |
| `a.Bits` | **All** bits as a boolean vector in two's complement, sign bit first (the reverse of `a.Bit[⍳a.BitLen]`). |
| `a.Bits← 1 0 1` | Replace **all** the bits of object `a`; the leading bit is the sign. `a.Bits←1` sets `a` to `¯1`; an empty vector sets it to `0`). |
| `a.ExportBits w` | As `a.Bits` but exactly `w` bits wide (sign-extended), `w ≥ a.BitLen`. `0` means the minimum. |
| <code>a.ImportBits&nbsp;bits</code> | Same as `a.Bits← bits`. |

Values assigned to bits must be `0` or `1` (else `badBitValÊ`). Setting a bit beyond the current length to 1 is valid; the object grows automatically. Clearing high-order bits shrinks it.

Note: Although GMP stores values internally in sign-magnitude form, all bitwise operations and shifts emulate infinite-width two's complement arithmetic. Non-negative integers are treated as having an infinite prefix of 0 bits and negative integers an infinite prefix of 1 bits, while left and right bit shifts correspond to exact multiplication and (truncating) division by `2*b`.

### **Whole-number bitwise operations**

| Method | Meaning |
| :---- | :---- |
| `{a} c.And b` | `c ← a ∧ b`, bit by bit |
| `{a} c.Or b` | `c ← a ∨ b`, bit by bit |
| `{a} c.Xor b` | `c ← a ≠ b`, bit by bit |
| `c.Com` | `c ←` bitwise NOT of `c` (that is, `¯1−c`). Niladic, in place. |
| <code>n←&nbsp;c.PopCount</code> | Number of 1 bits. A negative number has infinitely many, so the result is `gmpz.INFINITE` (Unix: `¯1+2*64`; Windows: `¯1+2*32`). |
| <code>n←&nbsp;{a}&nbsp;c.HamDist&nbsp;b</code> | Hamming distance: the number of bit positions where `a` and `b` differ (`gmpz.INFINITE` (**an infinite number**) if exactly one is negative). |

### **Bit methods (alternatives to the Bit property)**

All of these honour the caller's ⎕IO for their bit positions. A position below `⎕IO` signals `badBitIxÊ`.

| Method | Meaning |
| :---- | :---- |
| <code>n←&nbsp;{a}&nbsp;c.TestBit&nbsp;n</code> | Returns (non-shy) bit `n` (`1`\|`0`) of optional `a` (`c` if omitted). `a` may be a *gmpz, APL int*, or *int string* (read-only). |
| <code>{c}←&nbsp;c.SetBit&nbsp;n&nbsp;[val]</code> | Sets bit `n` to `val` (`1`\|`0`; default `1)`:<br>`c.SetBit 5` or `c.SetBit 5 0`. Returns `c` (shy). *(Subsumes *GMP*'s **setbit** and **clrbit**).|
| <code>{c}←&nbsp;c.Flip&nbsp;n</code> | Complements bit `n` of `c`, and returns `c` (shy). |
| <code>bit←&nbsp;c.FlipTest&nbsp;n</code> | Complements bit `n` of `c`, and returns the new ***value*** of that bit (non-shy). |
| <code>pos←&nbsp;{a}&nbsp;c.Iota&nbsp;bit</code> | Returns (non-shy) the index of the lowest bit equal to bit (`0` or `1`), counted in your `⎕IO`:<br>Like APL `p← a⍳ bit` or `p← c⍳ bit` |
| <code>pos←&nbsp;{a}&nbsp;c.Scan&nbsp;(start&nbsp;bit)</code> | Like Iota, but begins the search at the index `start` (in your `⎕IO`).  |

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

| Method | Meaning |
| :---- | :---- |
| <code>r← {rso} r.Rand&nbsp;n</code>  | Produces random numbers from `0` up to `n-1` (`⎕IO←0`) or `1` up to `n` (`⎕IO←1`).  Honours `⎕IO`. Optional `rso` is a ***random state object***, described below. ||
| <code>r← {rso} r.RandB&nbsp;e</code> | Produces random numbers from  `(2*0)`...`(¯1+2*e)`, if `⎕IO=0`, or `(2*1)`...`(2*e)`, if `⎕IO=1`. Honours `⎕IO`. |
| <code>old← {rso}&nbsp;gmpz.RandSeed&nbsp;seedU8</code> | Seeds with an unsigned 64-bit `seedU8`; returns the old seed (shy) as a string. `RandSeed 0` reseeds from system entropy. |

By default, there is a shared *random-state object*, `rso`, for all calls 
to methods `Rand, RandB,` and `RandSeed`;
all calls to these methods for any object alters that shared state. The user can establish any number of additional
`rso`'s using the call 

&emsp;&ensp;<code>rso← RSNew seedU8</code>, where <code>seedU8</code> is an unsigned integer.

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

* `c.ProbabPrime n` performs `n` iterations of various tests to increase the confidence that the number `c` is prime. By default, when `n` is shown as `0` or `⍬`, `24` such tests are conducted; reasonable values of `n` are typically between `15` and `50`. ProbabPrime returns `2` (**definitely prime**), `1` (**possibly prime**), or `0` (**not prime**).

* `PrevPrime` relies on GMP's mpz\_prevprime (GMP 6.3+), which sets `c` to the greatest prime strictly less than `n`. If there is no such prime (`n` is `2`), PrevPrime signals `noPrevPrimeÊ`.

* `PrevPrime2` returns `mpz rc` where `rc` is the `ProbabPrime` return code. If there is no previous prime, the result is `2 0`.

* For `ProbabPrime`, `Jacobi` (when `a` is omitted), and `Divisible`, `c` is the number being tested.

### **Further number theory**

| Method | Meaning |
| :---- | :---- |
| <code>{c}←&nbsp;[n]&nbsp;c.Bin&nbsp;k</code> | `c ← n choose k` (n defaults to c; n may be negative — the generalised binomial). k a non-negative integer (badUIntÊ otherwise). APL's `k!n` is `n c.Bin k`. |
| <code>{c}←&nbsp;c.Fib&nbsp;n</code> | `c ←` the n-th Fibonacci number (`Fib 0` is 0, `Fib 1` is 1). |
| <code>{c}←&nbsp;c.Primorial&nbsp;n</code> | `c ←` the product of all primes ≤ n. |
| <code>rem←&nbsp;c.SqrtRem&nbsp;b</code> | Sets `c ← ⌊√b` and (shyly) returns a new gmpz `rem ← b − c*2`. Signals `sqrtNegÊ` if `b<0`. |
| <code>coef←&nbsp;{a}&nbsp;c.GcdExt&nbsp;b</code> | Extended gcd, sets `c← a∨b`, and returns the (shy) pair of *gmpz* coefficients, `coef← s t`,  such that `(a×s)+(b×t) = c`. |
| <code>bool←&nbsp;c.IsSquare</code> | Is `c` a perfect square? (`0` is a perfect square; negative integers are not.) |
| <code>bool←&nbsp;c.IsPower</code> | True if `c` is a perfect power `c ≡ x*k`, where `x>0` and `k>1`. (GMP defines `0` and `1` as perfect powers; `x<0`, only if `k` is an odd power.) |
| <code>bool←&nbsp;{a}&nbsp;c.Congruent&nbsp;(b&nbsp;m)</code> | Is `a ≡ b (mod m)`? With `m=0`, true only if `a=b`. |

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

<small>

| Dyadic | Meaning | Monadic | Meaning<  |
| :---- | :---- | :---- | :---- |
| <code>a&nbsp;+GI&nbsp;b</code> | `a+b` | | |
| <code>a&nbsp;-GI&nbsp;b</code> | `a−b` | `-GI b` | negate |
| <code>a&nbsp;×GI&nbsp;b</code> | `a×b` |  `×GI b` | signum (APL int) |
| | |  `?GI b` | random number:<br><small>if `b>0`, in \[`0`,&nbsp;`b`);<br>if `b<0`, in \[`0`,&nbsp;`2*\|b`) (`RandB`).`b` may not be `0`.</small> | | |
| <code>a&nbsp;÷GI&nbsp;b</code> | `⌊a÷b` (floored) | | |
| <code>a&nbsp;!GI&nbsp;b</code> | `a!b` as in APL: `b` choose `a` (`3!GI 5` is `10`) | `!GI b` | factorial |
| <code>a ÷∘\|GI b</code> | division and remainder: a 2-vector of new gmpz's, <small>see note \[1\].</small> | | | 
| <code>a&nbsp;*GI&nbsp;b</code> | `a*b` <small>(`b` may be `÷n`)</small> |
| <code>a&nbsp;<GI&nbsp;b</code> | Like APL `⍺<b`.  | `<GI b` | `b−1` |
| `≤ = ≥ > ≠` | Like `a<GI b`, returning `0` or `1` | `>GI b` | `b+1` |
| <code>a&nbsp;∨GI&nbsp;b</code> | <small>greatest common divisor</small>, `a∨b` |
| <code>a&nbsp;∧GI&nbsp;b</code> | <small>lowest common multiple</small>, `a∧b` | | |
| <code>a \|GI b</code> | `a\|b` (`a` is the modulus) |  `\|GI b` | absolute value |
| <code>a&nbsp;≢GI&nbsp;b</code> | length of the string of `b` in base `a` (APL int) | `≢GI b` | string length (`b.StrLen`, an APL int) |
| | | `⍎GI b` | `b` as an APL int (`IntDF`); signals an error if it does not fit | 
| | | <code>⎕VFI&nbsp;GI&nbsp;b</code> | `ok int` as `b.VFI`, never errors |
| <code>a&nbsp;⌽GI&nbsp;b</code> | shift `b` by `a` bits, `a` a pos. or neg. int |
| <code>a&nbsp;*∘\|GI&nbsp;(b&nbsp;m)</code> | `m\|a×b` (MulM) | |
| <code>a&nbsp;×∘\|GI&nbsp;(b&nbsp;m)</code> | `m\|a×b`. Not an intrinsic; uses Mul and Mod| |
| <code>m&nbsp;\|∘*GI&nbsp;(a&nbsp;b)</code> | `m\|a*b` (PowM) | 
| <code>m&nbsp;\|∘×GI&nbsp;(a&nbsp;b)</code> | `m\|a×b`.| | | 
| <code>a&nbsp;+∘×\|GI&nbsp;(b&nbsp;c)</code> | `a+←b×c` (AddMul) |
| <code>a&nbsp;-∘×\|GI&nbsp;(b&nbsp;c)</code> | `a-←b×c` (SubMul) |
| <code>a&nbsp;⍳GI&nbsp;i</code> | position of the lowest bit of `a` equal to `i` (`0` or `1`); `¯1+2*64` if none (APL int) | 
| | |  `⎕UCS GI b` | `b` a *gmpz*: Convert gmp int to APL Unicode string via *UTF-8*;<br>`b` a char or int vector: Convert string `s` (or `⎕UCS s`) to a *gmpz* int via *UTF-8*. |
| <code>a&nbsp;⌷GI&nbsp;b</code> | bit `a` of `b` (`b.Bit[a]`; APL `0`or `1`). <small>Access low-order bits first. See note \[2\].</small>| `⌷GI b` | `b` as a two's complement bit vector, `b.Bits`. <small>Sign bit and high-order bits first.</small> See note \[2\].|
| | | `~GI b` | bitwise NOT of `b`, i.e. `¯1−b` |
| <code>a&nbsp;⌈GI&nbsp;b</code> | the larger of `a` and `b`  |
| <code>a&nbsp;⌊GI&nbsp;b</code> | the smaller of `a` and `b` |
| <code>a&nbsp;⊥GI&nbsp;b</code> | ***decode:*** convert obj `b` ***to an APL integer string*** in base `a` |`⊥GI b` | ***decode:*** convert obj `b` to an APL integer string in base `10` |
| <code>a&nbsp;⊤GI&nbsp;b</code> | ***encode:*** convert the base `a` object `b` to a gmpz  | `⊤GI b` | ***encode:*** convert the base `10` object `b`  to a gmpz |
| `a ○GI b`<br>`○` <small><small>is the APL *circle*</small></small>|<code>a=&nbsp;1</code>: <small> find *next* prime after `b`</small>;<br>`a=¯1`: <small>find prime *previous* to `b`</small>;<br><code>a=&nbsp;0</code>: <small>check if `b` is probably a prime (with default iterations: 24)</small></small> |  `○GI b` | Is `b` probably a prime? |

Note \[1\]: `(mpz mpz)← a ÷∘|GI b` returns two gmpz's: `( (⌊a÷b), (⌊b|a) )` (calls `DivRem`).

Note \[2\]: `⌷GI` accesses APL boolean values. Compare `⌷` applied to a *gmpz* object, which returns a base-10 string.

Use *gmpz* methods directly when you want to avoid allocating a new object per operation. An unsupported glyph signals `unknownÊ`.
</small>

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
| randActiveÊ | 911 | Internal logic error: only one randState instance is allowed. |
| unknownÊ | 11 | Unsupported glyph in GI |

## **10\.  Quick reference and gotchas**

1. In `a c.Op b`, `c` is the destination and is overwritten and `a` is the left operand; in `c.Op b` the receiver is both the left operand and the destination.
2. Res (`|`) and Shift (`⌽`) require a left argument; most other dyadic methods default it to the receiver. Neg, Abs, Com, Inc and Dec are niladic. Fac, NextPrime, PrevPrime, Rand, RandB and ProbabPrime take only a right argument.
3. Shy results: the in-place arithmetic methods, DivRem, Fac, SetBit, ClrBit, Flip, Rand, RandB and RandSeed print nothing in the session. Assign the result, or use `⌷` to see a value. Predicates and queries (Even, Odd, Divisible, TestBit, Iota, Scan, ProbabPrime, Cmp and friends, Signum, Jacobi, Invert) are visible.
4. Pow's exponent must be an APL non-negative integer `n` or `÷n` (for roots, as in APL). Negative exponents are invalid.
5. DivRem divisors may be any supported operand type and must be non-zero (`divZÊ` if **0**).
6. Use `⌷a` to see the final (string) value. It is more efficient to keep working with gmpz objects, so that no unnecessary conversions to and from strings are needed.
7. Strings may use the high minus `¯` on input; it is converted to `-` by gmpz utilities.
8. The base (2 through 62) can be specified when importing numeric strings; it is not allowed for other operand types.
9. `a.IntL` only succeeds when the value fits a C long (signed 64-bit); `a.IntDF` allows up to 34 digits. Use **VFI** to test safely. Set `⎕FR←1287` in your session if you manipulate integers beyond `2*53`.
10. Copy, don't assign: `b←a` aliases; `b←a.Copy` copies.
11. `⎕IO`: only the bit-position methods (Bit, TestBit, SetBit, ClrBit, Flip, Iota, Scan) and Rand/RandB depend on `⎕IO`.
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
the use of *GI* operands (functions). Both show (simplified) encryption/decryption algorithms,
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


