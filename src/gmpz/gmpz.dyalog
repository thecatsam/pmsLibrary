:Class gmpz                                                    ⍝ MPZ: GMP's multiple precision integer
    
⍝ ═══════════════════════════════════════════════════════════════════════════════
⍝  gmpz — Arbitrary-precision integers for Dyalog APL, backed by GMP (libgmp)
⍝  Version 2026-11-30
⍝ ═══════════════════════════════════════════════════════════════════════════════
⍝
⍝  OVERVIEW
⍝    Each gmpz instance wraps one GMP `mpz_t`, allocated with malloc and
⍝    manipulated through ⎕NA bindings to libgmp. Values can be created from
⍝    and exported to APL integers or decimal strings of any length.
⍝    The operator ∆Z (bottom of file) wraps the methods in primitive-style syntax.
⍝
⍝  REQUIREMENTS
⍝    Dyalog APL v20 or later, 64-bit (developed with v21); the GMP shared library
⍝    (libgmp, version 10) — GMP 6.3 or later, because PrevPrime uses mpz_prevprime
⍝    and all routines are bound at load time (an older libgmp fails with gmpLoadÊ).
⍝    LoadLib searches the usual macOS / Linux / Windows locations.
⍝    The class sets
⍝           ⎕IO ⎕ML ⎕PP ⎕FR ⎕DCT← 0 1 34 1287 0
⍝    using decimal floats, so APL integers up to 2*63 are exact;
⍝
⍝  CREDITS
⍝    Created by PMS 20261114
⍝    ∘ Original design, prototype code, code comments and primer
⍝    ∘ All class code, including system (malloc/free) memory management,
⍝      except functions built on mpz routines export and import.
⍝    ∘ Random state code
⍝    ∘ Method for adding Microsoft declarations (untested), where different from Unix
⍝  With assistance from AI (Muse, Claude, Gemini) for:
⍝    ∘ Debugging and recommendations on systematizing conversion code (str <-> mpz, etc.)
⍝    ∘ Designing functions to move bits to and from APL efficiently (using export and import)
⍝    ∘ Additions to and formatting of primer
⍝    ∘ Additions to comments as new features were added
⍝    ∘ Specifications for Microsoft declarations (where longs are 4 bytes vs 8)
⍝    ∘ Sample gmpz program (AI did C language prototype;
⍝      PMS created APL version and completely rewrote it)
⍝    ∘ Searching for GMP declarations and C language sizes
⍝    ∘ Review and revision 2026-11-17 (renames, fixes, comments)
⍝
⍝  QUICK START
⍝      a← ⎕NEW gmpz '12345678901234567890'                     ⍝ from a string
⍝      b← ⎕NEW gmpz 2                                          ⍝ from an APL integer
⍝      c← ⎕NEW gmpz                                            ⍝ defaults to 0
⍝      d← gmpz.New '99999999999999999999'                      ⍝ shared factory (optional base on left)
⍝      16 gmpz.New 'ff'                                        ⍝ → 255
⍝
⍝      ⌷a                                                      ⍝ string form (default property)
⍝      c.Set 5                                                 ⍝ overwrite c with 5 (c now holds 5)
⍝      e← a.Copy                                               ⍝ an independent copy (NOT  e← a, which aliases)
⍝
⍝  API SUMMARY   (c = receiver/target; {a} = optional left argument, default c; ⎕IO = honours the caller's ⎕IO)
⍝    Syntax is in trad-function form, e.g. {c}← {a} c.Fn b for a generic method Fn:
⍝    {x}← is a shy result; {c}← returns c ITSELF (an alias, not a copy), so calls chain
⍝    (e.g. c.Copy.SetBit 5). Only New/New0/Copy and the shy rem/st/rso results are new objects.
⍝    Create / Set    ⎕NEW gmpz [obj | (obj base)]    gmpz.New0    {base} gmpz.New obj    {base} c.Set b    c.Copy
⍝                    c.Thaw
⍝    Value out       ⌷c   c.IntL   c.IntDF   c.VFI   c.Float   c.GetInBase n   {base} gmpz.Get b   c.Signum   c.ptr
⍝                    c.Freeze
⍝    Size            c.StrLen   c.StrLenInBase n   c.BitLen
⍝    Arithmetic      {a} c.Add|Sub|Mul|Div|Gcd|Lcm b      rem← {a} c.DivRem b      m c.Res b
⍝                    c.Neg   c.Abs   c.Inc   c.Dec  (niladic, in place)      c.Fac n
⍝    Powers          {a} c.Pow n | ÷n      {a} c.PowM (e m)      rc← {a} c.Invert m
⍝    Number theory   {a} c.Bin k   c.Fib n   c.Primorial n   rem← c.SqrtRem b   st← {a} c.GcdExt b   {a} c.DivExact b
⍝                    c.IsSquare   c.IsPower   bool← {a} c.Congruent (b m)
⍝    Predicates      c.Even   c.Odd   c.Divisible b   c.ProbabPrime reps   {a} c.Jacobi b   (all visible 0/1/…)
⍝    Comparison      {a} c.Cmp|Lt|Le|Eq|Ne|Ge|Gt b
⍝    Primes          c.NextPrime n   c.PrevPrime n   c.PrevPrime2 n
⍝    Bits            h c.Shift b   h c.ShiftFloor b   {a} c.And|Or|Xor b   c.Com   c.PopCount   n← {a} c.HamDist b
⍝                    c.Bit[i]   c.Bits   c.ExportBits w   c.ImportBits v
⍝                    {a} c.TestBit n   c.SetBit n [v]   c.Flip n   c.FlipTest n  (⎕IO)   {a} c.Iota bit   {a} c.Scan (start bit)  (⎕IO)
⍝    Random          c.Rand b   c.RandB n  (⎕IO)      gmpz.RandSeed u
⍝    Operator        {a} (fn ∆Z) b   — non-destructive, primitive-style (see the ∆Z section)
⍝
⍝  OPERATING APPROACH
⍝    - Methods such as Add, Sub, Mul, … are IN-PLACE: the object receiving the
⍝      call is overwritten with the result, and the method returns that same
⍝      object (shy). So   c.Add b   means   c← c + b ,
⍝      and                a c.Add b means   c← a + b  (c is only the destination).
⍝    - Arguments (a, b) may each be any of:
⍝         – a gmpz object                (used directly, never copied)
⍝         – an APL integer               (negative or non-negative)
⍝         – a character string           ('¯' is accepted as a minus sign)
⍝   -  Non-gmpz arguments are copied into three hidden scratch objects
⍝     (statics[0], statics[1], statics[2]) so GMP can use them.
⍝      Never rely on the scratch objects' values.
⍝    - Methods that take only a right argument and construct a value from it (Fac, Rand,
⍝      RandB, NextPrime, PrevPrime) do not default it to the receiver; Neg, Abs, Inc and Dec
⍝      are niladic and work on the receiver:  c.Neg  negates c;  (c.Set b).Neg  sets c← -b.
⍝    - The mutating bit methods (SetBit, Flip, FlipTest) act on the receiver only.
⍝      SetBit n 0 clears a bit (there is no separate ClrBit method).
⍝    - The monadic/dyadic operator ∆Z (bottom of file) wraps these methods so
⍝      they read like APL primitives and do NOT disturb their arguments.
⍝    - gmpz is THREAD-SAFE; this has been tested across large #s of threads.
⍝      :HOLD locks are used to ensure that scratch variables and the random state variable
⍝      are safe during heavy concurrent changes. (Since APL is essentially blocked when
⍝      a long-running core GMP mpz routine is running, threads are scheduled only when
⍝      the APL components (generally fast) are active.)
⍝
⍝  SEMANTICS / CONVENTIONS
⍝      Div        Division is FLOORED (⌊)        (mpz_fdiv_q)
⍝      Res        [Residue] APL's a|b, (modulus c.Res b) is FLOORED. The sign follows
⍝                 the modulus (mpz_fdiv_r), and 0 Res b is b, as in APL.
⍝      Pow        a c.Pow n  → a^n  (n a non-negative integer)
⍝                 a c.Pow ÷n → floor of the true n-th root (truncated)
⍝      Shift      n c.Shift b : left for n>0, right (truncating toward zero) for n<0
⍝                 This is a binary shift, equiv. to  b×2*n, where * is power.
⍝                 For a decimal shift, use c.Mul and c.Div.
⍝      Fac        factorial of non-negative integer only.
⍝      Rand       uniform on ⎕IO … ⎕IO+⍵-1 (0 … ⍵-1 under ⎕IO←0).
⍝                 By default, uses APL ⎕RL for seed with RNG2 (system entropy).
⍝      Bits       Two's complement, most significant (sign) bit first. BitLen is the
⍝                 minimum two's-complement width, so BitLen 8 is 5 (0 1 0 0 0) and BitLen ¯8 is 4 (1 0 0 0).
⍝      ⎕IO        Bit, TestBit, SetBit, Flip, FlipTest, Scan, Iota, Rand and RandB honour the caller's ⎕IO.
⍝                 Everything else is origin-independent.
⍝      Shy        {c}← methods return the receiver c itself (an alias, chainable), shy.
⍝                 DivRem/SqrtRem (rem), GcdExt (st), RSNew (rso) and RandSeed (old) return shy NEW values.
⍝                 Predicates and queries (Even, Odd, Divisible, TestBit, ProbabPrime, Cmp…, Signum…) are visible.
⍝
⍝  CAVEATS
⍝    ∘ Assignment copies a reference:  b← a  makes b and a the SAME object. Use  b← a.Copy.
⍝    ∘ Instances hold RAW C pointers. They do not survive )SAVE / )LOAD, ⎕OR or ⎕TC-style
⍝      serialisation: a reloaded workspace contains dead objects. Re-create them.
⍝    ∘ GMP aborts the whole process if it runs out of memory. Fac, Pow, Shift, RandB and the like
⍝      accept arguments up to the C unsigned long maximum, so a typo (e.g. Fac 1E12) can kill the session.
⍝
⍝  ERRORS
⍝    Public entry points set ⎕TRAP←∆TRAP, which re-signals errors from the
⍝    caller's perspective. Internal helpers (_Dyad_, PSignum, ⍙Scan, ⍙TryDF, ⍙StrLenInBase, ⍙TwosComp,
⍝    StatPtr, ⍙SetStr, ⍙InitObj) do NOT set a trap; they rely on their caller.
⍝    See the `errors` table below for the names, codes and messages.
⍝
⍝  MEMORY
⍝    The destructor clears and frees the mpz when the object goes out of scope,
⍝    or explicitly via  ⎕EX 'a'.  DEBUG← 1 traces gmpz allocations and frees;
⍝    DEBUG← 2 also traces the random state and the ⎕NA bindings.
⍝
⍝  FILE LAYOUT  (the order of the first four items is load-bearing: see MAINTAINERS)
⍝    1.  Settings and shared fields           9.  Arithmetic (monadic, then dyadic)
⍝    2.  Class randState                     10.  Powers, roots, modular arithmetic, primes
⍝    3.  Error table                         11.  Bit logic: Shift, And/Or/Xor, single bits, Scan/Iota
⍝    4.  LoadLib and the Field "RAW"         12.  Bit and Bits properties; ExportBits / ImportBits
⍝    5.  Types (IsMpz, Int, Int Str, Bool)   13.  Comparison
⍝    6.  Construction, Set, Copy, Free       14.  Random: Rand, RandB, RandSeed
⍝    7.  Scratch objects and _Dyad_          15.  Statics initialisation (call)
⍝    8.  Value access (⌷, IntL, IntDF,       16.  ∆Z operator
⍝        VFI, GetInBase, Get, sizes)
⍝
⍝  NOTES FOR MAINTAINERS
⍝  - Initialisation order. Fields and class-level statements execute in file order when the class
⍝    is fixed. (1) the settings line must precede randState, which inherits ⎕IO ⎕ML ⎕PP ⎕FR ⎕RL
⍝    when it is created and uses WIN; (2) the errors must exist before LoadLib can signal them;
⍝    (3) LoadLib RAW needs mpzTable (inside LoadLib), WIN, DEBUG and the errors;
⍝    (4) the type helpers must exist before InitStatics runs, because ⎕NEW gmpz calls Set
⍝    (5) InitStatics must run before any method uses Ptr0/Ptr1/Ptr2.
⍝    Methods themselves can be reordered freely; only the class-level statements are order-sensitive.
⍝  - Names ending in Ê are variables generated from a table in LoadErrs.
⍝  - Names starting with ⍙ are private helpers.
⍝  - Library entries in namespace RAW (Add, AddU, …) are direct (RAW) GMP calls;
⍝    the "U" variants take an unsigned C long instead of an mpz — 64-bit
⍝    on Unix, 32-bit on Windows (see the UL/IL note above mpzTable in LoadLib).
⍝  - ⎕FR←1287 is used, since it allows handling of (64-bit) pointers and
⍝    U8 and I8 (64-bit unsigned and signed integers). We occasionally take
⍝    advantage of decimal floats to work with integers larger than 64-bits (up to 34 digits).
⍝  - Numeric literals longer than 16 digits are tokenised using the ⎕FR in force when the
⍝    code is fixed. Prefer strings for big constants.
⍝  - Object capture rule (learned the hard way). A gmpz reference held in a Shared-method
⍝    local or argument across a ⎕NEW is captured by the new instance, which then keeps the
⍝    source alive until the new object is deleted. Instance-method locals across New0 are
⍝    not captured, and direct ⎕NEW from # does not capture. Hence Copy's ptr-only body and
⍝    New's extract-ptr/clear-val dance: never hold a source object in a Shared frame while
⍝    creating another gmpz.
⍝  - Scratch discipline. There are three shared scratch objects (Ptr0/Ptr1/Ptr2). Anything
⍝    touching them must hold statHold. Never hold a scratch pointer across a nested call
⍝    that itself uses statics — complete one operation, then the next (as MulM does: Mul
⍝    finishes before Res starts). Interleaving corrupts operands silently.
⍝  - ABI assumptions. Three places depend on 64-bit-limb GMP layout: mpz_t is malloc'd as
⍝    16 bytes; PSignum reads _mp_size at a fixed offset; gmp_randstate_t is malloc'd as
⍝    64 bytes. All are correct on current 64-bit GMP; all would corrupt silently if the
⍝    layout changed. RAW.CmpI is the layout-free alternative for PSignum if that day comes.
⍝  - IsMpz accepts any scalar object and assumes it is a gmpz (a deliberate speed
⍝    trade-off). IsMpzX verifies that any passed class object is exactly a gmpz object,
⍝    at a modest cost; swap it in where that risk matters.
⍝ ═══════════════════════════════════════════════════════════════════════════════
    
⍝ ───────────────────────────────────────────────────────────────────────────────
⍝  1. Settings and shared fields
⍝ ───────────────────────────────────────────────────────────────────────────────
    ⎕IO ⎕ML ⎕PP ⎕FR ⎕DCT← 0 1 34 1287 0                        ⍝ Class-wide settings (see header)
    ⎕RL← ⍬ 2                                                   ⍝ Use the system entropy by default for "seeds"
  :Field Public  Shared          DEBUG← 0                      ⍝ 1: trace gmpz Alloc/Free.  2: also trace randState and ⎕NA bindings
  :Field Public  Shared ReadOnly WIN← 'Windows'≡7↑⊃'.'⎕WG'APLVersion'
  :Field Private Shared ReadOnly ∆GMPZ← ⎕THIS                  ⍝ The class reference (used for ⎕NEW and class tests)
  :Field Private Shared ReadOnly ∆TRAP← 0 'E' 'DmxSig⍬'        ⍝ Standard ⎕TRAP for public methods: re-signal at caller
  :Field Public  Shared Readonly TWO31← 2*31                   ⍝ 2147483648 (2^31: signed I4 sign-bit threshold)
  :Field Public  Shared Readonly TWO32← 2*32                   ⍝ 4294967296 (2^32: 32-bit word radix)
  :Field Public  Shared Readonly TWO63← 2*63
  :Field Public  Shared Readonly TWO64← 2*64
  :Field Public  Shared ReadOnly UI64_MAX← TWO64- 1
  :Field Public  Shared ReadOnly UI32_MAX← TWO32- 1            ⍝ Stored as 32-bit. See use(s) below.
  :Field Public  Shared ReadOnly UL_MAX← WIN⊃ UI64_MAX UI32_MAX ⍝ Max C unsigned long: 2*64-1 Unix, 2*32-1 Windows
  :Field Public  Shared ReadOnly INFINITY← UL_MAX              ⍝ An alias to UL_MAX for infinite lengths, etc. See Iota, etc.
  :Field Public  Shared ReadOnly INF← INFINITY                 ⍝ Abbrev for INFINITY.
  :Field Public  Shared ReadOnly IL_MAX← ¯1+ WIN⊃ TWO63 TWO31  ⍝ Max C signed long: 2*63-1 Unix, 2*31-1 Windows
  :Field Public  Shared ReadOnly NEG_IL_MAX← ¯1-IL_MAX 
  :Field Public  Shared ReadOnly I128_MAX← ¯1+ 10* 34          ⍝ Largest 34-digit integer: Dyalog's decimal floats outreach GMP's long/UL
  :Field Public  Shared ReadOnly statHold← 'statics'           ⍝ Used for :HOLDing in main routines 
  :Field Public  Shared ReadOnly RAW← ()                       ⍝ Namespace holding all bound GMP and libc routines
  :Field Private Shared          rsShared← ⎕NULL               ⍝ Random # state var (a randState, created on first use)
    
