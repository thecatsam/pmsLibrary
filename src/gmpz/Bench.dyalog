:Namespace bench 
   
⍝ bench.Gmpz — benchmark standard gmpz methods vs ∆Z calls, vector lengths 1..n.
⍝ Requires gmpz loaded (]load gmpz/gmpz). Paste-and-check: not run in Dyalog by Muse.
⍝

⍝    'Right arg'
⍝    '- n       max vector length (benchmarks lengths 1..n)'
⍝    'Left arg (options)'
⍝    '- bits    operand size in bits                 (default 256)'
⍝    '- minMs   target minimum ms per measure        (default 100)'
⍝    '- maxTot  cap on total ops per measure         (default 10000)'
⍝    '- Returns a namespace with lens, ops, std, gi (ms for L ops), ratio (gi÷std),'
⍝    '  and the bits/minMs/maxTot used. Plots ratio vs length (one line per op, in'
⍝    '  ops order); re-plot absolute times from std/gi if you prefer.'
⍝   70⍴'='
⍝    '∘ The plot shows, for each of ten operations (Add, Mul, Div, DivRem,'
⍝    '  Pow, PowM, ShiftL, ShiftR, Gcd, and Res) on 256-bit operands, '
⍝    '  how the cost of the idiomatic ∆Z form compares with the corresponding '
⍝    ' in-place method as the number of operations in a batch grows: '
⍝    '∘ the horizontal axis is the batch length L, from 1 to n, '
⍝    '∘ the vertical axis is the ratio of the ∆Z time to the method time for '
⍝    '  L operations (so a ratio of 1 means the two forms cost the same, and '
⍝    '  a ratio of, say, 7 means ∆Z takes seven times as long), and each '
⍝    '  operation gets its own line, in the order listed. '
⍝    '∘ Because both timings are for the same L operations on fresh, identical '
⍝    '  operands, the plot isolates ∆Z''s per-call overhead — chiefly allocating '
⍝    '  a fresh result where the method overwrites a destination in place — and '
⍝    '  shows whether that overhead is a fixed per-operation tax (a roughly '
⍝    '  horizontal line well above 1) or whether it amortises as batches grow '
⍝    '  (a line descending toward 1); '
⍝    '∘ it deliberately does not show absolute times, which are returned separately '
⍝    '  in the result namespace for anyone who wants to re-plot them.'
⍝    70⍴'='
⍝    'Demo Test:'
⍝    ' save← 1000 100 100 GmpzBench 10         ⍝ save: only if you want details'
⍝    'Production Run:'
⍝    ' save← 256 100 10000 GmpzBench 100       ⍝ ⍺ shows the default'
⍝ 
⍝ Method: for each op and length L, tot = L×reps fresh operand pairs are
⍝ prepared (not timed), then the op is applied to all of them in one timed
⍝ interval, doubling reps until the interval reaches minMs (so the measured
⍝ time is far above the millisecond timer resolution) or tot reaches maxTot.
⍝ No resets and no baseline subtraction: the timed interval is pure apply.
⍝ Operands are freed before the next (larger) batch, and results are
⍝ discarded immediately, so live instances stay bounded by one batch.
⍝ Timing uses ⎕AI[2] (connect/wall time at ⎕IO←0), because ⎕AI[1] CPU time
⍝ does not include time spent in ⎕NA/GMP calls. Standard methods are in
⍝ place; ∆Z allocates a fresh result per call — that allocation gap is what
⍝ the benchmark exposes. The gmpz RNG is reseeded (RandSeed 12345) so
⍝ operands are reproducible.
   ⎕←  '--------------------------'
   ⎕←  '** Look at overall gmpz method performance'
   ⎕←  'Call: ',(⍕⎕THIS),'.Gmpz n'
   ⎕←  '      (bits@256 minMs@100 maxTot@10000) GmpzBench 25'

   ∇ res← {opts} Gmpz n 
           ; ⎕IO; ⎕ML; bits; minMs; maxTot; lens; ops; std; gi; ratio
           ; TimeOp; MakeOperands; ApplyOperands; MakeTemplate; x; y
           ; d; exp; mod; powExp; shiftAmt
      ⎕IO← 0 ⋄ ⎕ML← 1
      2 ⎕FIX 'gmpz/gmpz.dyalog'
      :If 900⌶⍬ ⋄ opts← 256 100 10000 ⋄ :EndIf
      bits minMs maxTot← opts
      lens← 1+⍳n
      ops← 'Add' 'Mul' 'Div' 'DivRem' 'Pow' 'PowM' 'ShiftL' 'ShiftR' 'Gcd' 'Res'
      std← (≢ops) n⍴0 ⋄ gi← (≢ops) n⍴0
      
   ⍝ Operand templates: bits-bit values with the leading bit set (non-zero, full size).
      gmpz.RandSeed 12345
      MakeTemplate← {(2*∆Z (⍵-1)) +∆Z (?∆Z -(⍵-1))}
      x← MakeTemplate bits ⋄ y← MakeTemplate bits ⋄ d← MakeTemplate ⌈bits÷2 ⋄ exp← MakeTemplate bits ⋄ mod← MakeTemplate bits
      powExp← 16 ⋄ shiftAmt← 64
      
   ⍝ Timer. MakeOperands(tot)→tot fresh operand pairs; ApplyOperands(operands)
   ⍝ applies the op to all of them once, discarding results (returns ⍬).
   ⍝ TimeOp(L)→ms for L ops: time one batch of tot=L×reps ops as a single
   ⍝ interval, doubling reps until the interval reaches minMs or tot reaches
   ⍝ maxTot; report el÷reps. Operands are freed before recursing.
   ⍝ (⎕AI[2] is connect/wall time in ms at ⎕IO←0.)
      TimeOp← {
         L← ⍵
         Go← {
            reps← ⍵
            tot← L×reps
            operands← MakeOperands tot
            t0← ⎕AI[2]
            sink← ApplyOperands operands
            el← (⎕AI[2])-t0
            operands← ⍬
           (el≥minMs)∨(tot≥maxTot): el÷reps
            ∇ reps×2
         }
         Go 1
      }     
      ⎕← 'Add'
      MakeOperands← {(gmpz.New¨ ⍵⍴⊂x) (gmpz.New¨ ⍵⍴⊂y)}
      ApplyOperands← {
         dest sv← ⍵ ⋄ dest {⍺.Add ⍵}¨ sv ⋄ ⍬
      }
      std[0;]← TimeOp¨ lens
      ApplyOperands← {
         xv sv← ⍵ ⋄ xv +∆Z¨ sv ⋄ ⍬
      }
      gi[0;]← TimeOp¨ lens
      
      ⎕← 'Mul'
      ApplyOperands← {dest sv← ⍵ ⋄ dest {⍺.Mul ⍵}¨ sv ⋄ ⍬}
      std[1;]← TimeOp¨ lens
      ApplyOperands← {xv sv← ⍵ ⋄ xv ×∆Z¨ sv ⋄ ⍬}
      gi[1;]← TimeOp¨ lens
      
      ⎕← 'Div'
      MakeOperands← {(gmpz.New¨ ⍵⍴⊂x) (gmpz.New¨ ⍵⍴⊂d)}
      ApplyOperands← {dest sv← ⍵ ⋄ dest {⍺.Div ⍵}¨ sv ⋄ ⍬}
      std[2;]← TimeOp¨ lens
      ApplyOperands← {xv sv← ⍵ ⋄ xv ÷∆Z¨ sv ⋄ ⍬}
      gi[2;]← TimeOp¨ lens
      
      ⎕← 'DivRem'
      ApplyOperands← {dest sv← ⍵ ⋄ dest {⍺.DivRem ⍵}¨ sv ⋄ ⍬}
      std[3;]← TimeOp¨ lens
      ApplyOperands← {xv sv← ⍵ ⋄ xv ÷∘|∆Z¨ sv ⋄ ⍬}
      gi[3;]← TimeOp¨ lens
      
      ⎕← 'Pow'
      MakeOperands← {gmpz.New¨ ⍵⍴⊂x}
      ApplyOperands← {⍵.Pow¨ powExp ⋄ ⍬}
      std[4;]← TimeOp¨ lens
      ApplyOperands← {⍵ *∆Z¨ powExp ⋄ ⍬}
      gi[4;]← TimeOp¨ lens
      
      ⎕← 'PowM'
      ApplyOperands← {{⍵.PowM (exp mod)}¨ ⍵ ⋄ ⍬}
      std[5;]← TimeOp¨ lens
      ApplyOperands← {{⍵ *∘|∆Z (exp mod)}¨ ⍵ ⋄ ⍬}
      gi[5;]← TimeOp¨ lens
      
      ⎕← 'ShiftL'
      MakeOperands← {(gmpz.New¨ ⍵⍴0) (gmpz.New¨ ⍵⍴⊂x)}
      ApplyOperands← {dest val← ⍵ ⋄ dest {shiftAmt ⍺.Shift ⍵}¨ val ⋄ ⍬}
      std[6;]← TimeOp¨ lens
      MakeOperands← {gmpz.New¨ ⍵⍴⊂x}
      ApplyOperands← {shiftAmt ⌽∆Z¨ ⍵ ⋄ ⍬}
      gi[6;]← TimeOp¨ lens
      
      ⎕← 'ShiftR'
      MakeOperands← {(gmpz.New¨ ⍵⍴0) (gmpz.New¨ ⍵⍴⊂x)}
      ApplyOperands← {dest val← ⍵ ⋄ dest {(-shiftAmt) ⍺.Shift ⍵}¨ val ⋄ ⍬}
      std[7;]← TimeOp¨ lens
      MakeOperands← {gmpz.New¨ ⍵⍴⊂x}
      ApplyOperands← {(-shiftAmt) ⌽∆Z¨ ⍵ ⋄ ⍬}
      gi[7;]← TimeOp¨ lens
      
      ⎕← 'Gcd'
      MakeOperands← {(gmpz.New¨ ⍵⍴⊂x) (gmpz.New¨ ⍵⍴⊂y)}
      ApplyOperands← {dest sv← ⍵ ⋄ dest {⍺.Gcd ⍵}¨ sv ⋄ ⍬}
      std[8;]← TimeOp¨ lens
      ApplyOperands← {xv sv← ⍵ ⋄ xv ∨∆Z¨ sv ⋄ ⍬}
      gi[8;]← TimeOp¨ lens
      
      ⎕← 'Res'
      MakeOperands← {(gmpz.New¨ ⍵⍴0) (gmpz.New¨ ⍵⍴⊂x)}
      ApplyOperands← {dest val← ⍵ ⋄ dest {d ⍺.Res ⍵}¨ val ⋄ ⍬}
      std[9;]← TimeOp¨ lens
      MakeOperands← {gmpz.New¨ ⍵⍴⊂x}
      ApplyOperands← {d |∆Z¨ ⍵ ⋄ ⍬}
      gi[9;]← TimeOp¨ lens
      
      ratio← gi÷std+0=std
      res← () ⎕NS 'lens' 'ops' 'std' 'gi' 'ratio' 'bits' 'minMs' 'maxTot'
      
   ⍝ Plot ratio vs length (rows = ops, in ops order). Best-effort; data is in res.
      ⎕← 'Plotting ratio vs length'
      :Trap 0
         #.gmpzBenchRatio← ratio
         ⎕SE.UCMD 'Plot #.gmpzBenchRatio'
      :EndTrap
      ⎕EX '#.gmpzBenchRatio'
   ∇
   ⎕← '======================================'
   ⎕← '*** Compare gmpz methods vs ∆ZX and ∆Z'
   ⎕← 'Syntax: ',(⍕⎕THIS),'.GZ minMs maxExp'
   ⎕← 'Execute:'
   ⎕← '   ',(⍕⎕THIS),'.GZ 20'
   ⎕← '   ',(⍕⎕THIS),'.GZ 50       ⍝ Production'