⍝ Only one instance variable: the pointer to the gmpz integer.
  :Field Private Instance        ⍙ptr← 0                       ⍝ address of the mpz_t; 0 = nothing live
    
⍝ ───────────────────────────────────────────────────────────────────────────────
⍝  3. Error handling
⍝ ───────────────────────────────────────────────────────────────────────────────
⍝  DmxSig: re-signals the current ⎕DMX error (EN and Message) so that the error
⍝          is reported at the caller's level.  Installed via ∆TRAP above.
    DmxSig← ⎕SIGNAL { ⊂⎕DMX.('EN' EN ⋄ 'Message' Message) }
⍝  LoadErrs: turns each row of `errors` into a variable named in column 1, whose
⍝          value is a ⎕SIGNAL-ready namespace spec ('EN' code)('Message' text).
⍝          Use:  ⎕SIGNAL divZÊ   or   ⎕SIGNAL divZÊ/⍨ condition
    LoadErrs← { ⎕VSET (↑⊃¨ ⍵)({⊂('EN' ⋄  ⊃⍵)('Message'  ⋄  ⊃⌽⍵)}∘(1↓⊢)¨⍵)}
⍝             name           EN   Message
    errors← (
        'badAplÊ'       11 'Invalid APL Integer'
        'badBitIxÊ'      3 'Invalid bit index. <⎕IO or >UL_MAX+⎕IO'
        'badBitValÊ'    11 'Invalid bit value. Must be 0 or 1'
        'badBitsÊ'      11 'Bits must be 1 or 0'
        'frozLenÊ'      11 'Object to Thaw has failed a length, shape, or depth consistency check'
        'frozDRÊ'       11 'Object to Thaw has an invalid data representation'
        'badInitÊ'      11 'Unable to create object'
        'badIntÊ'       11 'Number does not fit into the requested APL type'
        'badObjÊ'       11 'Can''t convert object to a Gmp integer'
        'badUIntÊ'      11 'Value must be a non-negative integer (equiv to a C long)'
        'badUInt32Ê'    11 'Value must be a small non-negative APL integer'
        'baseXtraÊ'     11 'Bases are valid only with string arguments'
        'divZÊ'         11 'Division by 0'
        'facBadÊ'       11 'Arg must be non-neg integer (Windows: 32-bit, Other: 64-bit)'
        'gmpLoadÊ'      11 'Error loading Gmp library routine(s) (GMP 6.3 or later is required)'
        'noGmpÊ'        22 'GMP library not found'
        'noPrevPrimeÊ'  11 'There is no prime less than the argument (it must be greater than 2)'
        'powÊ'          11 'Power: Invalid Exponent or base'
        'powNegBaseÊ'   11 'Power: Even exponent taking root of neg int'
        'propSetÊ'      11 '⍵.Bits[i] is invalid. To set an individual bit, use ⍵.Bit[n]'
        'randSeedÊ'     11 'Object cannot be converted to an unsigned integer' 
        'randÊ'         11 'Arg must be positive'
        'shiftÊ'        11 'Shift value must be an integer'
        'sqrtNegÊ'      11 'Square root of a negative number'
    )
⍝  badBitIxÊ uses EN 3 (INDEX ERROR) deliberately, because a bad bit index
⍝  is an indexing error; all other user errors use EN 11 (DOMAIN ERROR), except the logic error (911 here).
⍝  (∆Z defines its own local unknownÊ, EN 11, so that it works when copied out of the class.)
    LoadErrs errors
    
⍝ ───────────────────────────────────────────────────────────────────────────────
⍝  2. Class randState — GMP random state, used by Rand, RandB and RandSeed
⍝ ───────────────────────────────────────────────────────────────────────────────
⍝  It must follow the settings line above (it inherits them) and WIN (used by seeds).
    :Class randState
    ⍝ NOTE: randState is a nested class. It reads the outer class's DEBUG through ##.DEBUG
    ⍝       (DEBUG≥2 traces it) and uses the outer lib, error variables and DmxSig.
    ⍝ Call:    rso← ⎕NEW randState                             ⍝ Not directly called by user. See fns Rand, RandB.
    ⍝ When rso goes out of scope, the storage is released.
      :Field Private Shared    classCtr← 0
      :Field Private Shared    randStateÊ← (('EN' 11 )('Message' 'Unable to initialise random # state'))
      :Field Public  Instance  DEBUG← 0 
      :Field Private Instance  r⍙ptr← 0
      :Field Public  Instance  hold 
      :Field Public  Instance  seeds← (?¯1+ 2* ##.WIN⊃63 32) 0 ⍝ Order: newseed oldseed. A seed fits in a UL.
        ∇ Init0  ; ⎕TRAP
          :Access Public
            :Implements Constructor
            ⎕TRAP← 0 'E' '##.DmxSig⍬'
            ⍙InitRand 
        ∇
        ∇ Free
            :Implements Destructor
            :If DEBUG ⋄ ⎕← 'rand: Free state var [',(⍕r⍙ptr),']'  ⋄ :EndIf
            :If 0≠ r⍙ptr
                {}RAW.RandClear r⍙ptr
                {}RAW.Free r⍙ptr
                r⍙ptr← 0
            :EndIf
        ∇
        ∇ p← ptr
          :Access Public
            p← r⍙ptr
        ∇
        ∇ ⍙InitRand  ; ok
            ok← 0
            hold← 'randState',⍕classCtr⊣ classCtr+← 1 
            :If 0≠ ##.⎕NC 'DEBUG' ⋄ DEBUG← ##.DEBUG= 2 ⋄ :EndIf 
            :Trap 0
                r⍙ptr← RAW.Malloc 64
                :If 0= r⍙ptr
                    ⎕SIGNAL randStateÊ
                :EndIf
                {}RAW.RandInitDef r⍙ptr
                ok← 1
                {}RAW.RandSeedU r⍙ptr (⊃seeds)                 ⍝ Seed from APL random #
                :If  DEBUG ⋄ ⎕← 'rand: Alloc state var [',(⍕r⍙ptr),']'  ⋄ :EndIf
            :Else
                :If 0≠ r⍙ptr
                    :If ok ⋄ {}RAW.RandClear r⍙ptr ⋄ :EndIf
                    {}RAW.Free r⍙ptr
                    :If DEBUG ⋄ ⎕← 'rand: Free state var [',(⍕r⍙ptr),']'  ⋄ :EndIf
                    r⍙ptr← 0
                :EndIf
                ##.DmxSig⍬                                        
            :EndTrap
        ∇
    :EndClass                                                  ⍝ RandState
    
    
⍝ ───────────────────────────────────────────────────────────────────────────────
⍝  4. LoadLib: locate libgmp and libc, and bind every needed routine into a namespace
⍝
⍝    Arg/Result  where   the namespace (here RAW, a :Field Shared) that receives
⍝                        the ⎕NA-bound functions. Pass a namespace, e.g. ().
⍝    Behavior:
⍝      1. If `loadComplete` already exists in `where`, return.
⍝      2. Probe a list of likely libgmp paths until one binds `Init`.
⍝      3. Bind malloc / free / memcpy from libc (used to allocate mpz_t and to
⍝         peek at the sign field — see PSignum). All three must come from the
⍝         SAME libc: each candidate is tried in one trap, and any partial
⍝         bindings from a failed candidate are expunged first, so a later
⍝         candidate cannot be mixed with an earlier one.
⍝      4. Bind each row of mpzTable as
⍝               apl_name RAW.⎕NA '<return_type> <gmpLib>|__gmpz_<gmpz_name> <signature>'
⍝         The <return_type> is omitted if (c-language) void.
⍝         The <signature> is in APL ⎕NA format, using pointers (P) and various integers.
⍝    Errors: Signals noGmpÊ if no library (or libc) is found; gmpLoadÊ if a routine
⍝            cannot be bound (the offending entry is echoed to the session).
⍝ ───────────────────────────────────────────────────────────────────────────────
    ∇ {where}← LoadLib where
          ; clib; field; gmpLib; gmpLibs; info; errs; nm; ok; pfx
          ; gm; ret; sgn; sysLib; sysLibs; trueLongs
        :If 0=≢where ⋄ where← ⎕NS '' ⋄ :EndIf                  ⍝ ⍬ (or an empty value) → fresh namespace
        → 0/⍨ where.⎕VGET ⊂'loadComplete' 0                    ⍝ Already exists and 1? Return!
        where.⎕DF 'gmpInt [gmp library]'     
        gmpLibs← (
            '/opt/homebrew/opt/gmp/lib/libgmp.dylib'           ⍝ macOS, Apple silicon (Homebrew)
            '/usr/local/opt/gmp/lib/libgmp.dylib'              ⍝ macOS, Intel (Homebrew)
            'libgmp.dylib'
            'libgmp.10.dylib'
            'libgmp.so.10'                                     ⍝ Linux, via the loader path
            '/usr/lib/x86_64-linux-gnu/libgmp.so.10'
            '/usr/lib/aarch64-linux-gnu/libgmp.so.10'
            '/usr/lib64/libgmp.so.10'
            'libgmp-10.dll'                                    ⍝ Windows
        )                                           
        ok← 0
        :For gmpLib  :In gmpLibs 
            :Trap 0
                'Init' where.⎕NA gmpLib,'|__gmpz_init P'       ⍝ Probe: does this path load?
                ok← 1 ⋄ :Leave
            :EndTrap
        :EndFor
        :If ~ok ⋄ ⎕SIGNAL noGmpÊ ⋄ :EndIf 
        
        sysLibs← '/usr/lib/libc.dylib' 'libc.so.6' 'msvcrt.dll'
        :For sysLib :In sysLibs 
            where.⎕EX 'Malloc' 'Free' 'MemCpyI2'               ⍝ Expunge any partial bindings from a failed candidate
            :Trap 0
                'Malloc'   where.⎕NA 'P ',sysLib,'|malloc U8'  ⍝ malloc(count) → pointer
                'Free'     where.⎕NA      sysLib,'|free P'
                'MemCpyI2' where.⎕NA      sysLib,'|memcpy >I4[2] P U8' ⍝ copy N bytes out as 2 ints (used for the sign)
                :If ∧/3= ⌊where.⎕NC 'Malloc' 'Free' 'MemCpyI2' ⍝ All three bound, all from this clib
                    :Leave
                :EndIf
            :EndTrap
        :EndFor
        :If ∨/3≠ ⌊where.⎕NC 'Malloc' 'Free' 'MemCpyI2'
            ⎕SIGNAL noGmpÊ
        :EndIf
        
    ⍝ C long is 64-bits on Unix/macOS/Linux but 32-bits on Windows
    ⍝ so a C long must not be bound as a fixed I8/U8. The table
    ⍝ uses two placeholders for C longs, expanded at ]LOAD / ⎕FIX time by
    ⍝ LoadLib (see below) to the right ⎕NA type for the platform:
    ⍝   UL = unsigned long int / mp_bitcnt_t : U8 on Unix, U4 on Windows
    ⍝   IL = signed long int                 : I8 on Unix, I4 on Windows
    ⍝ Not every U8/I8 is a C long. size_t (SizeInBase's return, and the
    ⍝ malloc/memcpy counts above) is 64-bit on Win64 as well as on Unix64,
    ⍝ so it stays U8. C int stays I4 on both platforms. The bit-index
    ⍝ functions (TstBit/SetBit/ClrBit/ComBit) take mp_bitcnt_t, an
    ⍝ *unsigned* long, so they are UL, not IL.
    ⍝
    ⍝ Binding table. Each row: APL name, GMP name (after __gmpz_), return type, arg types.
    ⍝   P = pointer (to an mpz_t)     U8 / I8 = 64-bit unsigned / signed int
    ⍝   UL/IL: Not an ⎕NA type. Converted to an ⎕NA type below (via ⎕R).
    ⍝   UL / IL = C unsigned / signed long (expanded at load time, see above)
    ⍝   I4 = 32-bit int               '' return = void (result left in the first mpz arg)
    ⍝ A trailing "U" in an APL name means the last operand is an unsigned machine int.
    ⍝ 'Rem' is deliberately NOT bound: it would duplicate 'FRem' (both fdiv_r).
    ⍝ There is no tdiv_r binding; use FRem for the floored remainder everywhere.
    ⍝ Every row must bind: a missing routine (e.g. prevprime before GMP 6.3) fails the whole load.
        mpzTable← (
        ⍝ APL synonym    gmpz name     return type       args
            'Abs'         'abs'            ''            'P P'
            'Add'         'add'            ''            'P P P'
            'AddMul'      'addmul'         ''            'P P P'
            'AddMulU'     'addmul_ui'      ''            'P P UL'
            'AddU'        'add_ui'         ''            'P P UL'
            'Clear'       'clear'          ''            'P'
            'Cmp'         'cmp'            'I4'          'P P' ⍝ <0, 0, >0
            'CmpI'        'cmp_si'         'I4'          'P IL' ⍝ compare to a signed machine int
            'CmpAbs'      'cmpabs'         'I4'          'P P' ⍝ compare absolute values
            'UiPow'       'ui_pow_ui'      ''            'P UL UL' ⍝ rop← base*exp (both unsigned ints)
            'Div'         'fdiv_q'         ''            'P P P' ⍝ Floored division
            'DivRemU'     'fdiv_qr_ui'     'UL'          'P P P UL'
            'DivRem'      'fdiv_qr'        ''            'P P P P'
            'Divisible'   'divisible_p'    'I4'          'P P'
            'DivU'        'fdiv_q_ui'      ''            'P P UL'
            'ExportU4'    'export'         ''            '>U4[] >U8 I4 U8 I4 U8 P'  ⍝ Exports unsigned
            'ExportI4'    'export'         ''            '>I4[] >U8 I4 U8 I4 U8 P'  ⍝ Exports signed
            'Fac'         'fac_ui'         ''            'P UL'
            'FRem'        'fdiv_r'         ''            'P P P' ⍝ Floored remainder
            'FRemU'       'fdiv_r_ui'      ''            'P P UL' ⍝ ditto
            'Gcd'         'gcd'            ''            'P P P'
            'GcdU'        'gcd_ui'         ''            'P P UL'
            'GetStr'      'get_str'        ''            '=0C[] I4 P' ⍝ Handle null termination automatically
            'GetU'        'get_ui'         'U8'          'P'
            'ImportU4'    'import'         ''            'P U8 I4 U8 I4 U8 <U4[]'
            'ImportI4'    'import'         ''            'P U8 I4 U8 I4 U8 <I4[]'
            'Init'        'init'           ''            'P'   ⍝ To zero (void)
            'IntL'        'get_si'         'IL'          'P'   ⍝ Raw get; valid only if IntFits (see IntL)
            'Invert'      'invert'         'I4'          'P P P' ⍝ Modular inverse: rop = a^-1 mod m (returns non-zero if exists)
            'IntFits'     'fits_slong_p'   'I4'          'P'   ⍝ mpz_fits_slong_p returns int, not I8
            'Jacobi'      'jacobi'         'I4'          'P P' ⍝ Jacobi symbol (a/b) -> returns -1, 0, 1
            'Lcm'         'lcm'            ''            'P P P'
            'LcmU'        'lcm_ui'         ''            'P P UL'
            'Mul'         'mul'            ''            'P P P'
            'MulU'        'mul_ui'         ''            'P P UL'
            'Neg'         'neg'            ''            'P P'
            'NextPrime'   'nextprime'      ''            'P P'
            'Pow'         'pow_ui'         ''            'P P UL'
            'PowUU'       'ui_pow_ui'      ''            'P UL UL' ⍝ Both args UL
            'PowM'        'powm'           ''            'P P P P' ⍝ Modular exponentiation: rop← base^exp mod mod
            'PrevPrime'   'prevprime'      'I4'          'P P' ⍝ GMP ≥ 6.3. Returns 2 definitely, 1 probably prime, 0 if none (op ≤ 2)
            'ProbabPrime' 'probab_prime_p' 'I4'          'P I4' ⍝ 2 definitely, 1 probably, 0 not
            'Root'        'root'           'I4'          'P P UL' ⍝ nonzero return ⇒ exact
            'Set'         'set'            ''            'P P'
            'SetI'        'set_si'         ''            'P IL'
            'SetStr'      'set_str'        'I4'          'P <0C1[] I4' ⍝ Handle null termination automatically
            'ShiftL'      'mul_2exp'       ''            'P P UL' ⍝ Shift left by n bits
            'ShiftR'      'tdiv_q_2exp'    ''            'P P UL' ⍝ Shift right by n bits, truncating toward zero
            'Size'        'size'           'U8'          'P'
            'SizeInBase'  'sizeinbase'     'U8'          'P I4' ⍝ size_t: 64-bit on Win64 and Unix64 alike, so stays U8
            'Sub'         'sub'            ''            'P P P'
            'SubU'        'sub_ui'         ''            'P P UL'
            'SubMul'      'submul'         ''            'P P P'
            'SubMulU'     'submul_ui'      ''            'P P UL'
        ⍝   Logical functions
            'TstBit'      'tstbit'         'I4'          'P UL' ⍝ Look at the actual bits of an mpz (big integer)
            'SetBit'      'setbit'         ''            'P UL'
            'ClrBit'      'clrbit'         ''            'P UL'
            'Scan1'       'scan1'          'UL'          'P UL' ⍝ UL_MAX if there is no such bit
            'Scan0'       'scan0'          'UL'          'P UL'
            'ComBit'      'combit'         ''            'P UL' ⍝ flip one bit (one's complement of that bit)
            'And'         'and'            ''            'P P P'
            'Or'          'ior'            ''            'P P P' ⍝ inclusive or
            'Xor'         'xor'            ''            'P P P'
        ⍝   Further number theory and conversion (all exist in GMP 6.3)
            'Com'         'com'            ''            'P P' ⍝ bitwise NOT: -x-1 in two's-complement
            'PopCount'    'popcount'       'UL'          'P'   ⍝ number of 1 bits; UL_MAX if negative
            'HamDist'     'hamdist'        'UL'          'P P' ⍝ differing bits; UL_MAX if signs differ
            'Bin'         'bin_ui'         ''            'P P UL' ⍝ rop← C(n,k), n any integer, k unsigned
            'Fib'         'fib_ui'         ''            'P UL'
            'Primorial'   'primorial_ui'   ''            'P UL' ⍝ product of the primes ≤ n
            'Sqrt'        'sqrt'           ''            'P P' ⍝ the sqrt 
            'SqrtRem'     'sqrtrem'        ''            'P P P' ⍝ root, remainder; op must be ≥ 0
            'PerfectSquare' 'perfect_square_p' 'I4'      'P'
            'PerfectPower' 'perfect_power_p'  'I4'      'P'
            'GcdExt'      'gcdext'         ''            'P P P P P'   ⍝ g s t a b:  a*s + b*t = g
            'DivExact'    'divexact'       ''            'P P P' ⍝ only valid if the division is exact
            'DivExactU'   'divexact_ui'    ''            'P P UL'
            'Congruent'   'congruent_p'    'I4'          'P P P' ⍝ a ≡ b (mod m)
            'GetD'        'get_d'          'F8'          'P'   ⍝ truncated double
            'ShiftRF'     'fdiv_q_2exp'    ''            'P P UL' ⍝ shift right, FLOORED
            'URandomM'    'urandomm'       ''            'P P P' ⍝ mpz: random # < the ceiling
            'URandomB'    'urandomb'       ''            'P P UL' ⍝ Random # based on bits
        ⍝   gmp calls-- handled specially. Note prefix...
            'RandInitDef' 'gmp_randinit_default' ''      'P'   ⍝ gmp: the default— Mersenne
            'RandSeedU'   'gmp_randseed_ui' ''           'P UL' ⍝ gmp: seed state with unsigned int
            'RandClear'   'gmp_randclear'  ''            'P'   ⍝ gmp:
        ) 
        errs← 0
        trueLongs← ('U8' 'I8')  ('U4' 'I4') ⊃⍨ WIN             ⍝ OS-dependent 
    ⍝  Convert pseudo-types UL and IL to the OS-specific type
        :For field :In (2 3)
            (field⊃¨mpzTable)← 'UL' 'IL' ⎕R trueLongs⊣ field⊃¨mpzTable
        :EndFor
        :If DEBUG≥2 
            ⎕← ' Name               ⎕NA rtype      |  fn_name  arguments'
            ⎕← ' ¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯       ¯¯¯¯¯         ¯¯¯¯¯¯¯  ¯¯¯¯¯¯¯¯¯'
        :EndIf 
        :For (nm gm ret sgn) :In mpzTable
            :Trap 6 11 102
                pfx← 'gmpz_'/⍨ 'gmp_'≢4↑gm
                info← '|__', pfx, gm, ' ', sgn
                nm where.⎕NA ret,' ', gmpLib, info
                :If DEBUG≥2                                    ⍝ DEBUG
                    ⎕← ' ',(18↑'''',nm,''''),' ⎕NA ''',(4↑ret),' [LIB]',info,''''
                :EndIf
            :Else
                errs+← 1
                ⎕← '*** Error loading Gmp library routine: '
                ⎕← '   ',nm,' ⎕NA ',info
                ⎕← '*** Key functionality may not be available'
            :EndTrap 
        :EndFor
        :If ×errs 
            ⎕← 75⍴'*'
            ⎕← '*** ',' ***',⍨ 67↑ (⍕errs),' GMP library routines could NOT be loaded'
            ⎕← '*** ',' ***',⍨ 1 1⊃⊃gmpLoadÊ
            ⎕← 75⍴'*'
        :EndIf 
        where.loadComplete← 0=errs   ⍝ 0 after a failed load, so a re-load retries (e.g. after installing GMP 6.3+)
    ∇
    LoadLib RAW   
    
⍝⍝ ───────────────────────────────────────────────────────────────────────────────
    ⍝:Section Types
    ⍝ ───────────────────────────────────────────────────────────────────────────────
    ⍝  IsMpz ⍵   1 if ⍵ is an object reference (assumed to be a gmpz; an invalid one fails when used), else 0
    ⍝  IsNum ⍵   1 if ⍵ is numeric. Test IsMpz first: IsNum makes a prototype, which for an object means ⎕NEW.
    ⍝  IsInt ⍵   1 if ⍵ is an APL integer SCALAR (|⍵| ≤ 2*64-1), else 0.   Vectors, strings and objects give 0.
    ⍝  IsUI  ⍵   1 if ⍵ is an APL integer scalar in 0 … UL_MAX (a C unsigned long), else 0.
    ⍝  IsStr ⍵   1 if ⍵ is a character array (and not an object), else 0.
    ⍝  Str2I ⍵   a string → APL integer scalar ('¯' or '-' for negatives). badAplÊ unless it is exactly one whole number.
    ⍝  ToInt ⍵   any of: APL integer, gmpz (via IntDF), integer string → APL integer. Others: badAplÊ.
    ⍝
    ⍝  See ALSO Set
    ⍝  The tests are deliberately minimal: a malformed value that gets past them is caught later,
    ⍝  at the ⎕NA call into libgmp.
    ⍝  Apply IsMpz before IsNum to avoid creating and destroying a "fill" mpz obj as a side ffect.
        
    ⍝ A quick test. Will reject frozen objects
        IsMpz← { (326= ⎕DR ⍵) ∧ 1= ≢⍵} 
    ⍝ A full test of an object. Slower. -- NOT USED, but you could!
        IsMpzX← { 9.2≠⎕NC ⊂,'⍵': 0 ⋄ gmpz∊⍥⎕CLASS ⍵ }          
        IsNum← 0=(⊃0⍴⊢)    
        ∇ b← IsInt o 
          :Access Public Shared 
            :If 0≠ ⍴⍴o ⋄ b← 0 
            :ElseIf (d← ⎕DR o)∊ 83 163 323 ⋄ b← 1 
            :ElseIf ~d∊ 645 1287 ⋄ b← 0
            :Else ⋄  b← (o=⌊o)∧ (|o)≤ UI64_MAX   
            :EndIf 
        ∇      
        IsUI← { IsInt ⍵: (⍵≥0)∧(⍵≤UL_MAX) ⋄ 0 }                ⍝ fits a C unsigned long
        IsUI32← { IsInt ⍵: (⍵≥0)∧(⍵≤UI32_MAX) ⋄ 0 }            ⍝ fits a C unsigned or an APL integer.
        IsStr← { IsMpz ⍵: 0 ⋄ ' '=⊃0⍴⍵ }                       ⍝ Must test IsMpz to avoid creating and destroying an mpz prototype
        Str2I← {
            ok i← ⎕VFI '¯'@('-'∘=)⊢ ⍵
          (1≠ ≢i) ∨ ~∧/ok: ⎕SIGNAL badAplÊ                     ⍝ empty, several numbers, or not a number
            i← ⍬⍴i
          (i≠⌊i) ∨ 'E'∊⍕i: ⎕SIGNAL badAplÊ                     ⍝ fractional, or too big for exact decimal float
            i
        }
        ToInt← { IsMpz ⍵: ⍵.IntDF ⋄ IsInt ⍵: ⍵ ⋄ IsStr ⍵: Str2I ⍵ ⋄ ⎕SIGNAL badAplÊ }
    ⍝:EndSection Types
    
⍝⍝ ───────────────────────────────────────────────────────────────────────────────
    ⍝:Section Construction and Value Setting
    ⍝ ───────────────────────────────────────────────────────────────────────────────
    ⍝  Constructors:
    ⍝     ⎕NEW gmpz                 → value 0
    ⍝     ⎕NEW gmpz  obj            → value of obj (gmpz, string, or APL integer), base 10
    ⍝     ⎕NEW gmpz (obj base)      → value of obj (as above, except string obj parsed in base 2…62).
    ⍝     ⎕NEW gmpz,⊂obj base       → Same as ⎕NEW gmpz (obj base)
        ∇ Init0 ; ⎕TRAP
          :Access Public
            :Implements Constructor
            ⎕TRAP← ∆TRAP
            ⍙InitObj                                           ⍝ Set to 0
        ∇
        ∇ Init args ; obj; base; ⎕TRAP
          :Access Public
            :Implements Constructor
            ⎕TRAP← ∆TRAP
            ⍙InitObj
        ⍝  We let ⎕THIS.Set handle invalid bases and values.
            :If IsStr ⊃args                                    ⍝ (init base): a 2-element vector, second element a number
            :Andif IsNum ⊃⌽args
                obj base← args
                base Set obj
            :Else
                Set args
            :EndIf
        ∇
    ⍝  ⍙InitObj (private): allocate 16 bytes for the mpz_t and mpz_init it.
    ⍝  If anything fails after malloc, the memory is released before badInitÊ is signalled.
    ⍝  We separate the initialisation and set so that we can ensure any system memory allocated
    ⍝  is freed, no matter what error occurs.
        ∇ ⍙InitObj ; err; t
            err← 0
            :Trap 0                                            ⍝ Capture problems so we can free storage!
                ⍙ptr← RAW.Malloc 16                            ⍝ mpz_t is 16 bytes on 64-bit
                :If ⍙ptr=0 ⋄ ⎕SIGNAL badInitÊ                  ⍝ Allocation failed
                :Else      ⋄ {}RAW.Init ⍙ptr
                :EndIf
            :Else
                err← 1
            :EndTrap
            :If err
                :If ×⍙ptr ⋄ {}RAW.Clear ⍙ptr ⋄ :EndIf
                {}RAW.Free ⍙ptr ⋄ ⍙ptr← 0
                ⎕SIGNAL badInitÊ
            :EndIf
            :If DEBUG≥ 1 
                ⎕← 'Alloc ',t← '[*GMPZ ',(⍕⍙ptr),'*]' ⋄ ⎕DF t
            :EndIf
        ∇
        
    ⍝  c← gmpz.New0  — NEW object with value 0 (shared method; explicit result, not shy)
        ∇ mpz← New0 ; ⎕TRAP
          :Access Public Shared
            ⎕TRAP← ∆TRAP
            mpz← ⎕NEW ⎕THIS 
        ∇
    ⍝  c← {base} gmpz.New b  — NEW object from b (shared method; explicit result, not shy).
    ⍝         base defaults to 10 and only matters when b is a string.
        ∇ mpz← {base} New val ; pP; ⎕TRAP
          :Access Public Shared
            ⎕TRAP← ∆TRAP
            :If 900⌶⍬ 
                :If IsMpz val
                    pP← val.ptr ⋄ val← ⍬
                    mpz← ∆GMPZ.New0 ⋄ {}RAW.Set mpz.ptr pP
                :Else 
                    mpz← ⎕NEW ∆GMPZ val
                :EndIf 
            :Else 
                mpz← ⎕NEW ∆GMPZ (val base)
            :EndIf
        ∇
        
    ⍝ {c}← {base} c.Set b  — overwrite c (⎕THIS) with a new value; returns c itself (shy alias, chainable).
    ⍝   b may be a gmpz, an APL integer, a string ('¯' is read as '-') or an APL bit vector.
    ⍝   base (default 10) applies only to strings; GMP accepts a base ∊ 2…62.
    ⍝   Returns ⎕THIS (shy), so calls can be chained: (x.Set 5).Inc
    ⍝   Errors: badObjÊ if the string is not a valid integer in that base;
    ⍝           badAplÊ if a numeric b is not a whole-number scalar (it is not truncated);
    ⍝           baseXtraÊ if a base is given  or <b> has multiple items with a non-string and non-boolean b.
        ∇ {mpz}← {base} Set b ; bP; dr; ⎕TRAP
          :Access Public Instance
            ⎕TRAP← ∆TRAP
            mpz← ⎕THIS
            dr← 80| ⎕DR b 
            :If dr= 0                                          ⍝ String 
                :If 900⌶⍬ ⋄ base← 10 ⋄ :EndIf
                ⍙SetStr b base ⋄ :Return
            :ElseIf dr=11                                      ⍝ boolean with at least two bits     
                Bits← b  ⋄ :Return 
            :ElseIf 1≠ ≢b 
                ⎕SIGNAL badAplÊ
            :ElseIf ~900⌶⍬                                     ⍝ base not allowed exc. for strings.
                ⎕SIGNAL baseXtraÊ 
            :EndIf  
            :Select dr 
              :Case 6                                          ⍝ gmpz 
                :If ⍙ptr≠ bP← b.ptr                            ⍝ Only copy a different mpz's value
                    {}RAW.Set ⍙ptr bP
                :EndIf
              :Case 3                                          ⍝ fits in long integer (signed or unsigned)
                {}RAW.SetI ⍙ptr b                         
              :Caselist 5 7                                    ⍝ Integer-like floats
                :If IsInt b                                    ⍝ Long-int stored in a float...
                    {}RAW.SetI ⍙ptr b
                :Else                                          ⍝ Treat as int string
                    ⍙SetStr (⍕b) 10
                :EndIf                                                                        
            :Else 
                ⎕SIGNAL badAplÊ
            :EndSelect
        ∇
    ⍝ ⍙SetStr (str base): private. Parse a string into ⎕THIS. GMP rejects a bad string or base (badObjÊ).
        ∇ ⍙SetStr (str base) ; rc
            str← '-'@('¯'∘=),str
            :If  str≡,'-' ⋄ ⎕SIGNAL badObjÊ ⋄ :EndIf 
            rc← RAW.SetStr ⍙ptr str base                       ⍝ SetStr will handle invalid numeric strings.
            ⎕SIGNAL badObjÊ/⍨ rc≠0
        ∇
        
    ⍝ d← c.Copy  — a NEW, independent gmpz with the same value (explicit result).  (Plain  d← c  only aliases.)
        ∇ c← Copy ; ⎕TRAP
          :Access Public Instance
            ⎕TRAP← ∆TRAP
            c← ∆GMPZ.New0
            {}RAW.Set c.ptr ⍙ptr                               ⍝ Do it in steps to avoid a hidden ref to ⎕THIS
        ∇
        
    ⍝  c← {c} gmpz.Coerce b
    ⍝     "Coerce" object b to a mpz.
    ⍝     ∘ If b is already an mpz,
    ⍝       set c as an alias of b;
    ⍝     ∘ Otherwise,
    ⍝       set c (create it if not passed in) to the value of int str, int, or boolean <b>
    ⍝     Return c.
    ⍝
        ∇ mpz← {mpz} Coerce b; ⎕TRAP
          :Access Public Shared
            ⎕TRAP← ∆TRAP
            :If 326= ⎕DR b ⋄ mpz← b ⋄ :Return 
            :ElseIf 900⌶⍬ ⋄ mpz← ⎕NEW ∆GMPZ 
            :EndIf 
            mpz.Set b   
        ∇
    ⍝  CoercePtr - Like Coerce, but returns a ptr to the object. Used internally only.
        CoercePtr← {  IsMpz ⍵: ⍵.ptr ⋄ ⍺← gmpz.New0 ⋄ (⍺.Set ⍵).ptr }
        
    ⍝ Destructor: runs automatically when the object is expunged or goes out of scope.
        ∇ Free
            :Implements Destructor
            :If DEBUG≥1 ⋄ ⎕← 'Freeing [*GMPZ ',(⍕⍙ptr),'*]' ⋄ :EndIf
            :If ⍙ptr≠ 0
                {}RAW.Clear ⍙ptr ⋄ {}RAW.Free ⍙ptr
                ⍙ptr← 0
            :EndIf
        ∇
    ⍝:EndSection Construction and Value Setting
    
⍝⍝ ───────────────────────────────────────────────────────────────────────────────
    ⍝:Section Initialise Statics: Global "scratch" mpz's used in _Dyad_ and elsewhere
    ⍝ ───────────────────────────────────────────────────────────────────────────────
    ⍝  InitStatics count
    ⍝    Initialise 1 or more scratch mpz's scratc[0], etc.  and their helper functions Ptr0, etc.
    ⍝  GLOBAL scratch mpz's used by the various GMPZ methods.
    ⍝          statics-- a vector of <count> scratch mpz's
    ⍝          Ptr0← statics[0]∘CoercePtr, Ptr1, ...
    ⍝_
        ∇ {ok}← InitStatics count  ; s; i; I; P
            statics← gmpz.New¨ count⍴ 0                        ⍝ Declare <count> statics (or as needed)
            P← ⊢ ⋄ :If DEBUG ⋄ P← (⎕∘← ) ⋄ :EndIf 
            :For s i :Ineach statics (⍳count) 
                I← P ('<i>' ⎕R (⍕i)) 
            ⍝  Ptr0← statics[0]∘CoercePtr, ...
                ⍎I 'Ptr<i>← statics[<i>]∘CoercePtr'            ⍝ Establish helper for each Ptr fn.
                s.⎕DF I '[*mpz statics[<i>]*]'                 ⍝ Display forms for debugging
            :EndFor 
            ok← count 
        ∇
    ⍝:EndSection Initialise Statics: Global "scratch" mpz's used in _Dyad_ and elsewhere
    
⍝⍝ ───────────────────────────────────────────────────────────────────────────────
    ⍝:Section Support Operators
    ⍝ ───────────────────────────────────────────────────────────────────────────────
    ⍝  _Dyad_: a 2-operand operator for use with common functions
    ⍝
    ⍝    [nzFlag] (fn1 _Dyad_ fn2) (a b)
    ⍝
    ⍝      fn1     GMP routine taking (dest src1 src2) as mpz pointers, e.g. RAW.Add
    ⍝      fn2     the matching "unsigned int" routine,                 e.g. RAW.AddU
    ⍝      a, b    arguments (any supported type); the destination is always ⎕THIS
    ⍝      nzFlag  1 → signal divZÊ if b is zero (division); default 0
    ⍝
    ⍝    Dispatch on the type of b:
    ⍝      APL integer ≥ 0 and ≤ UL_MAX → fn2 with b passed directly (fast path)
    ⍝      gmpz object, string, APL integer < 0 or > UL_MAX → b is made into an mpz (a gmpz is used as is;
    ⍝                                     otherwise it is copied into statics[1]), then fn1
    ⍝    `a` is always passed through (Ptr0 a): used as is if it is a gmpz, else copied into statics[0].
    ⍝    While Gmp allows for uints on the left (a) in some cases, we convert (a) to a gmpz obj
    ⍝    no matter what (this can be changed with additional coding).
    ⍝    The object a or b may be ⎕THIS itself — Gmp handles that.
    ⍝    Returns ⎕THIS.
        ∇ mpz← {nzFlag} (fn1 _Dyad_ fn2) (a b) ; aP; bP
            :If 900⌶⍬ ⋄ nzFlag← 0 ⋄ :EndIf                     ⍝ Must b be non-zero, no matter the type?
            :Hold statHold
                aP← ⍙ptr ⋄ :If a≢⎕THIS ⋄ aP← Ptr0 a ⋄ :EndIf   ⍝ Fast path: a defaults to ⎕THIS; skip Ptr0/IsMpz
                :If IsUI b                                     ⍝ APL unsigned integer in UL range, use fast path
                    :If nzFlag ∧ 0= b ⋄ ⎕SIGNAL divZÊ ⋄ :EndIf
                    {} fn2 ⍙ptr aP b                           ⍝ ==>  fn2  <==
                :Else                                          ⍝ b is an mpz, a string, a negative integer, or too large for UL.
                    bP← Ptr1 b
                    :If nzFlag ⋄ :Andif 0= PSignum bP ⋄ ⎕SIGNAL divZÊ ⋄ :EndIf
                    {} fn1 ⍙ptr aP bP                          ⍝ ==>  fn1  <==
                :EndIf
            :EndHold
            mpz← ⎕THIS
        ∇
    ⍝:EndSection Support Operators
    
⍝ ───────────────────────────────────────────────────────────────────────────────
    ⍝:Section Value Access: ⌷, ptr, Signum, IntL, IntDF, VFI, GetInBase, Get, sizes
    ⍝ ───────────────────────────────────────────────────────────────────────────────
    ⍝  Allow user access to the string form of the mpz.
    ⍝  If a is a gmpz object in APL, then
    ⍝     ⌷a
    ⍝  is the string representation (decimal, with '¯' for negatives).
        :Property Simple Default String
          :Access Public Instance
        ⍝  str← ⌷c  (also c.String)  — Retrieve the gmpz integer as a string of any length (visible)!
            ∇ buf← get ; n; ⎕TRAP
                ⎕TRAP← ∆TRAP
                :If ⍙ptr= 0 
                    ⎕SIGNAL badObjÊ                            ⍝ Whoops! Nothing there.
                :EndIf 
                n← 2+ RAW.SizeInBase ⍙ptr 10                   ⍝ digits + possible sign + NUL
            ⍝ Create a place in APL for the null-terminated string. from GetStr
                buf← '¯'@('-'∘=)⊢ RAW.GetStr (n⍴⎕UCS 0) 10 ⍙ptr ⍝ Import that result
            ∇
        :EndProperty
        
    ⍝ int← c.ptr  — the address of the underlying mpz_t (0 if released). Mainly for internal use.
        ∇ p← ptr ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            p← ⍙ptr
        ∇
        
    ⍝  int← c.Signum  — ¯1, 0 or 1 (visible). A fast (but in the weeds) way to get the sign from an mpz int.
    ⍝  It reads the `_mp_size` field of the mpz_t directly (its sign is the integer's sign)
    ⍝  rather than calling into GMP. If this makes you nervous, use the RAW.CmpI call
    ⍝  as shown in [Alt] comment in PSignum.
        ∇ si← Signum ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            si← PSignum ⍙ptr
        ∇
    ⍝ PSignum ptr: Signum when you already have a pointer to an mpz_t.
    ⍝  Copies 8 bytes from offset 0 of the mpz_t as two I4s; the second I4 is
    ⍝  _mp_size, whose sign is the integer's sign. 1⌷ is correct only under
    ⍝  ⎕IO←0, which this class sets. A null pointer signals badObjÊ.
        ∇ si← PSignum ptr ; CopyIVec
        ⍝  [Alt]  si← RAW.CmpI ptr 0   ⍝ Replaces two lines here.
            :If ptr=0 ⋄ ⎕SIGNAL badObjÊ ⋄ :EndIf 
          ⍝ Get the sign of the variable at offset 0 (two 4-byte integers)
            si← ×1⌷ RAW.MemCpyI2 (0 0) ptr 8 
        ∇
        
    ⍝  int← c.IntL  — c as a signed C long (64-bit on Unix; 32-bit on Windows), as an APL integer (visible).
    ⍝                  Errors: badIntÊ if the value does not fit. (Use IntDF for up to 34 digits.)
        ∇ int← IntL ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            :If 0= RAW.IntFits ⍙ptr ⋄ ⎕SIGNAL badIntÊ ⋄ :EndIf  
            int← RAW.IntL ⍙ptr
        ∇
    ⍝  int← c.IntDF  — c as an APL integer in decimal-float form (⎕FR 1287): exact up to 34 digits (±(¯1+10*34)) (visible).
    ⍝                  Errors: badIntÊ if it has more digits than that. Uses ⎕VFI on the string form.
        ∇ int← IntDF ; ok; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            (ok int)← ⍙TryDF
            :If ~ok ⋄ ⎕SIGNAL badIntÊ ⋄ :EndIf 
        ∇
    ⍝ ok int← c.VFI;  If c fits in an APL decimal float (up to 34 digits, as IntDF), returns (1 int) (visible),
    ⍝                 else returns (0 0).    (Like ⎕VFI, but never signals an error.)
        ∇ ok_int← VFI ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            ok_int← ⍙TryDF
        ∇
    ⍝ ⍙TryDF: private. (1 value) if ⎕THIS has ≤ 34 digits, else (0 0).
    ⍝ SizeInBase is exact or one too big, so 36 or more means at least 35 digits: skip ⎕VFI for those.
        ∇ (ok int)← ⍙TryDF  ; o; i   
            (ok int)← 0 0  
            :If RAW.IntFits ⍙ptr 
                (ok int)← 1 (RAW.IntL ⍙ptr)
            :ElseIf 36> RAW.SizeInBase ⍙ptr 10
                (o i)← ⎕VFI ⎕THIS.String 
                :If (∧/o)∧ 1=≢o ⋄ :AndIf (|i)≤ I128_MAX 
                    (ok int)← ⍬∘⍴¨ o i 
                :EndIf
            :EndIf
        ∇
        
    ⍝  f← c.Float — c as an approximate APL float (mpz_get_d: truncated toward zero, 53 bits) (visible).
    ⍝               Errors: badIntÊ if ⍵ has more than 1024 bits (it could exceed the largest double).
    ⍝               The C double is converted to a decimal float (⎕FR 1287) by its shortest decimal form, about 17 digits:
    ⍝               2*64 comes back as 18446744073709552000, not 18446744073709551616. Compare results with a tolerance.
        ∇ f← Float ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            :If 1024< RAW.SizeInBase ⍙ptr 2 ⋄  ⎕SIGNAL badIntÊ ⋄ :EndIf 
            f← RAW.GetD ⍙ptr
        ∇
        
    ⍝ str← {aplMinus} c.GetInBase n  -- Retrieves c as a string in base n (visible).
    ⍝ base∊ 2 … 62, and
    ⍝    (aplMinus=1) the result uses '¯' for negatives, like the ⌷ property.  <== the default.
    ⍝    (aplMinus=0) the result uses '-' for negatives, for exporting outside APL.
        ∇ str← {aplMinus} GetInBase base ; buf; n; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            base← ToInt base
            :If (base<2) ∨ (base>62) ⋄ ⎕SIGNAL badAplÊ ⋄ :EndIf  
            n← 2+ RAW.SizeInBase ⍙ptr base                     ⍝ digits + possible sign + NUL
        ⍝ Create a place in APL for the null-terminated string. from GetStr
            str← RAW.GetStr (n⍴⎕UCS 0) base ⍙ptr               ⍝ Import that result
            :If 900⌶⍬ ⋄ :Orif aplMinus
                str← '¯'@('-'∘=)⊢ str  
            :EndIf      
        ∇
        
    ⍝  str← {base} gmpz.Get b   (shared; base defaults to 10; visible result)
    ⍝  b is a gmpz, an APL integer or a decimal string (a string is always read in base 10).
    ⍝  Returns b as a string in the given base (2…62). Like APL's ⍺⊤⍵, but giving a string.
        ∇ str← {base} Get b ; x; ⎕TRAP
          :Access Public Shared
            ⎕TRAP← ∆TRAP
            :If 900⌶⍬ ⋄ base← 10 ⋄ :EndIf
            :Hold statHold
                x← statics[0] Coerce b                         ⍝ b itself if a gmpz; else statics[0] holding b
                str← x.GetInBase base
            :EndHold
        ∇
        
    ⍝  int← c.StrLen : Returns (visible) the number of characters required by c in APL,
    ⍝                   including the sign, if any.  Equivalent to ≢⌷x.
    ⍝  Example:   (bigNum.StrLen ≡ ≢⌷bigNum)                   ⍝ Returns 1 for gmpz objects.
    ⍝  Exact, without generating the string.
        ∇ len← StrLen ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            len← ⍙StrLenInBase 10
        ∇
    ⍝  int← c.StrLenInBase n : As StrLen, but for the string in the given base n (2…62):
    ⍝                   Equivalent to ≢obj.GetInBase base, including the sign.
        ∇ len← StrLenInBase base ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            base← ToInt base
            :If (base<2) ∨ (base>62) ⋄ ⎕SIGNAL badAplÊ ⋄ :EndIf 
            len← ⍙StrLenInBase base
        ∇
    ⍝ ⍙StrLenInBase base: private; base already validated.
    ⍝ SizeInBase is the true digit count, or 1 too many. To decide, compare |x| with base*n-1:
    ⍝ do it in APL if x fits a C long (IntFits), else with an mpz (base*n-1 by UiPow).
        ∇ len← ⍙StrLenInBase base ; n; p; v
            n← RAW.SizeInBase ⍙ptr base
            :If RAW.IntFits ⍙ptr
                v← RAW.IntL ⍙ptr
                len← (n- (n>1)∧ (|v)< base*n-1) + v<0          ⍝ n=1 is exact (guards 0)
            :Else
                :Hold statHold 
                    p← statics[0].ptr                          ⍝ class "scratch" mpz objects 
                    {}RAW.UiPow p base (n-1)                   ⍝ t← base*n-1
                    len← (n- 0> RAW.CmpAbs ⍙ptr p) + ¯1= PSignum ⍙ptr
                :EndHold 
            :EndIf
        ∇
        
    ⍝  int← c.BitLen  : Returns (visible) the number of bits required to hold c in two's complement,
    ⍝                  including the sign bit: BitLen 0 is 1, BitLen 7 is 4, BitLen 8 is 5, BitLen ¯8 is 4.
    ⍝                  It equals ≢obj.Bits. Bits are what can be accessed and set via index. See obj.Bit[ix].
        ∇ len← BitLen ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            len← ∆BitLenMin
        ∇
    ⍝ Determine minimum bit-width in twos complement.
    ⍝   len← ∆BitLenMin ptr
        ∇ len← ∆BitLenMin  
            :Select PSignum ⍙ptr 
              :Case 0   
                len← 1 
              :Case 1
                len← 1 + RAW.SizeInBase ⍙ptr 2                 ⍝ ⍝ magnitude bits (exact in base 2) plus a 0 sign bit
            :Else                        
                k← RAW.SizeInBase ⍙ptr 2
                lowBit← RAW.Scan1 ⍙ptr 0                       ⍝ 0-based index of the lowest '1' bit in magnitude
                len← k + lowBit≠ k- 1                          ⍝ k bits if exact power of 2, else k + 1
            :EndSelect 
        ∇
    ⍝:EndSection Value Access
    
⍝ ───────────────────────────────────────────────────────────────────────────────
    ⍝:Section Arithmetic
    ⍝ ───────────────────────────────────────────────────────────────────────────────
    ⍝  Common calling forms for the dyadic methods in this section (c = the receiver; Fn = any method):
    ⍝        {c}← {a} c.Fn b   →  c← a Fn b    (left argument a defaults to ⎕THIS, i.e. c)
    ⍝  The result {c} is shy and is always ⎕THIS itself (an alias, not a copy), so calls can be chained.
        
    ⍝  {c}← {a} c.Add b   →  c← a + b  (shy alias to c)
        ∇ {mpz}← {a} Add b ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP ⋄ :If 900⌶⍬ ⋄ a← ⎕THIS ⋄ :EndIf
            mpz← RAW.Add _Dyad_ RAW.AddU a b
        ∇
    ⍝  {c}← {a} c.Sub b   →  c← a - b  (shy alias to c)
        ∇ {mpz}← {a} Sub b ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP ⋄ :If 900⌶⍬ ⋄ a← ⎕THIS ⋄ :EndIf
            mpz← RAW.Sub _Dyad_ RAW.SubU a b
        ∇
    ⍝  {c}← {a} c.Mul b   →  c← a × b  (shy alias to c)
        ∇ {mpz}← {a} Mul b ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP ⋄ :If 900⌶⍬ ⋄ a← ⎕THIS ⋄ :EndIf
            mpz← RAW.Mul _Dyad_ RAW.MulU a b
        ∇
    ⍝ {c}← {a} c.MulM (b m)  →  c← m| a × b  (shy alias to c; a defaults to c)
    ⍝ NOT AN INTRINSIC. Added as a convenience.
        ∇ {mpz}← {a} MulM (b m) ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP ⋄ :If 900⌶⍬ ⋄ a← ⎕THIS ⋄ :EndIf
            mpz← RAW.Mul _Dyad_ RAW.MulU a b
            m Res mpz 
        ∇
    ⍝ {c}← a c.AddMul b  →  c+← a × b  (shy alias to c; a is required)
        ∇ {mpz}← a AddMul b; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            :If ~IsInt b ⋄ :Orif b≥0 
                mpz← RAW.AddMul _Dyad_ RAW.AddMulU a b
            :Else 
                mpz← RAW.SubMul _Dyad_ RAW.SubMulU a (-b)
            :EndIf 
        ∇
    ⍝ {c}← a c.SubMul b  →  c-← a × b  (shy alias to c; a is required)
        ∇ {mpz}← a SubMul b; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            :If ~IsInt b ⋄ :Orif b≥0 
                mpz← RAW.SubMul _Dyad_ RAW.SubMulU a b
            :Else 
                mpz← RAW.AddMul _Dyad_ RAW.AddMulU a (-b)
            :EndIf 
        ∇
    ⍝  {c}← {a} c.Div b  →  c← Floor( a ÷ b )  (floored quotient; shy alias to c)
    ⍝  a defaults to c.
    ⍝  Errors: divZÊ if b is 0.
        ∇ {mpz}← {a} Div b ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP ⋄ :If 900⌶⍬ ⋄ a← ⎕THIS ⋄ :EndIf
            mpz← 1 RAW.Div _Dyad_ RAW.DivU a b                 ⍝ ⍺ of 1: Ensure b≠0
        ∇
    ⍝   rem← {a} c.DivRem b  →  c← ⌊a÷b, rem← b|a.
    ⍝      Sets c to the floored quotient, and returns the remainder rem (shy) as a NEW gmpz (not an alias).
    ⍝   a defaults to c.
    ⍝   DivRemU returns the remainder as a UL as well; that return value is
    ⍝   ignored — the remainder is in rem, not in statics[2].
    ⍝   Errors: divZÊ if b is 0.
        ∇ {rem}← {a} DivRem b ; aP; bP; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP ⋄ :If 900⌶⍬ ⋄ a← ⎕THIS ⋄ :EndIf
            rem← ∆GMPZ.New0                                    ⍝ remainder returned as a new gmpz
            :Hold statHold
                aP← Ptr0 a
                :If IsUI b
                    :If 0= b ⋄  ⎕SIGNAL divZÊ ⋄ :EndIf 
                    {}RAW.DivRemU ⍙ptr rem.ptr aP b            ⍝ fdiv_qr_ui: remainder also returned as UL, ignored
                :Else
                    bP← Ptr1 b
                    :If 0= PSignum bP ⋄ ⎕SIGNAL divZÊ ⋄ :EndIf 
                    {}RAW.DivRem ⍙ptr rem.ptr aP bP            ⍝ fdiv_qr: q=⍙ptr, r=remP
                :EndIf
            :EndHold
        ∇
    ⍝ {c}← m c.Res b   →  c← m | b  (shy alias to c; dyadic only: m is required, no default)
    ⍝ The Res residue/modulo is in the APL order using APL's rules.
    ⍝ APL's ⍺|⍵: ⍺ is the divisor, result is floored (sign of ⍺); 0|⍵ is ⍵
    ⍝ * In APL, when the left argument (divisor) is 0, the residue/modulo function is
    ⍝   defined to return the right argument unchanged.
    ⍝ Special case: if the modulus is the (unsigned) integer 2, we use a fast bit test:
    ⍝   ⎕THIS is set to bit 0 of b (0 if b is even, 1 if b is odd).
        ∇ {mpz}← mod Res b ; modP; bP; ⎕TRAP                   ⍝ Res (Residue): mod | b 
          :Access Public
            ⎕TRAP← ∆TRAP
            :Hold statHold
                bP← Ptr1 b
                :If IsUI mod
                    :Select mod
                      :Case 0 ⋄ :If ⍙ptr≠ bP ⋄ {}RAW.Set ⍙ptr bP ⋄ :EndIf   ⍝ b← 0|b
                      :Case 2 ⋄ {}⎕THIS.Set RAW.TstBit bP 0    ⍝ ⎕THIS← bit 0 of b
                    :Else
                        {}RAW.FRemU ⍙ptr bP mod
                    :EndSelect
                :Else
                    modP← Ptr0 mod
                    :If 0= PSignum modP                        ⍝ zero gmpz or string modulus
                        :If ⍙ptr≠ bP ⋄ {}RAW.Set ⍙ptr bP ⋄ :EndIf ⍝ b← 0| b
                    :Else
                        {}RAW.FRem ⍙ptr bP modP
                    :EndIf
                :EndIf
            :EndHold
            mpz← ⎕THIS
        ∇
    ⍝  {c}← c.Neg   →  c← -c  (niladic, in place; shy alias to c.  To set c← -b:  (c.Set b).Neg )
        ∇ {mpz}← Neg ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            {}RAW.Neg ⍙ptr ⍙ptr
            mpz← ⎕THIS
        ∇
    ⍝  {c}← c.Abs   →  c← |c  (niladic, in place; shy alias to c.  To set c← |b:  (c.Set b).Abs )
        ∇ {mpz}← Abs ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            {}RAW.Abs ⍙ptr ⍙ptr
            mpz← ⎕THIS
        ∇
    ⍝  {c}← c.Inc  — increments c by 1 in place (shy alias to c)
        ∇ {mpz}← Inc ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            {}RAW.AddU ⍙ptr ⍙ptr 1
            mpz← ⎕THIS
        ∇
    ⍝  {c}← c.Dec  — decrements c by 1 in place (shy alias to c)
        ∇ {mpz}← Dec ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            {}RAW.SubU ⍙ptr ⍙ptr 1
            mpz← ⎕THIS
        ∇
    ⍝  bool← c.Even / bool← c.Odd  — parity tests (via the lowest bit, correct for negatives too);
    ⍝  return a visible 1 or 0.
        ∇ bool← Even ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            bool← 0= RAW.TstBit ⍙ptr 0
        ∇
        ∇ bool← Odd ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            bool← 1= RAW.TstBit ⍙ptr 0
        ∇
    ⍝  {c}← {a} c.Gcd b   →  c← a∨b  (greatest common divisor, ≥ 0; shy alias to c)
        ∇ {mpz}← {a} Gcd b ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP ⋄ :If 900⌶⍬ ⋄ a← ⎕THIS ⋄ :EndIf
            mpz← RAW.Gcd _Dyad_ RAW.GcdU a b
        ∇
    ⍝  {c}← {a} c.Lcm b   →  c← a∧b  (least common multiple, ≥ 0; shy alias to c)
        ∇ {mpz}← {a} Lcm b ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP ⋄ :If 900⌶⍬ ⋄ a← ⎕THIS ⋄ :EndIf
            mpz← RAW.Lcm _Dyad_ RAW.LcmU a b
        ∇
    ⍝  {c}← {a} c.DivExact b   →  c← a ÷ b  (shy alias to c), FAST but only valid when b divides a exactly
    ⍝  (the result is otherwise meaningless). Use Div for a general floored quotient.  divZÊ if b is 0.
        ∇ {mpz}← {a} DivExact b ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP ⋄ :If 900⌶⍬ ⋄ a← ⎕THIS ⋄ :EndIf
            mpz← 1 RAW.DivExact _Dyad_ RAW.DivExactU a b
        ∇
    ⍝  bool← c.Divisible b  -- Is c divisible by b?  Returns 0 or 1 (visible; c unchanged).
    ⍝  Unlike standard division functions which throw exceptions or crash on zero,
    ⍝  mpz_divisible_p explicitly accepts d = 0. Following mathematical rules, only 0 is considered divisible by 0.
        ∇ bool← Divisible b ; bP; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            :Hold statHold
                bP← Ptr1 b
                bool← 0≠ RAW.Divisible ⍙ptr bP
            :EndHold
        ∇
    ⍝  {c}← c.Fac n   →  c← !n  (shy alias to c).  n must be a non-negative integer fitting in a
    ⍝    C unsigned long: 0 ≤ num ≤ UL_MAX (32-bit on Windows, 64-bit elsewhere).
    ⍝    n may be an APL integer, an integer string, or a gmpz.
    ⍝  Large factorials are limited only by memory and time — see the resource note in the header.
        ∇ {mpz}← Fac num ; ok; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            :If IsMpz num
                num← num.IntL                                  ⍝ Issues its own error, if needed!
            :ElseIf IsStr num
                ok num← ⎕VFI num
                :If (1≠≢ok) ∨ ~∧/ok ⋄ ⎕SIGNAL facBadÊ ⋄ :EndIf  
                num← ⍬⍴num
            :EndIf
            :If ~IsUI num ⋄ ⎕SIGNAL facBadÊ ⋄ :EndIf           ⍝ also catches negatives, fractions, vectors
            {}RAW.Fac ⍙ptr num
            mpz← ⎕THIS
        ∇
    ⍝:EndSection Arithmetic
    
⍝ ───────────────────────────────────────────────────────────────────────────────
    ⍝:Section Powers, Roots, Modular Arithmetic, Primes
    ⍝ ───────────────────────────────────────────────────────────────────────────────
    ⍝  {c}← {a} c.Pow exp  →  c← a*exp. exp is in the APL style, see below.
    ⍝    exp must be a non-negative APL integer (power) or, to within ⎕DCT, the
    ⍝    reciprocal of a positive integer (n-th root, truncated).
    ⍝   Thus forms like c← a*10 and c← a* ÷2 are valid.
    ⍝   Note: Even roots of negative numbers are rejected (powÊ).
    ⍝   Left argument a defaults to ⎕THIS (c).
        ∇ {mpz}← {a} Pow exp ; eUI; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            eUI← IsUI exp
            :If 900⌶⍬                                          ⍝ Monadic: always uses ⍙ptr
                ⍙PowGU ⍙ptr eUI exp
            :ElseIf IsMpz a                                    ⍝ Dyadic with gmpz left arg: uses a.ptr
                ⍙PowGU a.ptr eUI exp
            :ElseIf eUI ∧ IsUI a                               ⍝ Dyadic small-int PowUU: no pointer needed
                {}RAW.PowUU ⍙ptr a exp
            :Else                                              ⍝ Only case where Ptr0 writes into statics[0]
                :Hold statHold
                    ⍙PowGU (Ptr0 a) eUI exp
                :EndHold
            :EndIf
            mpz← ⎕THIS
        ∇ 
    ⍝ ⍙PowGU - Pow's helper when a is a pointer (not a UI).
        ∇ ⍙PowGU (aP eUI exp) ; inv
            :If eUI
                {}RAW.Pow ⍙ptr aP exp
            :ElseIf IsNum exp ⋄ :Andif ×inv← ⍙PowGetEI exp
                :If ¯1= PSignum aP
                    :If 1≠ 2|inv ⋄ ⎕SIGNAL powNegBaseÊ ⋄ :EndIf 
                :EndIf
                {}RAW.Root ⍙ptr aP inv
            :Else
                ⎕SIGNAL powÊ
            :EndIf
        ∇
    ⍝  Get the inverse of the exponent and validate as root. Else, returns 0.
        ⍙PowGetEI← {inv← ⌊0.5+ i← ÷⍵ ⋄ 0= inv: 0 ⋄ ~IsUI inv: 0 ⋄ (1E¯12×inv)> |i- inv: inv ⋄ 0 }
        
    ⍝  {c}← c.Sqrt  →  c← ⌊√c (niladic, in place; shy alias to c). Errors: sqrtNegÊ if c<0.
        ∇ {mpz}← Sqrt ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            :If 0> PSignum ⍙ptr ⋄ ⎕SIGNAL sqrtNegÊ ⋄ :EndIf  
            {}RAW.Sqrt ⍙ptr ⍙ptr
            mpz← ⎕THIS
        ∇
        
    ⍝ {c}← {a} c.PowM (e m)   →  c← m | a*e  (shy alias to c; a defaults to c)
    ⍝ exp and mod may be gmpz objects, APL integers, or strings.
    ⍝ Guards: exp must be ≥ 0 (powÊ otherwise); mod must be > 0
    ⍝ (divZÊ for mod = 0, powÊ for mod < 0).
        ∇ {mpz}← {a} PowM exp_mod ; aP; exp; expP; mod; modP; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            :If 900⌶⍬ ⋄ a← ⎕THIS ⋄ :EndIf
            exp mod← exp_mod                                   ⍝ Unpack exponent and modulus
            :Hold statHold
                aP← Ptr0 a                                     ⍝ Base -> statics[0] if not a gmpz
                expP← Ptr1 exp                                 ⍝ Exponent -> statics[1]
                modP← Ptr2 mod                                 ⍝ Modulus -> statics[2]
                :If 0> PSignum expP                            ⍝ Modulus cannot be negative
                :Orif 0> PSignum modP                          ⍝ Exponent cannot be negative
                    ⎕SIGNAL powÊ
                :ElseIf 0= PSignum modP                        ⍝ Modulus cannot be zero
                    ⎕SIGNAL divZÊ 
                :EndIf                   
                {}RAW.PowM ⍙ptr aP expP modP                   ⍝ Call GMP: ⍙ptr← (aP ^ expP) % modP
            :EndHold
            mpz← ⎕THIS
        ∇
    ⍝ rc← {a} c.Invert m   — compute modular inverse a^-1 mod m (visible rc; c overwritten).
    ⍝ Updates receiver with the inverse if it exists, returning 1 (success) or 0 (no inverse;
    ⍝ the receiver is then meaningless).
    ⍝ Guards: mod must be > 0 (divZÊ for mod = 0, powÊ for mod < 0).
        ∇ rc← {a} Invert mod ; aP; modP; pS; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP ⋄ :If 900⌶⍬ ⋄ a← ⎕THIS ⋄ :EndIf
            :Hold statHold
                aP← Ptr0 a  
                pS← PSignum modP← Ptr1 mod  
                :If 0= pS  ⋄ ⎕SIGNAL divZÊ                     ⍝ Modulus cannot be zero
                :ElseIf 0> pS ⋄ ⎕SIGNAL powÊ                   ⍝ Modulus cannot be negative
                :EndIf                    
                rc← RAW.Invert ⍙ptr aP modP                    ⍝ Returns non-zero on success, 0 if none
            :EndHold
        ∇
    ⍝ rc← {a} c.Jacobi b   — compute the Jacobi symbol (a/b), returning -1, 0, or 1 (visible; c unchanged).
    ⍝ b must be an odd integer (per GMP specifications); an even b signals badAplÊ.
        ∇ rc← {a} Jacobi b ; aP; bP; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            :Hold statHold
                :If 900⌶⍬ ⋄ aP← ⍙ptr ⋄ :Else ⋄ aP← Ptr0 a ⋄ :EndIf
                bP← Ptr1 b
                :If ~RAW.TstBit bP 0 ⋄ ⎕SIGNAL badAplÊ ⋄ :EndIf 
                rc← RAW.Jacobi aP bP
            :EndHold
        ∇
    ⍝  rc← c.ProbabPrime reps  — tests the receiver c; visible result 2/1/0.
    ⍝      reps: REQUIRED right argument. Reasonable values are between 15 and 50.
    ⍝            Specify 0 for the default (24, a "good" compromise).
    ⍝  Return 2 if n is definitely prime,
    ⍝  return 1 if n is probably prime (without being certain), or
    ⍝  return 0 if n is definitely non-prime.
    ⍝  The Gmp manual suggests values between 15 and 50 are reasonable, and
    ⍝  says that with 24 reps the chance of a composite slipping through is
    ⍝  negligible for practical purposes.
        ∇ bool← ProbabPrime cycles ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP   
            cycles← ToInt cycles
            :If ~IsUI32 cycles ⋄ ⎕SIGNAL badUInt32Ê ⋄ :EndIf 
            bool← RAW.ProbabPrime ⍙ptr (cycles 24⊃⍨ 0= cycles) 
        ∇
    ⍝  {c}← c.NextPrime b: Sets c to the next (pseudo)prime greater than b (shy alias to c).
        ∇ {mpz}← NextPrime b ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            :Hold statHold
                {}RAW.NextPrime ⍙ptr (Ptr1 b)
            :EndHold
            mpz← ⎕THIS
        ∇
    ⍝  {c}← c.PrevPrime b  — Sets c to the (pseudo)prime previous to b (shy alias to c; GMP ≥ 6.3, mpz_prevprime).
    ⍝  Errors: noPrevPrimeÊ if there is none (⍵ ≤ 2).  See PrevPrime2 for the certainty.
        ∇ {mpz}← PrevPrime b ; rc; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            :Hold statHold
                rc← RAW.PrevPrime ⍙ptr (Ptr1 b)
            :EndHold
            :If 0= rc ⋄  ⎕SIGNAL noPrevPrimeÊ ⋄ :EndIf 
            mpz← ⎕THIS
        ∇
    ⍝  (c rc)← c.PrevPrime2 b  — visible pair: c is the receiver (alias, overwritten), rc the certainty.
    ⍝  Like PrevPrime, but also returns the return code of mpz_prevprime:
    ⍝  rc is 2 (definitely prime), 1 (probably prime), or 0 (no previous prime exists; mpz is meaningless).
    ⍝  It never signals noPrevPrimeÊ.
        ∇ mpz_rc← PrevPrime2 b ; rc; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            :Hold statHold
                rc← RAW.PrevPrime ⍙ptr (Ptr1 b)
            :EndHold
            mpz_rc← ⎕THIS rc
        ∇
        
    ⍝ {c}← {n} c.Bin k   →  c← C(n,k): n choose k  (shy alias to c).  n defaults to the receiver; it may be negative
    ⍝   (GMP uses the generalised binomial). k must be a non-negative integer no larger than a C unsigned long
    ⍝   (badUIntÊ otherwise). Large results are limited only by memory and time.  APL's  k!n  is  n c.Bin k.
        ∇ {mpz}← {n} Bin k ; nP; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            k← ToInt k
            :If ~IsUI k ⋄  ⎕SIGNAL badUIntÊ ⋄ :EndIf  
            :Hold statHold
                :If 900⌶⍬ ⋄ nP← ⍙ptr ⋄ :Else ⋄ nP← Ptr0 n ⋄ :EndIf
                {}RAW.Bin ⍙ptr nP k
            :EndHold
            mpz← ⎕THIS
        ∇
    ⍝ {c}← c.Fib n  →  c← the n-th Fibonacci number (Fib 0 is 0, Fib 1 is 1) (shy alias to c).  n: non-negative integer (badUIntÊ).
        ∇ {mpz}← Fib n ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            n← ToInt n
            :If ~IsUI n ⋄  ⎕SIGNAL badUIntÊ ⋄ :EndIf 
            {}RAW.Fib ⍙ptr n
            mpz← ⎕THIS
        ∇
    ⍝ {c}← c.Primorial n  →  c← the product of all primes ≤ n (Primorial 0 and 1 are 1) (shy alias to c).  n: as Fib.
        ∇ {mpz}← Primorial n ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            n← ToInt n
            :If ~IsUI n ⋄  ⎕SIGNAL badUIntÊ ⋄ :EndIf 
            {}RAW.Primorial ⍙ptr n
            mpz← ⎕THIS
        ∇
    ⍝ rem← c.SqrtRem b  →  c← ⌊√b  and the returned (shy) NEW gmpz rem← b - c*2 (not an alias).
    ⍝   Errors: sqrtNegÊ if b is negative.  (For the root alone, Pow÷2 does the same.)
        ∇ {rem}← SqrtRem b ; bP; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            rem← ∆GMPZ.New0
            :Hold statHold
                bP← Ptr1 b
                :If  0> PSignum bP ⋄ ⎕SIGNAL sqrtNegÊ ⋄ :EndIf 
                {}RAW.SqrtRem ⍙ptr rem.ptr bP
            :EndHold
        ∇
    ⍝ st← {a} c.GcdExt b   →  Extended GCD: c← a∨b (the gcd, as Gcd gives) and the returned (shy) pair
    ⍝   st← s t of NEW gmpz's, with  (a×s)+(b×t) = mpz.   a defaults to the receiver.  (Invert is built on this.)
        ∇ {st}← {a} GcdExt b ; aP; bP; s; t; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            :If 900⌶⍬ ⋄ a← ⎕THIS ⋄ :EndIf
            s← ∆GMPZ.New0
            t← ∆GMPZ.New0 
            :Hold statHold
                aP← Ptr0 a ⋄ bP← Ptr1 b
                {}RAW.GcdExt ⍙ptr s.ptr t.ptr aP bP
            :EndHold
            st← s t
        ∇
    ⍝ bool← c.IsSquare / bool← c.IsPower — is the receiver a perfect square / a perfect power (a*k, k>1)? (visible; c unchanged)
    ⍝   Visible 0/1.  0 and 1 are both; negatives are never squares, and are powers only if an odd power.
        ∇ bool← IsSquare ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            bool← 0≠ RAW.PerfectSquare ⍙ptr
        ∇
        ∇ bool← IsPower ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            bool← 0≠ RAW.PerfectPower ⍙ptr
        ∇
    ⍝ bool← {a} c.Congruent (b m)   →  Is a ≡ b (mod m)?  a defaults to the receiver. Visible 0/1; c unchanged.
    ⍝   m = 0: true only if a = b.  b and m: gmpz, integer or string.
        ∇ bool← {a} Congruent (b m) ; aP; bP; mP; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            :Hold statHold
                :If 900⌶⍬ ⋄ aP← ⍙ptr ⋄ :Else ⋄ aP← Ptr0 a ⋄ :EndIf
                bP← Ptr1 b
                mP← Ptr2 m
                bool← 0≠ RAW.Congruent aP bP mP
            :EndHold
        ∇
    ⍝:EndSection Powers, Roots, Modular Arithmetic, Primes
    
⍝ ───────────────────────────────────────────────────────────────────────────────
    ⍝:Section Bit Logic: Shift, And/Or/Xor, TestBit/SetBit/Flip, Scan/Iota
    ⍝ ───────────────────────────────────────────────────────────────────────────────
    ⍝  {c}← h c.Shift b  →  c← b × 2*h  (shy alias to c; dyadic only, h required)
    ⍝    h > 0  shift left  (multiply by 2*h, where * is power)
    ⍝    h < 0  shift right (divide by 2*|h|, truncating toward zero)
    ⍝    h = 0  copy b unchanged
    ⍝    h may be an APL integer, integer string or gmpz; it must be a whole number (else shiftÊ)
    ⍝    with |h| ≤ UL_MAX.
    ⍝  {c}← h c.ShiftFloor b: the same (shy alias to c), except that a right shift FLOORS (toward ¯∞, like APL's ⌊b÷2*|h|):
    ⍝    ¯1 Shift ¯7 is ¯3, but ¯1 ShiftFloor ¯7 is ¯4.  They differ only for negative b.
        ∇ {mpz}← h Shift b ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            mpz← 0 ⍙Shift h b
        ∇
        ∇ {mpz}← h ShiftFloor b ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            mpz← 1 ⍙Shift h b
        ∇
    ⍝ ⍙Shift (h b): private, dyadic. fl∊ 0 1: 1 floors a right shift, 0 truncates it.
        ∇ mpz← fl ⍙Shift (h b) ; bP
            :If ~IsMpz h ⋄ :Andif IsNum h ⋄ :Andif h≠ ⌊h       ⍝ Non-integer numeric shift
                ⎕SIGNAL shiftÊ
            :EndIf
            h← ToInt h                                         ⍝ h: how much to shift (gmpz / string / APL int)
            :If (|h)> UL_MAX ⋄ ⎕SIGNAL shiftÊ ⋄ :EndIf         ⍝ Shift amount must fit in a UL
            :Hold statHold
                bP← Ptr1 b
                :Select ×h
                  :Case  1 ⋄ {}RAW.ShiftL ⍙ptr bP h            ⍝ left shift: a multiplication by 2*h
                  :Case ¯1
                    :If fl ⋄ {}RAW.ShiftRF ⍙ptr bP (-h)        ⍝ right shift: floored division by 2*|h|
                    :Else  ⋄ {}RAW.ShiftR ⍙ptr bP (-h)         ⍝ right shift: division by 2*|h|, truncating toward zero
                    :EndIf
                :Else
                    :If ⍙ptr≠ bP ⋄ {}RAW.Set ⍙ptr bP ⋄ :EndIf  ⍝ Return mpz← b
                :EndSelect
            :EndHold
            mpz← ⎕THIS
        ∇
        
    ⍝ {c}← {a} c.And b / c.Or b / c.Xor b  →  c← a ∧ b etc., bit by bit (two's complement; shy alias to c)
        ∇ {mpz}← {a} And b ; aP; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            :Hold statHold
                :If 900⌶⍬ ⋄ aP← ⍙ptr ⋄ :Else ⋄ aP← Ptr0 a ⋄ :EndIf
                {}RAW.And ⍙ptr aP (Ptr1 b)
            :EndHold
            mpz← ⎕THIS
        ∇
        ∇ {mpz}← {a} Or b ; aP; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            :Hold statHold
                :If 900⌶⍬ ⋄ aP← ⍙ptr ⋄ :Else ⋄ aP← Ptr0 a ⋄ :EndIf
                {}RAW.Or ⍙ptr aP (Ptr1 b)
            :EndHold
            mpz← ⎕THIS
        ∇
        ∇ {mpz}← {a} Xor b ; aP; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            :Hold statHold
                :If 900⌶⍬ ⋄ aP← ⍙ptr ⋄ :Else ⋄ aP← Ptr0 a ⋄ :EndIf
                {}RAW.Xor ⍙ptr aP (Ptr1 b)
            :EndHold
            mpz← ⎕THIS
        ∇
        
    ⍝ {c}← c.Com   →  c← ¬c  (bitwise NOT in two's complement, i.e. ¯1-c).  Niladic, in place; shy alias to c.
        ∇ {mpz}← Com ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            {}RAW.Com ⍙ptr ⍙ptr
            mpz← ⎕THIS
        ∇
    ⍝ n← c.PopCount  — Number of 1 bits (visible; c unchanged). A negative number has infinitely many: returns UL_MAX then.
        ∇ n← PopCount ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            n← RAW.PopCount ⍙ptr
        ∇
    ⍝ n← {a} c.HamDist b  — Hamming distance (visible; c unchanged): the number of bit positions in which a and b differ.
    ⍝   If one is negative and the other not, there are infinitely many: returns UL_MAX.
        ∇ n← {a} HamDist b ; aP; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            :Hold statHold
                :If 900⌶⍬ ⋄ aP← ⍙ptr ⋄ :Else ⋄ aP← Ptr0 a ⋄ :EndIf
                n← RAW.HamDist aP (Ptr1 b)
            :EndHold
        ∇
        
    ⍝ Single-bit methods. Bit indexes honour the caller's ⎕IO (as does the Bit property).
    ⍝ A bad index (below ⎕IO, or above UL_MAX) signals badBitIxÊ.
    ⍝
    ⍝ bit← {a} c.TestBit ix  — Retrieve a bit at index <ix> (visible).  Read-only, so any a is OK.
        ∇ bit← {a} TestBit ix ; aP; ∆io; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            ∆io← (⊃⎕RSI).⎕IO
            ix← ∆io-⍨ ToInt ix                                 ⍝ now 0-origin
            :If (ix<0)∨(ix>UL_MAX) ⋄ ⎕SIGNAL badBitIxÊ ⋄ :EndIf 
            :Hold statHold
                :If 900⌶⍬ ⋄ aP← ⍙ptr ⋄ :Else ⋄ aP← Ptr0 a ⋄ :EndIf
                bit← RAW.TstBit aP ix
            :EndHold
        ∇
    ⍝ The three methods below CHANGE a bit, so they act on the receiver only (no left argument):
    ⍝ to change a bit of another gmpz, call the method on that object.
    ⍝
    ⍝ {c}← c.SetBit ix [val←1]  — Sets a bit of c at index <ix> to val (default 1; 0 clears it).
    ⍝ Returns c itself (shy alias, chainable: c.Copy.SetBit 5).
    ⍝ Takes the function of RAW.SetBit and RAW.ClrBit.
        ∇ {mpz}← SetBit ix_val ; ix; ∆io; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            ∆io← (⊃⎕RSI).⎕IO
            ix val← 2↑ ix_val, 1
            ix← ∆io-⍨ ToInt ix                                 ⍝ now 0-origin
            val← ToInt val
            :If (ix<0)∨(ix>UL_MAX) ⋄ ⎕SIGNAL badBitIxÊ  
            :ElseIf ~val∊0 1 ⋄  ⎕SIGNAL badBitValÊ 
            :EndIf 
            :If val
                {}RAW.SetBit ⍙ptr ix
            :Else
                {}RAW.ClrBit ⍙ptr ix
            :EndIf
            mpz← ⎕THIS 
        ∇
    ⍝ {c}← c.Flip ix  - Complement bit ix of c (using RAW.ComBit). Returns c (shy alias).
        ∇ {mpz}← Flip ix ; ∆io; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            ∆io← (⊃⎕RSI).⎕IO
            ix← ∆io-⍨ ToInt ix
            :If (ix<0)∨(ix>UL_MAX) ⋄ ⎕SIGNAL badBitIxÊ ⋄ :EndIf 
            {}RAW.ComBit ⍙ptr ix                               ⍝  To test the bit, use  bit← RAW.TstBit ⍙ptr ix
            mpz← ⎕THIS 
        ∇
    ⍝ FlipTest: bit← c.FlipTest ix  - Complement bit ix of c (using RAW.ComBit).
    ⍝ Returns the NEW value of the bit (visible).
        ∇  val← FlipTest ix ; ∆io; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            ∆io← (⊃⎕RSI).⎕IO
            ix← ∆io-⍨ ToInt ix
            :If (ix<0)∨(ix>UL_MAX) ⋄ ⎕SIGNAL badBitIxÊ ⋄ :EndIf  
            {}RAW.ComBit ⍙ptr ix   
            val← RAW.TstBit ⍙ptr ix
        ∇
        
    ⍝ pos← {a} c.Scan (start bit)  — visible result.  See c.Iota.
    ⍝ ∘ Index of the first bit equal to <bit> (0 or 1) at or above index <start>,
    ⍝   counted in the caller's ⎕IO.
    ⍝ ∘ If there is no such bit, returns mpz.UL_MAX (the largest unsigned long)  — NOT adjusted for ⎕IO.
    ⍝   This is only possible when looking for a 1 in a non-negative number, or a 0 in a negative one.
        ∇ p← {a} Scan (p0 bit) ; aP; ∆io; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            ∆io← (⊃⎕RSI).⎕IO
            p0← ∆io-⍨ ToInt p0
            :If (p0<0)∨(p0>UL_MAX) ⋄  ⎕SIGNAL badBitIxÊ ⋄ :EndIf 
            :Hold statHold
                :If 900⌶⍬ ⋄ aP← ⍙ptr ⋄ :Else ⋄ aP← Ptr0 a ⋄ :EndIf
                p← ⍙Scan aP p0 bit
            :EndHold
            :If p≠ UL_MAX ⋄ p+← ∆io ⋄ :EndIf
        ∇
    ⍝ pos← {a} c.Iota bit  — As Scan, searching from the first (⎕IO-th) bit (visible). Same not-found result.
        ∇ p← {a} Iota bit ; aP; ∆io; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            ∆io← (⊃⎕RSI).⎕IO
            :Hold statHold
                :If 900⌶⍬ ⋄ aP← ⍙ptr ⋄ :Else ⋄ aP← Ptr0 a ⋄ :EndIf
                p← ⍙Scan aP 0 bit
            :EndHold
            :If p≠ UL_MAX ⋄ p+← ∆io ⋄ :EndIf
        ∇
    ⍝ ⍙Scan (aP p0 bit): private. 0-origin start; returns 0-origin position (or UL_MAX).
        ∇ p← ⍙Scan (aP p0 bit)
            :Select ToInt bit
              :Case 1 ⋄ p← RAW.Scan1 aP p0
              :Case 0 ⋄ p← RAW.Scan0 aP p0
            :Else ⋄ ⎕SIGNAL badBitValÊ
            :EndSelect
        ∇
    ⍝:EndSection Bit Logic
    
⍝ ───────────────────────────────────────────────────────────────────────────────
    ⍝:Section Bit and Bits properties
    ⍝ ───────────────────────────────────────────────────────────────────────────────
    ⍝ Bit:   a.Bit[5], a.Bit[1 2 3]
    ⍝        a.Bit[1 2 3]← 1 0 1,  a.Bit[1 2 3]← 0
    ⍝  Invalid:  a.Bit[] or a.Bit.  Use a.Bits
    ⍝  Allow user to set and test/clear one or more bits
    ⍝      a.Bit[5],  a.Bit[5]← 1
    ⍝  Bit indexes start with low order bits:
    ⍝  -- Using positive numbers: bit ⎕IO is the lowest order bit, ⎕IO+1 the next lowest, etc.
    ⍝     Caller's ⎕IO is honored.
    ⍝  -- Using negative numbers: bit ¯1 is the highest order bit (the sign).
    ⍝     Caller's ⎕IO is ignored.
    ⍝  Bit will set or get ANY bit(s) in any order in the index space of mpz numbers.
    ⍝  Note the property Bits (below) can be used to get or set ALL bits in an object at once EFFICIENTLY.
    ⍝  a.Bits ≡ ⌽a.Bit[⍳a.BitLen]
        :Property Keyed Bit
          :Access Public Instance
            ∇ vals← get arg ; ixs; ∆io; len; ⎕TRAP
                ⎕TRAP← ∆TRAP
                ∆io← (⊃⎕RSI).⎕IO
                ixs← ⊃arg.Indexers 
                :If 0= ≢ixs                                    ⍝ No indices? Return empty
                    vals← ⍬  
                :Else 
                    len← ∆BitLenMin 
                    ixs← ∆io len MapBitIndices ixs             ⍝ Handle ⎕IO and neg indices
                    vals← (⍴ixs)⍴ ⍙ptr BitGet¨ ixs 
                :EndIf 
            ∇
            
            ∇ set arg ; vals; ixs; ∆io; b; len; last; BS; ⎕TRAP
                ⎕TRAP← ∆TRAP
                ∆io← (⊃⎕RSI).⎕IO
                ixs← ⊃arg.Indexers
                vals← arg.NewValue
                last← (len← ∆BitLenMin)- ~∆io 
                BS← last BitSet                                ⍝ Set bits one at a time
                :If 0≠ ≢ixs                                    ⍝ No indices? Do nothing
                    ixs← ∆io len MapBitIndices ixs             ⍝ Handle ⎕IO and neg indices
                    {}vals BS¨ ixs                             ⍝ If vals is is a scalar, it is used for all...
                :EndIf 
            ∇
        :EndProperty
        ⍝:Section Bit Property Helpers 
                MapBitIndices← { (∆io len) ixs← ⍺ ⍵ 
                ((ixs>0)/ixs)-← ∆io                            ⍝ Add index origin to pos indices
              ~∨/ ixs<0: ixs⊣ ⎕SIGNAL badBitIxÊ/⍨ ixs>UL_MAX  
                ((ixs<0)/ixs)+← len                            ⍝ Negative indices
              ∨/ (ixs<0)∨ ixs> UL_MAX: ⎕SIGNAL badBitIxÊ       ⍝ adjusted indices out of range? Bye.
                ixs                
            }
            BitGet← { RAW.TstBit ⍺ ⍵}
            BitSet← {                                          ⍝ Shy 
              ⍵= ⍺⍺: _← SetSignBit ⍙ptr ⍺⍺ ⍺ 
              1= ⍺:  _← RAW.SetBit ⍙ptr ⍵ 
              0= ⍺:  _← RAW.ClrBit ⍙ptr ⍵ 
                ⎕SIGNAL badBitValÊ 
            }
            ∇ r← SetSignBit  (ptr ix val)                         
            ⍝ ix: Must be the index of the sign bit or all bets are off!
                r← val 
                :If val= RAW.TstBit ptr ix                     ⍝ Do nothing if the sign bit isn't changing.
                    :Return                                        
                :EndIf 
                :Hold statHold 
                    tPtr← Ptr0 0                               ⍝ Get a pre-allocated  object's ptr.
                    _← RAW.SetBit tPtr ix                      ⍝ Sets tPtr to 2^ix   
                    :If val= 0 
                        RAW.Add ptr ptr tPtr
                    :Else 
                        RAW.Sub ptr ptr tPtr
                    :EndIf 
                :EndHold 
            ∇ 
        ⍝:EndSection Bit Property Helpers 
        
    ⍝ Bits:  bool← a.Bits ,   a.Bits← bool
    ⍝   Get or set the entire object as a boolean vector in two's complement form, sign bit first
    ⍝   (a.Bits is ≢=a.BitLen long). Equivalent to a.Bit[⌽⍳a.BitLen] but much faster.
    ⍝   Setting: the leading bit is the sign (¯1 is  a.Bits← 1;  5 is  a.Bits← 0 1 0 1).
        :Property Simple Bits
          :Access Public Instance
            ∇ bitsOut← Get ; ⎕TRAP
                ⎕TRAP← ∆TRAP
                bitsOut← ExportBits 0                          ⍝ width=0: choose minimum width
            ∇
            ∇ Set args ; bitsIn; ⎕TRAP
                ⎕TRAP← ∆TRAP
                :If 0≠ args.⎕NC 'Indexers' ⋄ ⎕SIGNAL propSetÊ ⋄ :EndIf ⍝ Trap attempts to do ⍺.Bits[i]← val
                ImportBits bitsIn← args.NewValue
            ∇
        :EndProperty
        
    ⍝ ⍙TwosComp ⍵: private. Negate a vector of unsigned 64-bit limbs (least significant first) in two's
    ⍝ complement: invert every limb, then add 1 with the carry rippling through the limbs.
    ⍝ It is its own inverse, so it both makes and undoes a two's complement form.
        ⍙TwosComp← { ⎕FR← 645                                  ⍝ We're handling 32-bit items at full hardware speed
            carryIn← 1, ¯1↓ ∧\UI32_MAX= inv← UI32_MAX - ⍵ 
            TWO32| inv + carryIn
        }
        
    ⍝ bits← {order} c.ExportBits width  (visible result)
    ⍝   Retrieves all of a as an APL bit vector (this is what the Bits property does).
    ⍝   bits:  MSB-first boolean vector of two's complement bits, <width> long.
    ⍝   width: desired bit-width, ≥ BitLen to hold the value (0: choose the minimum bit length).
    ⍝          A wider width sign-extends.
    ⍝   order: 1 (MSW= top bit) first, ¯1 (LSW=last bit) FIrst.
    ⍝          Default: ¯1
        ∇ bits← ExportBits width
              ; sgn; nlimbs; limbs; count; reqL; finalL; ⎕TRAP
          :Access Public Instance
            ⎕TRAP← ∆TRAP
            :If width=0   
                width← ∆BitLenMin
            :EndIf
            sgn← PSignum ⍙ptr
            :If sgn=0                                          ⍝ zero? No more work to do.
                bits← width⍴ 0                           
            :Else 
                nlimbs← 2× RAW.Size ⍙ptr                       ⍝   order:      1=MSW   0=native
            ⍝                 mpz_export ( *rop,  *countp,  order, size,  endian, nails,  op)
            ⍝                 Meaning      dest    none      MSW    bytes  native  ---    mpz_obj
                (limbs count)← RAW.ExportU4 nlimbs  0         ¯1      4       0      0       ⍙ptr
                reqL← ⌈width ÷ 32                              ⍝ 32 bits per limb
                finalL← ⍙TwosComp⍣(sgn<0)⊢ reqL↑ count↑ limbs
                bits← (-width)↑ ,⍉(32⍴2)⊤ ⌽finalL
            :EndIf 
        ∇    
    ⍝ {c}← c.ImportBits bits  — Set c from an APL bit vector (what c.Bits← bits does); returns c (shy alias).
    ⍝   bits: MSB-first two's complement; the leading bit is the sign. An empty vector sets 0.
    ⍝   Errors: badBitsÊ if bits contains anything but 0 and 1.
        ∇ {mpz}← ImportBits bits
              ; isNeg; padded; magWords; ⎕TRAP
          :Access Public Instance
            ⎕TRAP← ∆TRAP
            mpz← ⎕THIS
            :If 0 = ≢bits
                {}RAW.SetI ⍙ptr 0 ⋄ :Return
            :EndIf
            :If 11= ⎕DR bits                                   ⍝ Bit vector?
            :Orif (∧/ bits∊ 0 1)∧ (1=≢bits )                   ⍝ Single bit?
                bits← ,bits
                isNeg← ⊃bits                                   ⍝ MSB is the two's complement sign bit
            ⍝ Sign-extend on the left to a multiple of 64 bits
                padded← ( isNeg⍴⍨ 32| -≢bits ), bits
                magWords← ⍙TwosComp⍣isNeg⊣ ⌽2⊥ ⍉(32÷⍨ ≢padded) 32⍴ padded
                {}RAW.ImportU4 ⍙ptr (≢magWords) ¯1 4 0 0 magWords
                :If isNeg ⋄ {}RAW.Neg ⍙ptr ⍙ptr ⋄ :EndIf
            :Else 
                ⎕SIGNAL badBitsÊ  
            :EndIf 
        ∇ 
    ⍝:EndSection Bit and Bits properties
    
    ⍝:Section Freeze (serialise) and Thaw (deserialise) Limbs Quickly without any APL-encoding
        
    ⍝ We avoid the term de/serialise to avoid Br vs Am spelling and because it's loooong.
    ⍝ frozen← c.Thaw — Fast binary serialization:  safe across )SAVE/)LOAD.
    ⍝    Returns a "frozen" object:
    ⍝      (sgn_ne@IS)(tokens@IV),
    ⍝          where IS is an int scalar, IV an int vector, where I includes booleans.
    ⍝      sgn_ne← (sgn×nE)
    ⍝          which contains the gmpz number's sign (sgn) and  expected # of tokens (nE) =
    ⍝          the # of tokens isn't essential, but provides a check when Thaw-ing.
    ⍝          We use the expected # and zero out the possible extra token to avoid an
    ⍝          extra copy of the tokens (1↓tokens).
    ⍝          They can be different because when the last limb is split into two tokens,
    ⍝          GMP's export will omit the last token, if it's 0. Since it's not copied in,
    ⍝          APL's buffer may contain garbage for that token. We return it to 0.
    ⍝          The performance is slightly faster and the extra word, well, inconsequential.
    ⍝      tokens
    ⍝          the object as I4 tokens, each a half of a gmpz limb.
    ⍝ Note: Freeze and Thaw are not atomic. Use locking (:HOLD) where required...
    ⍝
        ∇ frozen← Freeze ; sgn; nA; nE; tokens; ⎕TRAP
          :Access Public Instance
            ⎕TRAP← ∆TRAP
            :If 0= sgn← PSignum ⍙ptr
                frozen← 0 ⍬
            :Else
            ⍝ nE, nA (expected vs actual num of tokens)
                nE← 2× RAW.Size ⍙ptr                           ⍝ nE: expected.    
                (tokens nA)← RAW.ExportI4 nE 0 ¯1 4 0 0 ⍙ptr   ⍝ nA: actual # (nA∊ nE-0 ¯1) 
                :If nA< nE ⋄ tokens[nA]← 0 ⋄ :EndIf
                frozen← (sgn× nE) tokens     
            :EndIf
        ∇
        ∇ {mpz}← Thaw frozen ; nA; snE; tokens; ⎕TRAP
          :Access Public Instance
            ⎕TRAP← ∆TRAP
            mpz← ⎕THIS
            :If 2≠ ≢frozen ⋄ :Orif ¯2≠ ≡frozen                 ⍝ frozen of the form (NS NV)
                ⎕SIGNAL frozLenÊ
            :EndIf
            snE tokens← frozen ⋄ nA← ≢tokens                   ⍝ snE is sign and expected num of tokens
            :If nA≠ |snE ⋄ ⎕SIGNAL frozLenÊ 
            :ElseIf ~(80|⎕DR tokens)∊ 3 11 ⋄  ⎕SIGNAL frozDRÊ  ⍝ tokens are integer or boolean
            :EndIf
            :If 0≠ nA
                {}RAW.ImportI4 ⍙ptr nA ¯1 4 0 0 tokens
                :If snE< 0 ⋄ {}RAW.Neg ⍙ptr ⍙ptr ⋄ :EndIf
            :Else
                {}RAW.SetI ⍙ptr 0
            :EndIf
        ∇
    ⍝:EndSection Freeze (serialise) and Thaw (deserialise) Limbs Quickly without any APL-encoding
    
⍝ ───────────────────────────────────────────────────────────────────────────────
    ⍝:Section Import and Export Unicode via UTF-8 encoding
    ⍝ ───────────────────────────────────────────────────────────────────────────────
    ⍝ {c}← c.ImportUnicode s  — import char vector s (or ⎕UCS s) into c from APL via UTF-8; returns c (shy alias).
        ∇ {this}← ImportUnicode cvOrnv ; isNum; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            isNum← 3= 80|⎕DR cvOrnv 
        ⍝  We can import APL unicode char vectors or integers
            this← 16 Set UC2HStr ⎕UCS⍣isNum⊢ cvOrnv 
        ∇
    ⍝ s← c.ExportUnicode  — c as a char vector via UTF-8 (visible result).
        ∇  str← ExportUnicode; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
        ⍝  We export only APL UTF-8 unicode strings
            str← 0 UC2HStr GetInBase 16  
        ∇
        ⍙Utf← 'UTF-8'∘⎕UCS
        ⍙hexC← ⎕D,'abcdef'  
        UC2HStr← {
            ⎕IO← 0 ⋄ ⍺← 1  
          ⍺=1: ,⍙hexC⌷⍨ ⊂⍉16 16⊤⍙Utf ⍵                         ⍝ Encode (APL) unicode to hex str
            ⍙Utf 16⊥⍙hexC⍳⍉t⍴⍨2,⍨2÷⍨≢t← ⎕C ⍵~' '               ⍝ Decode from hex str to UTF-8 to unicode  
        }
    ⍝ ───────────────────────────────────────────────────────────────────────────────
    ⍝:EndSection Import and Export Unicode (UTF-8)
⍝ ───────────────────────────────────────────────────────────────────────────────
    
⍝ ───────────────────────────────────────────────────────────────────────────────
    ⍝:Section Comparison Functions: Cmp, Lt, Le, Eq, Ne, Ge, Gt
    ⍝ ───────────────────────────────────────────────────────────────────────────────
    ⍝  rc← {a} c.Cmp b  — three-way compare:  rc← × (a - b)  →  ¯1, 0 or 1 (visible; c unchanged)
    ⍝  Monadic use compares c with b.  Dyadic use compares a with b.
    ⍝  If b is an APL integer fitting in a signed 64-bit integer, the faster
    ⍝  signed-int compare is used; otherwise the mpz compare is used.
    ⍝  The wrappers below return 0/1 and take the same arguments:
    ⍝     Lt (<)   Le (≤)   Eq (=)   Ge (≥)   Gt (>)  Ne (≠)
    ⍝ Note that the GMP comparisons don't guarantee the returned results are ¯1 0 1, only that the signs are correct.
    ⍝ Hence the use of signum (×).
    ⍝  Trap rule (see header): Cmp and each wrapper are public entry points,
    ⍝  so each sets ⎕TRAP←∆TRAP on entry.
        ∇ rc← {a} Cmp b ; aP; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            :Hold statHold
                :If 900⌶⍬ ⋄ aP← ⍙ptr ⋄ :Else ⋄ aP← Ptr0 a ⋄ :EndIf
                :If IsInt b ⋄ :Andif ( NEG_IL_MAX≤ b ) ∧  b≤ IL_MAX
                    rc← ×RAW.CmpI aP b
                :Else
                    rc← ×RAW.Cmp aP (Ptr1 b)
                :EndIf
            :EndHold
        ∇
    ⍝  rc← {a} c.Lt b  →  a<b (visible 0/1)
        ∇ rc← {a} Lt b ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            :If 900⌶⍬ ⋄ a← ⎕THIS ⋄ :EndIf
            rc← (a Cmp b) < 0    
        ∇
    ⍝  rc← {a} c.Le b  →  a≤b (visible 0/1)
        ∇ rc← {a} Le b ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            :If 900⌶⍬ ⋄ a← ⎕THIS ⋄ :EndIf
            rc← (a Cmp b) ≤ 0
        ∇
    ⍝  rc← {a} c.Eq b  →  a=b (visible 0/1)
        ∇ rc← {a} Eq b ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            :If 900⌶⍬ ⋄ a← ⎕THIS ⋄ :EndIf
            rc← (a Cmp b) = 0
        ∇
    ⍝  rc← {a} c.Ne b  →  a≠b (visible 0/1)
        ∇ rc← {a} Ne b ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            :If 900⌶⍬ ⋄ a← ⎕THIS ⋄ :EndIf
            rc← (a Cmp b) ≠ 0
        ∇
    ⍝  rc← {a} c.Ge b  →  a≥b (visible 0/1)
        ∇ rc← {a} Ge b ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            :If 900⌶⍬ ⋄ a← ⎕THIS ⋄ :EndIf
            rc← (a Cmp b) ≥ 0
        ∇
    ⍝  rc← {a} c.Gt b  →  a>b (visible 0/1)
        ∇ rc← {a} Gt b ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            :If 900⌶⍬ ⋄ a← ⎕THIS ⋄ :EndIf
            rc← (a Cmp b) > 0
        ∇
    ⍝:EndSection Comparison Functions
    
⍝ ───────────────────────────────────────────────────────────────────────────────
    ⍝:Section Random: Rand, RandB, RandSeed
    ⍝ ───────────────────────────────────────────────────────────────────────────────
    ⍝ Unless RandSeed is called, the random # is seeded from Dyalog APL with a random integer.
    ⍝ Each function passes a GMP randstate state variable, which is allocated on first use of Rand or RandB or RandSeed.
    ⍝ A default random state exists for all objects: reseeding anywhere affects every later Rand and RandB,
    ⍝ unless you allocate, initialise and pass your own.
    ⍝ See also RandSeed below.
        
    ⍝ {c}← {rso} c.Rand b  →  c← a random # r in range: ⎕IO ≤ r < ⎕IO+b  (shy alias to c).  Sensitive to the caller's ⎕IO.
    ⍝   b: a valid mpz, integer, or integer string.
    ⍝ An alias to c is returned (shy).
    ⍝ Very fast.  Errors: randÊ if b ≤ 0 (GMP urandomm aborts on a non-positive bound).
        ∇ {mpz}← {rso} Rand b ; bP; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            :If 900⌶0 
                :If ⎕NULL≡rsShared ⋄ rsShared← ⍙NewRandState ⋄ :EndIf
                rso← rsShared 
            :EndIf 
            :Hold rso.hold statHold 
                bP← Ptr0 b
                :If  0≥ PSignum bP ⋄ ⎕SIGNAL randÊ ⋄ :EndIf 
                {}RAW.URandomM ⍙ptr rso.ptr bP
            :EndHold
            :If (⊃⎕RSI).⎕IO
                {}RAW.AddU ⍙ptr ⍙ptr 1
            :EndIf
            mpz← ⎕THIS
        ∇
    ⍝ {c}← {rso} c.RandB nbits  →  c← a random number r in range: ⎕IO ≤ r < ⎕IO+2*nbits  (shy alias to c).  Sensitive to ⎕IO.
    ⍝   nbits: number of bits of binary range (integer, integer string or gmpz).
    ⍝ An alias to c is returned (shy).
    ⍝ Errors: randÊ if nbits < 0 (GMP urandomb aborts on a negative bit count).
        ∇ {mpz}← {rso} RandB nbits ; ⎕TRAP
          :Access Public
            ⎕TRAP← ∆TRAP
            :If 900⌶0 
                :If ⎕NULL≡rsShared ⋄ rsShared← ⍙NewRandState ⋄ :EndIf
                rso← rsShared 
            :EndIf 
            :Hold rso.hold 
                nbits← ToInt nbits
                :If (nbits<0) ∨ (nbits>UL_MAX)
                    ⎕SIGNAL randÊ 
                :EndIf 
                {}RAW.URandomB ⍙ptr rso.ptr nbits
            :EndHold 
            :If (⊃⎕RSI).⎕IO
                {}RAW.AddU ⍙ptr ⍙ptr 1
            :EndIf
            mpz← ⎕THIS
        ∇     
        
    ⍝   {rso}← gmpz.RSNew seedU8  — NEW random-state object (shy result, not an alias)
    ⍝  Create a new random state object and initialise its random # to seedU8,
    ⍝  where seedU8 is as defined for RandSeed (below).
    ⍝
    ⍝  You may now pass it as the left argument of:
    ⍝      ⍵.Rand, ⍵.RandB, and gmpz.RandSeed.
    ⍝
        ∇ {rso}← RSNew seedU8 ; ⎕TRAP
          :Access Public Shared 
            ⎕TRAP← ∆TRAP
            rso← ⍙NewRandState 
            rso RandSeed (ToInt seedU8) 
        ∇ 
        
        ∇ rso← ⍙NewRandState ; ⎕TRAP
          :Access Private Shared
            ⎕TRAP← ∆TRAP
            rso← ⎕NEW randState
        ∇
        
    ⍝ {old}← {rso} gmpz.RandSeed seedU8  — old is the previous seed as a string (shy).
    ⍝ seedU8 is a UL integer greater than 0.
    ⍝ To seed with a random APL integer (using system entropy), use RandSeed 0 (zero).
    ⍝ Returns the old seed in string form (shy).
    ⍝
    ⍝
    ⍝ At initialisation, the random seed is ?UL_MAX (with ⎕FR=1287), i.e. seeded from
    ⍝ a random APL integer, based on system entropy (⎕RL using RNG2).
    ⍝ If you want predictable sequences (out of a larger range), reset it using RandSeed.
        ∇ {old}← {rso} RandSeed seedU8 ; ⎕TRAP
          :Access Public Shared
            ⎕TRAP← ∆TRAP
            :If 900⌶0 
                :If ⎕NULL≡rsShared ⋄ rsShared← ⍙NewRandState ⋄ :EndIf
                rso← rsShared    
            :EndIf
            :Hold rso.hold 
                seedU8← ToInt seedU8
                :If ~IsUI seedU8 ⋄  ⎕SIGNAL randSeedÊ ⋄ :EndIf 
                :If seedU8= 0 ⋄ seedU8← 1+ ?WIN⊃(¯2+2*63) (¯1+2*32) ⋄ :EndIf ⍝ 1 to UL_MAX.
                {}RAW.RandSeedU rso.ptr seedU8                 
                old← ⍕⊃rso.seeds
                rso.seeds← 2↑ seedU8, rso.seeds
            :EndHold 
        ∇
        
    ⍝ cur← RSGet returns the current seed.
        ∇ cur← RSGet; rso; ⎕TRAP
          :Access Public Shared
            ⎕TRAP← ∆TRAP
            :If 900⌶0 
                :If ⎕NULL≡rsShared ⋄ rsShared← ⍙NewRandState ⋄ :EndIf
                rso← rsShared    
            :EndIf
            cur← ⊃rsShared.seeds 
        ∇
    ⍝:EndSection Random
    
    ⍝:Section Miscellany
        
    ⍝ attr← Attr
    ⍝  Return a set of attributes about an mpz
    ⍝  [0] limbs:    How many limbs (integers) used?
    ⍝  [1] signum:   Signum ¯1, 0, 1
    ⍝  [2] strLen:   String length in base 10
    ⍝  [3] bitLen:   Minimum bits needed
    ⍝  [4] intOk:    Does it fit in an int?
    ⍝  [5] dfIntOk:  Does it fit in a decimal float as an integer
        ∇  attr← Attr
          :Access Public
            attr← (
                RAW.Size ⍙ptr     ⋄ PSignum ⍙ptr 
                ⍙StrLenInBase 10  ⋄ ∆BitLenMin 
                RAW.IntFits ⍙ptr  ⋄ ⊃⍙TryDF
            ) 
        ∇
        
    ⍝:EndSection Miscellany 
    
⍝ ───────────────────────────────────────────────────────────────────────────────
⍝  Initialise the scratch objects. This MUST come after the type helpers and Set (⎕NEW gmpz uses them),
⍝  and before any method is used.
⍝ ───────────────────────────────────────────────────────────────────────────────
    InitStatics 3
    
    
⍝ ───────────────────────────────────────────────────────────────────────────────
⍝  ∆Z — a primitive-style wrapper (operator) around the gmpz methods
⍝  ∆ZX- a similar operator as ∆Z, but the user passes a gmpz obj c to avoid reallocations.
⍝       ∆ZX (reused destination) runs at a mean of 1.61× the equivalent method call
⍝       (median 1.38×, geomean 1.53×) across the 54 benchmark cases; ∆Z (fresh result)
⍝       at a mean of 6.91× (median 6.38×, geomean 5.21×). See Readme §7A/Appendix B.
⍝       Except for the added gmpz object, the syntax is IDENTICAL.
⍝
⍝    res← [a] (fn ∆Z) b            res← [a] (fn ∆Z c) b
⍝
⍝    fn  A single APL primitive (or ∘ composition) naming the operation.
⍝        The arguments a and b may be gmpz objects, APL integers, or strings.
⍝        They are never modified: the work is done in a fresh gmpz `c`,
⍝        which is returned (except where noted).
⍝        For greater efficiency, you can always use the gmpz calls above.
⍝
⍝    Dyadic
⍝                Mathy
⍝                  a +∆Z b    a + b                 a -∆Z b    a - b
⍝                  a ×∆Z b    a × b                 a ÷∆Z b    floored a÷b
⍝                  a ∨∆Z b    gcd                   a ∧∆Z b    lcm
⍝                  a |∆Z b    a|b  as in APL        a ⌽∆Z b    shift b by a bits
⍝                  a !∆Z b    a!b: b choose a, as APL's  3!5  is 10
⍝                  a ⌈∆Z b    larger of a and b    a ⌊∆Z b    smaller of a and b
⍝                  a *∆Z b    a*b  (b may be ÷n for an n-th root)
⍝                  a *∘|∆Z b  (a ** exp) | mod, where (exp mod)←b  (PowM)
⍝                  a ×∘|∆Z b  (a × b1) | mod, where (b1 mod)←b  (MulM)
⍝                  m |∘*∆Z (a b)  (a ** b) | m  (PowM, modulus on the left)
⍝                  m |∘×∆Z (a b)  (a × b) | m  (MulM, modulus on the left)
⍝                  a +∘×∆Z (b1 b2)  a + b1×b2  (AddMul on a fresh copy of a)
⍝                  a -∘×∆Z (b1 b2)  a - b1×b2  (SubMul on a fresh copy of a)
⍝                  a ○∆Z b    a=1: next prime after b;  a=¯1: previous prime;  a=0: ProbabPrime b (0/1/2)
⍝                  a ÷∘|∆Z b  (a÷b) and (b|a), as a 2-element vector of NEW gmpz's
⍝                Manipulation of bits
⍝                  a ⍳∆Z b    a⍳i, where i∊ 0 1 (first bit of that value; UL_MAX if none)
⍝                  a ⌷∆Z b    b.Bit[a] (bit a of b)
⍝                Export, Import, Length in base
⍝                  a ⊥∆Z b    "Decode to gmpz": string b in base a => a NEW gmpz
⍝                  a ⊤∆Z b    "Encode to string": b (any type) => APL STRING in base a (also a ⍕∆Z b)
⍝                  a ⍕∆Z b    Format b as an APL STRING in base a (synonym for a ⊤∆Z b)
⍝                  a ≢∆Z b    length of the string of b in base a (StrLenInBase)
⍝                Comparisons (return an APL 0/1, not an object):
⍝                  a <∆Z b    a ≤∆Z b    a =∆Z b
⍝                  a >∆Z b    a ≥∆Z b    a ≠∆Z b
⍝    Monadic
⍝                Mathy
⍝                  -∆Z b   negate
⍝                  |∆Z b   absolute value
⍝                  ?∆Z b   random in [0,b) for b>0, or in [0,2*-b) for b<0 (RandB). If b=0, returns the seed.
⍝                  !∆Z b   factorial. Don't make b too big, else your workspace will kaboom.
⍝                  ×∆Z b   sign, ¯1 0 1 (returns an APL integer, not an object)
⍝                  <∆Z b   b-1  (decrement)
⍝                  >∆Z b   b+1  (increment)
⍝                Bits
⍝                  ~∆Z b   bitwise NOT of b  (¯1-b)
⍝                  ⌷∆Z b   b as a two's complement bit vector (b.Bits). See 2⊤∆Z b as well.
⍝                Export (to APL), Import (to gmpz), Serialization, Length in base 10
⍝                  ⍎∆Z b   b as an APL integer (IntDF; errors if it does not fit)
⍝                  ⎕VFI ∆Z b   (ok int) like b.VFI: (1 int) if it fits, else (0 0)
⍝                  ⊥∆Z b   "Decode to gmpz": b (base 10) => a NEW gmpz
⍝                  ⊤∆Z b   "Encode to string": b => APL string in base 10 (also ⍕∆Z b)
⍝                  ⍕∆Z b   Format b as an APL string in base 10 (synonym for ⊤∆Z b)
⍝                  ≢∆Z b   length of b as a decimal string (StrLen; an APL integer)
⍝                  ○∆Z b   ProbabPrime b with default reps (24): 2/1/0 (an APL integer)
⍝                  ⎕UCS ∆Z b  b a gmpz → Unicode string;  b a char/int vector → new gmpz
⍝                  ⎕OR ∆Z b   b a gmpz → frozen array (b.Freeze);  b a frozen array → new gmpz (Thaw)
⍝    Result        The new gmpz (use ⌷res for its string form) unless the
⍝                  operation is a comparison or one of ×  ≢  ⍎  ⎕VFI  ⌷  ⊤  ⍕ monadic and
⍝                  ⍳  ⌷  ⊤  ⍕  ≢ dyadic, which return a plain value.
⍝    Errors        unknownÊ for an unsupported glyph; the underlying method's
⍝                  error (divZÊ, powÊ, …) is passed through.
⍝    Notes         ⎕ML is localised and set to 1 inside ∆Z, and its own DmxSig and unknownÊ are defined,
⍝                    so that it still works when copied out of the class. ⎕IO is the caller's.
⍝                  Every result is a fresh object.
⍝                  The line after the ∇ (the ##.⎕FX …) makes a copy in ## in
⍝                    which the name `gmpz` is replaced by the class's full name,
⍝                    so `∆Z` can be used from any namespace.
⍝ ───────────────────────────────────────────────────────────────────────────────
⍝  Template version. Template elements are _c_ etc of the form  _c_ or _c_xxx_
    ⍙Z_Trap← (
        0 'E' '⎕SIGNAL⊂⎕DMX.(''EN'' EN ⋄ ''Message'' Message)'
        1000 'E' '⎕SIGNAL⊂(''EN'' 900)(''Message'' ''GMPZ INTERRUPTED'')'
    )
  :Field Public Shared ∆Z_Trap← ⍙Z_Trap 
    ∇ res← {a}(fn _∆Z_ _c_)b
          ; b1; b2; c; i; m; nm; sgn; IsMpz; ⎕ML; ⎕TRAP
        ⎕ML← 1
        ⎕TRAP← gmpz.∆Z_Trap 
        IsMpz← { (326= ⎕DR ⍵) ∧ 1= ≢⍵} 
        nm← ⊃⍣(1=≢nm)⊢ nm← ∊⎕NR'fn'
        :If 900⌶⍬                                              ⍝ MONADIC
            :Select nm
              :Case '-'    ⋄ res← (_c_New_ b) .Neg              ⍝ gmpz.New 
              :Case '|'    ⋄ res← (_c_New_ b) .Abs
              :Case '?'
                res← { i sgn← ⍵ 
                  sgn=1: _c_New0_.Rand b  ⋄ sgn=0:  _c_New_ gmpz.RSGet
                  i=1:  _c_New0_.RandB -b ⋄ _c_New0_.RandB b.Neg 
                }{  
                  IsMpz b: 0 b.Signum ⋄ 0=⊃0⍴b: 1 (×b)
                    0 (b.Signum)⊣ b← _c_Coerce_b_ 
                } b
              :Case '×'    ⋄ res← _c_Coerce_b_ .Signum
              :Case '≢'    ⋄ res← _c_Coerce_b_ .StrLen
              :Case '⍎'    ⋄ res← _c_Coerce_b_ .IntDF
              :Case '⌷'    ⋄ res← _c_Coerce_b_ .Bits
              :Case '!'    ⋄ res← _c_New0_     .Fac b
              :Case '<'    ⋄ res← (_c_New_ b)  .Dec     
              :Case '>'    ⋄ res← (_c_New_ b)  .Inc
              :Case '~'    ⋄ res← (_c_New_ b)  .Com
              :Case '⊥'    ⋄ res← (_c_New_ b)
              :Caselist '⊤' '⍕' 
                ⋄ res← gmpz.Get b
              :Case '○'    ⋄ res← _c_Coerce_b_ .ProbabPrime 0
              :Case '⎕VFI' ⋄ res← _c_Coerce_b_ .VFI
              :Case '⎕AT'  ⋄ res← _c_Coerce_b_ .Attr 
              :Case '⎕UCS'
                :Select 80|⎕DR b
                  :Case 6 ⋄ res← b.ExportUnicode
                  :Caselist 0 3 ⋄ res← _c_New0_.ImportUnicode b
                :Else ⋄ ⎕SIGNAL 11
                :EndSelect
              :Case '⎕OR'
                :If IsMpz b ⋄ res← b.Freeze
                :Else ⋄  res← _c_New0_.Thaw b                  ⍝ Let Thaw handle any errors.
                :EndIf
            :Else ⋄ ⎕SIGNAL⊂('EN' 11)('Message' 'Unknown operand')
            :EndSelect
        :Else                                                  ⍝ DYADIC
            :Select nm
              :Case '⌷' ⋄ res← _c_Coerce_b_  .Bit[a]
              :Case '≢' ⋄ res← _c_Coerce_b_  .StrLenInBase a
              :Caselist '⊤' '⍕' ⋄ res← a gmpz .Get b
            :Else
                c← _c_New0_                
                :Select nm
                  :Case '+'    ⋄ res← a c .Add b
                  :Case '-'    ⋄ res← a c .Sub b
                  :Case '×'    ⋄ res← a c .Mul b
                  :Case '÷'    ⋄ res← a c .Div b
                  :Case '*'    ⋄ res← a c .Pow b
                  :Case '∨'    ⋄ res← a c .Gcd b
                  :Case '∧'    ⋄ res← a c .Lcm b
                  :Case '|'    ⋄ res← a c .Res b
                  :Case '<'    ⋄ res← a c .Lt b
                  :Case '≤'    ⋄ res← a c .Le b
                  :Case '='    ⋄ res← a c .Eq b
                  :Case '≠'    ⋄ res← a c .Ne b
                  :Case '≥'    ⋄ res← a c .Ge b
                  :Case '>'    ⋄ res← a c .Gt b
                  :Case '⌽'    ⋄ res← a c .Shift b
                  :Case '!'    ⋄ res← b c .Bin a
                  :Case '⌈'    ⋄ res← c .Set((a c.Ge b)⊃b a)
                  :Case '⌊'    ⋄ res← c .Set((a c.Le b)⊃b a)
                  :Case '⊥'    ⋄ res← a c .Set b
                  :Case '⍳'    ⋄ res← a c .Iota b
                  :Case '○'
                    :Select a
                      :Case  1  ⋄ res← c .NextPrime b
                      :Case ¯1  ⋄ res← c .PrevPrime b
                      :Case  0  ⋄ res← (c.Set b). ProbabPrime 0
                    :Else  ⋄ ⎕SIGNAL⊂('EN' 11)('Message' 'Unknown operand')
                    :EndSelect
                  :Case '+∘×'  ⋄ res← b1 (c.Set a) .AddMul b2 ⊣ (b1 b2)← b 
                  :Case '-∘×'  ⋄ res← b1 (c.Set a) .SubMul b2 ⊣ (b1 b2)← b
                  :Case '*∘|'  ⋄ res← a c .PowM b
                  :Case '×∘|'  ⋄ res← a c .MulM b
                  :Case '|∘*'  ⋄ res← a c .PowM b m ⊣ (m(a b))← a b
                  :Case '|∘×'  ⋄ res← a c .MulM b m ⊣ (m(a b))← a b
                  :Case '÷∘|'  ⋄ res← c,⊂  a c .DivRem b
                  :Case '⎕AT'  ⋄ res← _c_Coerce_b_ .Attr[a]
                :Else         
                    ⎕SIGNAL⊂('EN' 11)('Message' 'Unknown operand')
                :EndSelect
            :EndSelect
        :EndIf
    ∇
    
    ∇ ok← Load_∆Z_Ops ; mapIn; mapMon; mapDy; M2
    ⍝  For:  ∆Z     ∆ZX
        mapIn mapMon mapDy← ↓⍉↑ (
            ('_c_New_'          ⋄  'gmpz.New'         ⋄ 'c.Set '            )
            ('c\h*←\h*_c_New0_' ⋄  'c← gmpz.New0'     ⋄  ''                 )
            ('_c_New0_'         ⋄  'gmpz.New0'        ⋄ 'c'                 ) 
            ('_c_Coerce_b_'     ⋄  '(gmpz.Coerce b)'  ⋄ '(c gmpz.Coerce b)' )
            ('_c_'              ⋄  ''                 ⋄ 'c'                 )
            ('_∆Z_'             ⋄  '∆Z'               ⋄ '∆ZX'               )
        )
        M2← 'gmpz' ⎕R  (⍕⎕THIS )
        ok← ##.⎕FX M2 mapIn ⎕R mapMon ⊢⎕NR '_∆Z_'              ⍝ Be sure ∆Z refers to this gmpz
        ok,← ##.⎕FX M2 mapIn ⎕R mapDy  ⊢⎕NR '_∆Z_'
    ∇ 
    Load_∆Z_Ops 
    
⍝ ⎕← 'Created class ',(⍕⎕THIS),' and operator ',(⍕⎕THIS.##),'.∆Z'
    ⎕DF '[*GMPZ*]'
:EndClass                                                      ⍝ gmpz