⍝ bench.GZ — compare (a) gmpz methods used efficiently (preallocated
⍝ destination, overwritten in place), (b) ∆ZX used efficiently (reusable
⍝ destination supplied), and (c) ∆Z (fresh result allocated per call).
⍝
⍝ Syntax per the Dec 2026 gmpz README (§7, §7A): ∆Z is the idiomatic
⍝ operator (a +∆Z b, -∆Z b, b⌷∆Z a, ...; operands untouched, fresh
⍝ result, exported to the parent namespace). ∆ZX is the same operator
⍝ with a reusable destination c as right operand, written with ⊢ to
⍝ keep c out of the right-argument strand:  a +∆ZX c⊢ b  overwrites c
⍝ with a+b and returns c (equivalently a (+∆ZX c) b). The README
⍝ claims ∆ZX runs roughly 2-6× faster than ∆Z and often only 15-20%
⍝ slower than direct method calls; this benchmark tests that claim.
⍝ ∆ZX is assumed exported unqualified like ∆Z; if it is not, qualify
⍝ it as gmpz.∆ZX in the *ZX dfns below. Two points the README does
⍝ not pin down, both caught by the built-in equality checks if wrong:
⍝ (i) for DivRem, c is assumed to receive the quotient (the remainder
⍝ is still allocated); (ii) for APL-valued results (Cmp, Bits,
⍝ TestBit, StrLen, ProbabPrime, Signum, Iota, Attr, string export,
⍝ Freeze), c is assumed to be scratch space and the APL value is
⍝ returned as with ∆Z.
⍝
⍝ Go fixes gmpz/gmpz.dyalog into this namespace (2 ⎕FIX) on entry,
⍝ so gmpz and the exported ∆Z/∆ZX resolve here. Not run in Dyalog
⍝ by Muse; Pete's session is the verdict.
⍝
⍝ Call:  benchGZ.Go ⍬                                                                               ⍝ defaults: minMs 50, maxOps 20000
⍝        benchGZ.Go 20                                                                              ⍝ quicker, rougher (minMs 20)
⍝        benchGZ.Go 200 50000    ⍝ slower, tighter
⍝ Prints one line per case as it completes, then returns a namespace
⍝ (labels, bits, us, rel, table, minMs, maxOps): us is µs/op (n×3,
⍝ columns method/∆ZX/∆Z), rel is us relative to method
⍝ (method = 1), table is the printed character matrix.
⍝
⍝ Method: table-driven, in array notation. Each row is
⍝   (label bits setup method ∆ZX ∆Z check?)
⍝ with setup/method/∆ZX/∆Z quoted names, dispatched by RunSetup/
⍝ RunApply once per batch (APL functions are not first-class values,
⍝ so a strand of function names would form a train, not data).
⍝ setup(tot bits) returns a namespace (pool, a, b — or pool, a, e, m
⍝ for PowM/MulM; keep is added by the caller). pool holds tot fresh
⍝ destinations (copies of operand a,
⍝ so already sized for the result, as in a steady-state loop) plus the
⍝ operands, untimed; the apply dfn then performs tot operations.
⍝ Operands are reseeded (RandSeed 12345) in every setup, so all three
⍝ styles see identical operands and results can be checked for equality
⍝ (check? = 0 only for RandB). Timing doubles tot until one batch
⍝ takes at least minMs (or tot hits a cap set by maxOps and a ~24 MB
⍝ destination-pool budget), then repeats twice more at that tot and
⍝ reports the mean µs/op of the three (total ms ÷ total ops;
⍝ ⎕AI[2] is integer ms and tot is a power of two, so min-of-3
⍝ quantises to round low outliers, especially at minMs 20).
⍝ ⎕AI[2] wall time, as in
⍝ GmpzBench (⎕AI[1] misses ⎕NA/GMP time). Per-op figures include the
⍝ dfn-each dispatch common to all three styles, so ratios are, if
⍝ anything, compressed slightly toward 1. ∆Z results are discarded
⍝ inside the loop (0⊣...), so allocation+free of each fresh result is
⍝ included, as it would be in real code that drops the result.
⍝ To add a case: define its three apply dfns (copy a similar triple),
⍝ add their names to RunApply, and add one row to the table.
⍝ Apply dfns take the operands namespace (pool/a/b/keep, or
⍝ pool/a/e/m/keep for PowM/MulM), where keep=1 asks for a single
⍝ result to check, keep=0 for the timed tot operations.
   
   
   ∇ res← GZ opts
        ; ⎕IO; ⎕ML; ⎕PP; minMs; maxOps; rows; row; label; bits; setup; method; zx; z; chk
        ; us; labels; rowBits; table; header; line; rel; mUs; zxUs; zUs; usRow; showM
        ; showZX; showZ; ops; arg; code; avgRel; geoRel; RandBits; SetupAB; SetupABhalf; SetupAInt; SetupAStr; SetupA
        ; SetupShift; SetupBit; SetupPow16; SetupPow2; SetupFac; SetupRandB
        ; SetupPowMod; AddM; AddZX; AddZ; MulM; MulZX; MulZ; DivM; DivZX; DivZ; DivRemM
        ; DivRemZX; DivRemZ; ResM; ResZX; ResZ; GcdM; GcdZX; GcdZ; CmpM; CmpZ; ShiftLM
        ; ShiftLZX; ShiftLZ; ShiftRM; ShiftRZX; ShiftRZ; PowMth; PowZX; PowZ; PowModM
        ; PowModZX; PowModZ; SqrtM; SqrtZX; SqrtZ; NegM; NegZX; NegZ; IncM; IncZX; IncZ
        ; BitsM; BitsZ; TestBitM; TestBitZ; StrLenM; StrLenZ; FacM; FacZX; FacZ
        ; NextPrimeM; NextPrimeZX; NextPrimeZ; ProbabM; ProbabZ; RandBMth; RandBZX
        ; RandBZ; SetupImport; SetupThaw; SetupAddMul; CmpZX; BitsZX; TestBitZX
        ; StrLenZX; ProbabZX; LcmM; LcmZX; LcmZ; ComM; ComZX; ComZ; AddMulM; AddMulZX
        ; AddMulZ; MulModM; MulModZX; MulModZ; ExportM; ExportZX; ExportZ; ImportM
        ; ImportZX; ImportZ; FreezeM; FreezeZX; FreezeZ; ThawM; ThawZX; ThawZ; SignumM
        ; SignumZX; SignumZ; IotaM; IotaZX; IotaZ; AttrM; AttrZX; AttrZ; PrevPrimeM
        ; PrevPrimeZX; PrevPrimeZ; RunSetup; RunApply; Measure; Show; Fmt; Rel; Pad
        ; Line; gmpz
      ⎕IO← 0 ⋄ ⎕ML← 1 ⋄ ⎕PP← 4
      
      ⎕← 2 ⎕FIX 'gmpz/gmpz.dyalog'
      
      :If 0=≢opts ⋄ minMs maxOps← 50 20000
      :ElseIf 1=≢,opts ⋄ minMs← ⊃,opts ⋄ maxOps← 20000
      :Else ⋄ minMs maxOps← opts
      :EndIf
      
   ⍝ --- operand setups: (tot bits) → destPool a b [exp mod] ---
   ⍝ Operands are odd, full-size (top bit set), reseeded per setup.
      RandBits← {z← gmpz.New0 ⋄ _← z.RandB ⍵ ⋄ _← z.SetBit ⍵-1 ⋄ _← z.SetBit 0 ⋄ z}
      SetupAB← {
         tot bits keep← ⍵ ⋄ _← gmpz.RandSeed 12345 ⋄ a← RandBits bits ⋄ b← RandBits bits ⋄ pool← gmpz.New¨tot⍴⊂a ⋄  ()⎕VSET(↑'pool' 'a' 'b' 'keep') (pool a b keep)}
      SetupABhalf← {tot bits keep← ⍵ ⋄ _← gmpz.RandSeed 12345 ⋄ a← RandBits bits ⋄ b← RandBits ⌈bits÷2 ⋄ pool← gmpz.New¨tot⍴⊂a ⋄  ()⎕VSET(↑'pool' 'a' 'b' 'keep') (pool a b keep)}
      SetupAInt← {tot bits keep← ⍵ ⋄ _← gmpz.RandSeed 12345 ⋄ a← RandBits bits ⋄ b← 123456789012345 ⋄ pool← gmpz.New¨tot⍴⊂a ⋄  ()⎕VSET(↑'pool' 'a' 'b' 'keep') (pool a b keep)}
      SetupAStr← {tot bits keep← ⍵ ⋄ _← gmpz.RandSeed 12345 ⋄ a← RandBits bits ⋄ b← ⌷RandBits bits ⋄ pool← gmpz.New¨tot⍴⊂a ⋄  ()⎕VSET(↑'pool' 'a' 'b' 'keep') (pool a b keep)}
      SetupA← {tot bits keep← ⍵ ⋄ _← gmpz.RandSeed 12345 ⋄ a← RandBits bits ⋄ b← 0 ⋄ pool← gmpz.New¨tot⍴⊂a ⋄  ()⎕VSET(↑'pool' 'a' 'b' 'keep') (pool a b keep)}
      SetupShift← {tot bits keep← ⍵ ⋄ _← gmpz.RandSeed 12345 ⋄ a← RandBits bits ⋄ b← ⌈bits÷4 ⋄ pool← gmpz.New¨tot⍴⊂a ⋄  ()⎕VSET(↑'pool' 'a' 'b' 'keep') (pool a b keep)}
      SetupBit← {tot bits keep← ⍵ ⋄ _← gmpz.RandSeed 12345 ⋄ a← RandBits bits ⋄ b← ⌈bits÷2 ⋄ pool← gmpz.New¨tot⍴⊂a ⋄  ()⎕VSET(↑'pool' 'a' 'b' 'keep') (pool a b keep)}
      SetupPow16← {tot bits keep← ⍵ ⋄ _← gmpz.RandSeed 12345 ⋄ a← RandBits bits ⋄ b← 16 ⋄ pool← gmpz.New¨tot⍴⊂a ⋄  ()⎕VSET(↑'pool' 'a' 'b' 'keep') (pool a b keep)}
      SetupPow2← {tot bits keep← ⍵ ⋄ a← 2 ⋄ b← 100000 ⋄ pool← gmpz.New¨tot⍴2 ⋄  ()⎕VSET(↑'pool' 'a' 'b' 'keep') (pool a b keep)}
      SetupFac← {tot bits keep← ⍵ ⋄ a← bits ⋄ b← 0 ⋄ pool← gmpz.New¨tot⍴0 ⋄  ()⎕VSET(↑'pool' 'a' 'b' 'keep') (pool a b keep)}
      SetupRandB← {tot bits keep← ⍵ ⋄ a← bits ⋄ b← 0 ⋄ pool← gmpz.New¨tot⍴0 ⋄  ()⎕VSET(↑'pool' 'a' 'b' 'keep') (pool a b keep)}
      SetupPowMod← {
         tot bits keep← ⍵ ⋄ _← gmpz.RandSeed 12345 
         a← RandBits bits ⋄ e← RandBits bits 
         m← RandBits bits ⋄ pool← gmpz.New¨tot⍴⊂a 
         ()⎕VSET(↑'pool' 'a' 'e' 'm' 'keep') (pool a e m keep)
      }
      SetupImport← {tot bits keep← ⍵ ⋄ _← gmpz.RandSeed 12345 ⋄ a← ⌷RandBits bits ⋄ b← 0 ⋄ pool← gmpz.New¨tot⍴0 ⋄  ()⎕VSET(↑'pool' 'a' 'b' 'keep') (pool a b keep)}
      SetupThaw← {tot bits keep← ⍵ ⋄ _← gmpz.RandSeed 12345 ⋄ a← (RandBits bits).Freeze ⋄ b← 0 ⋄ pool← gmpz.New¨tot⍴0 ⋄  ()⎕VSET(↑'pool' 'a' 'b' 'keep') (pool a b keep)}
      SetupAddMul← {tot bits keep← ⍵ ⋄ _← gmpz.RandSeed 12345 ⋄ a← RandBits bits ⋄ b1← RandBits bits ⋄ b2← RandBits ⌈bits÷2 ⋄ b← (⊂b1)(⊂b2) ⋄ pool← gmpz.New¨tot⍴⊂a ⋄  ()⎕VSET(↑'pool' 'a' 'b' 'keep') (pool a b keep)}
      
   ⍝ --- apply dfns: (destPool a b keep) → sample result ---
      AddM← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({⍵.Add b}¨dest)}
      AddZX← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({a +∆ZX ⍵⊢ b}¨dest)}
      AddZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: a +∆Z b ⋄ sink← {0⊣a +∆Z b}¨⍳≢dest ⋄ ⍬}
      MulM← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({⍵.Mul b}¨dest)}
      MulZX← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({a ×∆ZX ⍵⊢ b}¨dest)}
      MulZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: a ×∆Z b ⋄ sink← {0⊣a ×∆Z b}¨⍳≢dest ⋄ ⍬}
      DivM← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({⍵.Div b}¨dest)}
      DivZX← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({a ÷∆ZX ⍵⊢ b}¨dest)}
      DivZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: a ÷∆Z b ⋄ sink← {0⊣a ÷∆Z b}¨⍳≢dest ⋄ ⍬}
      DivRemM← {dest a b keep← ⍵.(pool a b keep) ⋄ sink← {0⊣⍵.DivRem b}¨dest ⋄ ⊃dest}
      DivRemZX← {dest a b keep← ⍵.(pool a b keep) ⋄ sink← {0⊣a ÷∘|∆ZX ⍵⊢ b}¨dest ⋄ ⊃dest}
      DivRemZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: ⊃a ÷∘|∆Z b ⋄ sink← {0⊣a ÷∘|∆Z b}¨⍳≢dest ⋄ ⍬}
      ResM← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({b ⍵.Res a}¨dest)}
      ResZX← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({b |∆ZX ⍵⊢ a}¨dest)}
      ResZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: b |∆Z a ⋄ sink← {0⊣b |∆Z a}¨⍳≢dest ⋄ ⍬}
      GcdM← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({⍵.Gcd b}¨dest)}
      GcdZX← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({a ∨∆ZX ⍵⊢ b}¨dest)}
      GcdZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: a ∨∆Z b ⋄ sink← {0⊣a ∨∆Z b}¨⍳≢dest ⋄ ⍬}
      CmpM← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({⍵.Lt b}¨dest)}
      CmpZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: a <∆Z b ⋄ sink← {0⊣a <∆Z b}¨⍳≢dest ⋄ ⍬}
      CmpZX← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: a <∆ZX (⊃dest)⊢ b ⋄ sink← {0⊣a <∆ZX ⍵⊢ b}¨dest ⋄ ⍬}
      ShiftLM← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({b ⍵.Shift a}¨dest)}
      ShiftLZX← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({b ⌽∆ZX ⍵⊢ a}¨dest)}
      ShiftLZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: b ⌽∆Z a ⋄ sink← {0⊣b ⌽∆Z a}¨⍳≢dest ⋄ ⍬}
      ShiftRM← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({(-b) ⍵.Shift a}¨dest)}
      ShiftRZX← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({(-b) ⌽∆ZX ⍵⊢ a}¨dest)}
      ShiftRZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: (-b) ⌽∆Z a ⋄ sink← {0⊣(-b) ⌽∆Z a}¨⍳≢dest ⋄ ⍬}
      PowMth← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({⍵.Pow b}¨dest)}
      PowZX← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({a *∆ZX ⍵⊢ b}¨dest)}
      PowZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: a *∆Z b ⋄ sink← {0⊣a *∆Z b}¨⍳≢dest ⋄ ⍬}
      PowModM← {dest a e m keep← ⍵.(pool a e m keep) ⋄ ⊃({⍵.PowM (e m)}¨dest)}
      PowModZX← {dest a e m keep← ⍵.(pool a e m keep) ⋄ ⊃({a *∘|∆ZX ⍵⊢ (e m)}¨dest)}
      PowModZ← {dest a e m keep← ⍵.(pool a e m keep) ⋄ keep: a *∘|∆Z (e m) ⋄ sink← {0⊣a *∘|∆Z (e m)}¨⍳≢dest ⋄ ⍬}
      SqrtM← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({⍵.Sqrt}¨dest)}
      SqrtZX← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({a *∆ZX ⍵⊢ ÷2}¨dest)}
      SqrtZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: a *∆Z ÷2 ⋄ sink← {0⊣a *∆Z ÷2}¨⍳≢dest ⋄ ⍬}
      NegM← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({⍵.Neg}¨dest)}
      NegZX← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({-∆ZX ⍵⊢ a}¨dest)}
      NegZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: -∆Z a ⋄ sink← {0⊣-∆Z a}¨⍳≢dest ⋄ ⍬}
      IncM← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({⍵.Inc}¨dest)}
      IncZX← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({>∆ZX ⍵⊢ a}¨dest)}
      IncZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: >∆Z a ⋄ sink← {0⊣>∆Z a}¨⍳≢dest ⋄ ⍬}
      BitsM← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: ⊃({⍵.Bits}¨dest) ⋄ sink← {0⊣⍵.Bits}¨dest ⋄ ⍬}
      BitsZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: ⌷∆Z a ⋄ sink← {0⊣⌷∆Z a}¨⍳≢dest ⋄ ⍬}
      BitsZX← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: ⌷∆ZX (⊃dest)⊢ a ⋄ sink← {0⊣⌷∆ZX ⍵⊢ a}¨dest ⋄ ⍬}
      TestBitM← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({⍵.TestBit b}¨dest)}
      TestBitZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: b ⌷∆Z a ⋄ sink← {0⊣b ⌷∆Z a}¨⍳≢dest ⋄ ⍬}
      TestBitZX← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: b ⌷∆ZX (⊃dest)⊢ a ⋄ sink← {0⊣b ⌷∆ZX ⍵⊢ a}¨dest ⋄ ⍬}
      StrLenM← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({⍵.StrLen}¨dest)}
      StrLenZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: ≢∆Z a ⋄ sink← {0⊣≢∆Z a}¨⍳≢dest ⋄ ⍬}
      StrLenZX← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: ≢∆ZX (⊃dest)⊢ a ⋄ sink← {0⊣≢∆ZX ⍵⊢ a}¨dest ⋄ ⍬}
      FacM← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({⍵.Fac a}¨dest)}
      FacZX← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({!∆ZX ⍵⊢ a}¨dest)}
      FacZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: !∆Z a ⋄ sink← {0⊣!∆Z a}¨⍳≢dest ⋄ ⍬}
      NextPrimeM← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({⍵.NextPrime a}¨dest)}
      NextPrimeZX← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({1 ○∆ZX ⍵⊢ a}¨dest)}
      NextPrimeZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: 1 ○∆Z a ⋄ sink← {0⊣1 ○∆Z a}¨⍳≢dest ⋄ ⍬}
      ProbabM← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({⍵.ProbabPrime 0}¨dest)}
      ProbabZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: ○∆Z a ⋄ sink← {0⊣○∆Z a}¨⍳≢dest ⋄ ⍬}
      ProbabZX← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: ○∆ZX (⊃dest)⊢ a ⋄ sink← {0⊣○∆ZX ⍵⊢ a}¨dest ⋄ ⍬}
      RandBMth← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({⍵.RandB a}¨dest)}
      RandBZX← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({?∆ZX ⍵⊢ -a}¨dest)}
      RandBZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: ?∆Z -a ⋄ sink← {0⊣?∆Z -a}¨⍳≢dest ⋄ ⍬}
      LcmM← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({⍵.Lcm b}¨dest)}
      LcmZX← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({a ∧∆ZX ⍵⊢ b}¨dest)}
      LcmZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: a ∧∆Z b ⋄ sink← {0⊣a ∧∆Z b}¨⍳≢dest ⋄ ⍬}
      ComM← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({⍵.Com}¨dest)}
      ComZX← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({~∆ZX ⍵⊢ a}¨dest)}
      ComZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: ~∆Z a ⋄ sink← {0⊣~∆Z a}¨⍳≢dest ⋄ ⍬}
      AddMulM← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({(⊃b) ⍵.AddMul (1⊃b)}¨dest)}
      AddMulZX← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({a +∘×∆ZX ⍵⊢ b}¨dest)}
      AddMulZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: a +∘×∆Z b ⋄ sink← {0⊣a +∘×∆Z b}¨⍳≢dest ⋄ ⍬}
      MulModM← {dest a e m keep← ⍵.(pool a e m keep) ⋄ ⊃({⍵.MulM (e m)}¨dest)}
      MulModZX← {dest a e m keep← ⍵.(pool a e m keep) ⋄ ⊃({a ×∘|∆ZX ⍵⊢ (e m)}¨dest)}
      MulModZ← {dest a e m keep← ⍵.(pool a e m keep) ⋄ keep: a ×∘|∆Z (e m) ⋄ sink← {0⊣a ×∘|∆Z (e m)}¨⍳≢dest ⋄ ⍬}
      ExportM← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: ⊃({⌷⍵}¨dest) ⋄ sink← {0⊣⌷⍵}¨dest ⋄ ⍬}
      ExportZX← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: ⍕∆ZX (⊃dest)⊢ a ⋄ sink← {0⊣⍕∆ZX ⍵⊢ a}¨dest ⋄ ⍬}
      ExportZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: ⍕∆Z a ⋄ sink← {0⊣⍕∆Z a}¨⍳≢dest ⋄ ⍬}
      ImportM← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({⍵.Set a}¨dest)}
      ImportZX← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({⊥∆ZX ⍵⊢ a}¨dest)}
      ImportZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: ⊥∆Z a ⋄ sink← {0⊣⊥∆Z a}¨⍳≢dest ⋄ ⍬}
      FreezeM← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: ⊃({⍵.Freeze}¨dest) ⋄ sink← {0⊣⍵.Freeze}¨dest ⋄ ⍬}
      FreezeZX← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: ⎕OR ∆ZX (⊃dest)⊢ a ⋄ sink← {0⊣⎕OR ∆ZX ⍵⊢ a}¨dest ⋄ ⍬}
      FreezeZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: ⎕OR ∆Z a ⋄ sink← {0⊣⎕OR ∆Z a}¨⍳≢dest ⋄ ⍬}
      ThawM← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({⍵.Thaw a}¨dest)}
      ThawZX← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({⎕OR ∆ZX ⍵⊢ a}¨dest)}
      ThawZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: ⎕OR ∆Z a ⋄ sink← {0⊣⎕OR ∆Z a}¨⍳≢dest ⋄ ⍬}
      SignumM← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({⍵.Signum}¨dest)}
      SignumZX← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: ×∆ZX (⊃dest)⊢ a ⋄ sink← {0⊣×∆ZX ⍵⊢ a}¨dest ⋄ ⍬}
      SignumZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: ×∆Z a ⋄ sink← {0⊣×∆Z a}¨⍳≢dest ⋄ ⍬}
      IotaM← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({⍵.Iota 0}¨dest)}
      IotaZX← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: a ⍳∆ZX (⊃dest)⊢ 0 ⋄ sink← {0⊣a ⍳∆ZX ⍵⊢ 0}¨dest ⋄ ⍬}
      IotaZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: a ⍳∆Z 0 ⋄ sink← {0⊣a ⍳∆Z 0}¨⍳≢dest ⋄ ⍬}
      AttrM← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: ⊃({⍵.Attr}¨dest) ⋄ sink← {0⊣⍵.Attr}¨dest ⋄ ⍬}
      AttrZX← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: ⎕AT ∆ZX (⊃dest)⊢ a ⋄ sink← {0⊣⎕AT ∆ZX ⍵⊢ a}¨dest ⋄ ⍬}
      AttrZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: ⎕AT ∆Z a ⋄ sink← {0⊣⎕AT ∆Z a}¨⍳≢dest ⋄ ⍬}
      PrevPrimeM← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({⍵.PrevPrime a}¨dest)}
      PrevPrimeZX← {dest a b keep← ⍵.(pool a b keep) ⋄ ⊃({¯1 ○∆ZX ⍵⊢ a}¨dest)}
      PrevPrimeZ← {dest a b keep← ⍵.(pool a b keep) ⋄ keep: ¯1 ○∆Z a ⋄ sink← {0⊣¯1 ○∆Z a}¨⍳≢dest ⋄ ⍬}
      
   ⍝ --- dispatch by quoted name (APL functions are not first-class
   ⍝ values, so the table holds names, not functions). Dispatch
   ⍝ happens once per batch, never per operation, so it does not
   ⍝ pollute the timings. Operands travel as namespace fields, not
   ⍝ strands: a strand of gmpz objects through dispatch arrived at
   ⍝ AddM as a 2-vector (value keep) in practice. ---
      RunSetup← {
         name← ⊃⍵ ⋄ tot← 1⊃⍵ ⋄ bits← 2⊃⍵ ⋄ keep← 3⊃⍵
        name≡'SetupAB': SetupAB tot bits keep
        name≡'SetupABhalf': SetupABhalf tot bits keep
        name≡'SetupAInt': SetupAInt tot bits keep
        name≡'SetupAStr': SetupAStr tot bits keep
        name≡'SetupA': SetupA tot bits keep
        name≡'SetupShift': SetupShift tot bits keep
        name≡'SetupBit': SetupBit tot bits keep
        name≡'SetupPow16': SetupPow16 tot bits keep
        name≡'SetupPow2': SetupPow2 tot bits keep
        name≡'SetupFac': SetupFac tot bits keep
        name≡'SetupRandB': SetupRandB tot bits keep
        name≡'SetupPowMod': SetupPowMod tot bits keep
        name≡'SetupImport': SetupImport tot bits keep
        name≡'SetupThaw': SetupThaw tot bits keep
        name≡'SetupAddMul': SetupAddMul tot bits keep
         ('benchGZ: unknown setup ',name)⎕SIGNAL 11
      }
      RunApply← {
         code ops← ⍵.(code ops)
        code≡'AddM': AddM ops
        code≡'AddZX': AddZX ops
        code≡'AddZ': AddZ ops
        code≡'MulM': MulM ops
        code≡'MulZX': MulZX ops
        code≡'MulZ': MulZ ops
        code≡'DivM': DivM ops
        code≡'DivZX': DivZX ops
        code≡'DivZ': DivZ ops
        code≡'DivRemM': DivRemM ops
        code≡'DivRemZX': DivRemZX ops
        code≡'DivRemZ': DivRemZ ops
        code≡'ResM': ResM ops
        code≡'ResZX': ResZX ops
        code≡'ResZ': ResZ ops
        code≡'GcdM': GcdM ops
        code≡'GcdZX': GcdZX ops
        code≡'GcdZ': GcdZ ops
        code≡'CmpM': CmpM ops
        code≡'CmpZ': CmpZ ops
        code≡'CmpZX': CmpZX ops
        code≡'ShiftLM': ShiftLM ops
        code≡'ShiftLZX': ShiftLZX ops
        code≡'ShiftLZ': ShiftLZ ops
        code≡'ShiftRM': ShiftRM ops
        code≡'ShiftRZX': ShiftRZX ops
        code≡'ShiftRZ': ShiftRZ ops
        code≡'PowMth': PowMth ops
        code≡'PowZX': PowZX ops
        code≡'PowZ': PowZ ops
        code≡'PowModM': PowModM ops
        code≡'PowModZX': PowModZX ops
        code≡'PowModZ': PowModZ ops
        code≡'SqrtM': SqrtM ops
        code≡'SqrtZX': SqrtZX ops
        code≡'SqrtZ': SqrtZ ops
        code≡'NegM': NegM ops
        code≡'NegZX': NegZX ops
        code≡'NegZ': NegZ ops
         code≡'IncM':IncM ops
         code≡'IncZX':IncZX ops
         code≡'IncZ':IncZ ops
        code≡'BitsM': BitsM ops
        code≡'BitsZ': BitsZ ops
        code≡'BitsZX': BitsZX ops
        code≡'TestBitM': TestBitM ops
        code≡'TestBitZ': TestBitZ ops
        code≡'TestBitZX': TestBitZX ops
        code≡'StrLenM': StrLenM ops
        code≡'StrLenZ': StrLenZ ops
        code≡'StrLenZX': StrLenZX ops
        code≡'FacM': FacM ops
        code≡'FacZX': FacZX ops
        code≡'FacZ': FacZ ops
        code≡'NextPrimeM': NextPrimeM ops
        code≡'NextPrimeZX': NextPrimeZX ops
        code≡'NextPrimeZ': NextPrimeZ ops
        code≡'ProbabM': ProbabM ops
        code≡'ProbabZ': ProbabZ ops
        code≡'ProbabZX': ProbabZX ops
        code≡'RandBMth': RandBMth ops
        code≡'RandBZX': RandBZX ops
        code≡'RandBZ': RandBZ ops
        code≡'LcmM': LcmM ops
        code≡'LcmZX': LcmZX ops
        code≡'LcmZ': LcmZ ops
        code≡'ComM': ComM ops
        code≡'ComZX': ComZX ops
        code≡'ComZ': ComZ ops
        code≡'AddMulM': AddMulM ops
        code≡'AddMulZX': AddMulZX ops
        code≡'AddMulZ': AddMulZ ops
        code≡'MulModM': MulModM ops
        code≡'MulModZX': MulModZX ops
        code≡'MulModZ': MulModZ ops
        code≡'ExportM': ExportM ops
        code≡'ExportZX': ExportZX ops
        code≡'ExportZ': ExportZ ops
        code≡'ImportM': ImportM ops
        code≡'ImportZX': ImportZX ops
        code≡'ImportZ': ImportZ ops
        code≡'FreezeM': FreezeM ops
        code≡'FreezeZX': FreezeZX ops
        code≡'FreezeZ': FreezeZ ops
        code≡'ThawM': ThawM ops
        code≡'ThawZX': ThawZX ops
        code≡'ThawZ': ThawZ ops
        code≡'SignumM': SignumM ops
        code≡'SignumZX': SignumZX ops
        code≡'SignumZ': SignumZ ops
        code≡'IotaM': IotaM ops
        code≡'IotaZX': IotaZX ops
        code≡'IotaZ': IotaZ ops
        code≡'AttrM': AttrM ops
        code≡'AttrZX': AttrZX ops
        code≡'AttrZ': AttrZ ops
        code≡'PrevPrimeM': PrevPrimeM ops
        code≡'PrevPrimeZX': PrevPrimeZX ops
        code≡'PrevPrimeZ': PrevPrimeZ ops
         ('benchGZ: unknown apply code ',code)⎕SIGNAL 11
      }
   ⍝ --- case table: label, bits, setup, method, ∆ZX, ∆Z, check? ---
   ⍝ Columns: label, bits, setup, method, ∆ZX, ∆Z, check?  (names quoted)
      rows← (
         ('Add gmpz' 64 'SetupAB' 'AddM' 'AddZX' 'AddZ' 1)
         ('Add gmpz' 256 'SetupAB' 'AddM' 'AddZX' 'AddZ' 1)
         ('Add gmpz' 4096 'SetupAB' 'AddM' 'AddZX' 'AddZ' 1)
         ('Add gmpz' 32768 'SetupAB' 'AddM' 'AddZX' 'AddZ' 1)
         ('Add APL int' 4096 'SetupAInt' 'AddM' 'AddZX' 'AddZ' 1)
         ('Add string' 256 'SetupAStr' 'AddM' 'AddZX' 'AddZ' 1)
         ('Add string' 4096 'SetupAStr' 'AddM' 'AddZX' 'AddZ' 1)
         ('Mul gmpz' 64 'SetupAB' 'MulM' 'MulZX' 'MulZ' 1)
         ('Mul gmpz' 256 'SetupAB' 'MulM' 'MulZX' 'MulZ' 1)
         ('Mul gmpz' 4096 'SetupAB' 'MulM' 'MulZX' 'MulZ' 1)
         ('Mul gmpz' 32768 'SetupAB' 'MulM' 'MulZX' 'MulZ' 1)
         ('Mul APL int' 4096 'SetupAInt' 'MulM' 'MulZX' 'MulZ' 1)
         ('Mul string' 4096 'SetupAStr' 'MulM' 'MulZX' 'MulZ' 1)
         ('Div (b half bits)' 256 'SetupABhalf' 'DivM' 'DivZX' 'DivZ' 1)
         ('Div (b half bits)' 4096 'SetupABhalf' 'DivM' 'DivZX' 'DivZ' 1)
         ('DivRem (quotient)' 4096 'SetupABhalf' 'DivRemM' 'DivRemZX' 'DivRemZ' 1)
         ('Res (mod half bits)' 4096 'SetupABhalf' 'ResM' 'ResZX' 'ResZ' 1)
         ('Gcd' 256 'SetupAB' 'GcdM' 'GcdZX' 'GcdZ' 1)
         ('Gcd' 4096 'SetupAB' 'GcdM' 'GcdZX' 'GcdZ' 1)
         ('Cmp Lt gmpz' 256 'SetupAB' 'CmpM' 'CmpZX' 'CmpZ' 1)
         ('Cmp Lt gmpz' 4096 'SetupAB' 'CmpM' 'CmpZX' 'CmpZ' 1)
         ('Cmp Lt string' 4096 'SetupAStr' 'CmpM' 'CmpZX' 'CmpZ' 1)
         ('Shift left bits/4' 4096 'SetupShift' 'ShiftLM' 'ShiftLZX' 'ShiftLZ' 1)
         ('Shift right bits/4' 4096 'SetupShift' 'ShiftRM' 'ShiftRZX' 'ShiftRZ' 1)
         ('Pow ^16' 256 'SetupPow16' 'PowMth' 'PowZX' 'PowZ' 1)
         ('Pow 2^100000' 100000 'SetupPow2' 'PowMth' 'PowZX' 'PowZ' 1)
         ('PowM' 256 'SetupPowMod' 'PowModM' 'PowModZX' 'PowModZ' 1)
         ('PowM' 2048 'SetupPowMod' 'PowModM' 'PowModZX' 'PowModZ' 1)
         ('Sqrt' 4096 'SetupA' 'SqrtM' 'SqrtZX' 'SqrtZ' 1)
         ('Neg' 4096 'SetupA' 'NegM' 'NegZX' 'NegZ' 1)
         ('Inc' 4096 'SetupA' 'IncM' 'IncZX' 'IncZ' 1)
         ('Bits export' 256 'SetupA' 'BitsM' 'BitsZX' 'BitsZ' 1)
         ('Bits export' 4096 'SetupA' 'BitsM' 'BitsZX' 'BitsZ' 1)
         ('TestBit mid' 4096 'SetupBit' 'TestBitM' 'TestBitZX' 'TestBitZ' 1)
         ('StrLen' 4096 'SetupA' 'StrLenM' 'StrLenZX' 'StrLenZ' 1)
         ('Fac n' 100 'SetupFac' 'FacM' 'FacZX' 'FacZ' 1)
         ('Fac n' 1000 'SetupFac' 'FacM' 'FacZX' 'FacZ' 1)
         ('NextPrime' 256 'SetupA' 'NextPrimeM' 'NextPrimeZX' 'NextPrimeZ' 1)
         ('NextPrime' 1024 'SetupA' 'NextPrimeM' 'NextPrimeZX' 'NextPrimeZ' 1)
         ('ProbabPrime' 1024 'SetupA' 'ProbabM' 'ProbabZX' 'ProbabZ' 1)
         ('RandB bits' 256 'SetupRandB' 'RandBMth' 'RandBZX' 'RandBZ' 0)
         ('RandB bits' 4096 'SetupRandB' 'RandBMth' 'RandBZX' 'RandBZ' 0)
         ('Lcm' 256 'SetupAB' 'LcmM' 'LcmZX' 'LcmZ' 1)
         ('Com (bitwise not)' 4096 'SetupA' 'ComM' 'ComZX' 'ComZ' 1)
         ('AddMul' 4096 'SetupAddMul' 'AddMulM' 'AddMulZX' 'AddMulZ' 1)
         ('MulM' 4096 'SetupPowMod' 'MulModM' 'MulModZX' 'MulModZ' 1)
         ('String export' 4096 'SetupA' 'ExportM' 'ExportZX' 'ExportZ' 1)
         ('String import' 4096 'SetupImport' 'ImportM' 'ImportZX' 'ImportZ' 1)
         ('Freeze' 4096 'SetupA' 'FreezeM' 'FreezeZX' 'FreezeZ' 1)
         ('Thaw' 4096 'SetupThaw' 'ThawM' 'ThawZX' 'ThawZ' 1)
         ('Signum' 4096 'SetupA' 'SignumM' 'SignumZX' 'SignumZ' 1)
         ('Iota bit 0' 4096 'SetupA' 'IotaM' 'IotaZX' 'IotaZ' 1)
         ('Attr' 4096 'SetupA' 'AttrM' 'AttrZX' 'AttrZ' 1)
         ('PrevPrime' 256 'SetupA' 'PrevPrimeM' 'PrevPrimeZX' 'PrevPrimeZ' 1)
      )
      
   ⍝ --- timer: (setup apply bits) → mean µs/op over 3 batches ---
      Measure← {
         setup apply bits← ⍵
         cap← maxOps⌊1⌈⌊24000000÷(8⌈⌈bits÷8)
         Batch← {
            tot← ⍵
            operands← RunSetup setup tot bits 0
            code← apply ⋄ ops← operands ⋄ arg← ⎕NS 'code' 'ops'
            t0← ⎕AI[2]
            sink← RunApply arg
            el← ⎕AI[2]-t0
            operands← ⍬
           (el≥minMs)∨tot≥cap: el tot
            ∇ tot×2
         }
         el tot← Batch 1
         More← {
            operands← RunSetup setup tot bits 0
            code← apply ⋄ ops← operands ⋄ arg← ⎕NS 'code' 'ops'
            t0← ⎕AI[2]
            sink← RunApply arg
            ⎕AI[2]-t0
         }
         1000×(el++/More¨⍳2)÷3×tot
      }
      
   ⍝ --- formatting ---
      Show← {,⍕⌷⍵}                                                                                  ⍝ ravel: ⍕ of a nested result (Freeze) is a matrix, and 80↑ of that would break the CHECK FAIL line
      Rel← {m x← ⍵ ⋄ (x<0)∨m≤0: ¯1 ⋄ x÷m}    ⍝ ¯1: printed as '-'
      PadF← {
         ⍵<0: '-'↑⍨ ⊃⍺ ⋄ ⍵⍕⍨ ⍺}
      Pad← { ⍵↑⍨ ⍺}
  
      Line← {
         label bits m zx z← ⍵ 
         relmzx← Rel m zx ⋄ relmz←  Rel m z  
         star←' *'⊃⍨  0.05>(|relmzx-relmz)÷relmzx 
       (28↑label),(7 0 PadF bits),(11 2 PadF m),(11 2 PadF zx),(11 2 PadF z),(9 3 PadF relmzx),star,(9 3 PadF relmz)
      }
      header← (31↑'case'),(6 Pad 'bits'),(14 Pad 'method µs'),(11 Pad '∆ZX µs'),(8 Pad '∆Z µs'),(10 Pad '∆ZX rel'),' ',(9 Pad '∆Z rel')
      table← header⍪(≢header)⍴'-'
      ⎕← header
      ⎕← (≢header)⍴'-'
      
      us← 0 3⍴0 ⋄ labels← ⍬ ⋄ rowBits← ⍬
      :For row :In rows
         label← ⊃row ⋄ bits← 1⊃row ⋄ setup← 2⊃row ⋄ method← 3⊃row
         zx← 4⊃row ⋄ z← 5⊃row ⋄ chk← 6⊃row
      ⍝ Correctness check (also the warm-up): identical seeded operands.
         :If chk
            ops← RunSetup setup 1 bits 1
            code← method
            arg← ⎕NS 'code' 'ops'
            showM← Show RunApply arg
            ops← RunSetup setup 1 bits 1
            code← z
            arg← ⎕NS 'code' 'ops'
            showZ← Show RunApply arg
            :If showM≢showZ
               ⎕← 'CHECK FAIL (∆Z) ',label,'  method=',80↑showM,'  ∆Z=',80↑showZ
            :EndIf
            ops← RunSetup setup 1 bits 1
            code← zx
            arg← ⎕NS 'code' 'ops'
            showZX← Show RunApply arg
            :If showM≢showZX
               ⎕← 'CHECK FAIL (∆ZX) ',label,'  method=',80↑showM,'  ∆ZX=',80↑showZX
            :EndIf
         :EndIf
         mUs← Measure setup method bits
         zxUs← Measure setup zx bits
         zUs← Measure setup z bits
         usRow← mUs zxUs zUs
         us← us⍪usRow
         labels← labels,⊂label
         rowBits← rowBits,bits
         line← Line label bits mUs zxUs zUs
         ⎕← line
         table← table⍪line
      :EndFor
      
      ⎕← 'µs/op, mean of 3 batches of at least ',(⍕minMs),' ms; rel = relative to method (=1).'
      rel← ↑{⍵÷⊃⍵}¨↓us
      avgRel← (+⌿rel)÷≢rel
      geoRel← *(+⌿⍟rel)÷≢rel
      ⎕← 'average rel (to method):  ∆ZX ',(⍕avgRel[1]),'   ∆Z ',(⍕avgRel[2])
      ⎕← 'geomean rel (to method):  ∆ZX ',(⍕geoRel[1]),'   ∆Z ',(⍕geoRel[2])
      ⎕← '--------------------------------'
      ⎕← '* For these items, (∆ZX rel) and (∆Z rel) are within 5% of each other-- a negligible difference!'
      bits← rowBits
      res← ⎕NS 'labels' 'bits' 'us' 'rel' 'avgRel' 'geoRel' 'table' 'minMs' 'maxOps'
   ∇
   
:EndNamespace
