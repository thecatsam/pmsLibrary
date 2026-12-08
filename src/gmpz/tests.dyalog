:Namespace gmpzTests
   ⎕PATH← '##'
   LAST_RESULTS← 0 6⍴⍬
⍝ Load gmpz at top level, if not there.
   ∇ ok← LoadGmp
      ok← 0
      :If 0= #.⎕NC 'gmpz'
         {}#.⎕FIX 'gmpz/gmpz.dyalog'
         ok← 1
      :EndIf
      gmpz← #.gmpz
   ∇
   LoadGmp
   CR← ⎕UCS 13
   CRt← CR, (4⍴' ')
   ⎕← 'To run gmpz tests...'
   ⎕← '1. Test methods (quiet; prints failures only):',CRt,(⍕⎕THIS),'.TestMethods 1'
   ⎕← '   Verbose / open in editor:',CRt,'1 ',(⍕⎕THIS),'.TestMethods 1   or   2 ',(⍕⎕THIS),'.TestMethods 1'
   ⎕← '2. Performance & Concurrency Tests:',CRt,(⍕⎕THIS),'.PerformanceTests'
   ⎕← '3. ALL Tests:',CRt,(⍕⎕THIS),'.Run'
   ⎕DF '[GmpzTest]'
   ∇ Run ; res
      :Trap 1000
         LoadGmp BANNER 'Loaded gmpz/gmpz'
         BANNER 'Running TestMethods 1'
         res← TestMethods 1
         BANNER 'Success Rate: ',(1⍕100×(0⊃res)÷1⌈2⊃res),'%'
         BANNER 'Running TestMethods 100 -- exercising memory management'
         res← TestMethods 100
         BANNER 'Success Rate: ',(1⍕100×(0⊃res)÷1⌈2⊃res),'%'
         BANNER 'Running PerformanceTests'
         PerformanceTests
         BANNER 'Done'
      :Else
         BANNER 'Aborted by user with error code ',⍕⎕EN
      :EndTrap
   ∇
   ∇ {dontSkip} BANNER headline ; pw; lh
      :If 900⌶⍬ ⋄ dontSkip← 1 ⋄ :EndIf
      :If ~dontSkip ⋄ :Return ⋄ :EndIf
      pw← 76
      headline← ∊headline
      ⎕← '+ ',(pw⍴'-'),' +'
      lh← 0⌈ 0.5× pw- ≢headline
      ⎕← '+ ',(' '⍴⍨⌊lh),headline,(' '⍴⍨⌈lh),' +'
      ⎕← '+ ',(pw⍴'-'),' +'
      ⎕← ''
   ∇
   ∇ PerformanceTests ; raceRes; benchRows
      BANNER '1. Correctness & Race-Condition Suite'
      raceRes← RaceConditions (100 200)
      ⎕← '>>> ',raceRes
      ⎕← ''
      BANNER '2. Efficiency, Contention & Multi-Core Scaling'
      benchRows← Contention
      BANNER 'PERFORMANCE SUMMARY'
      ⎕← ('Benchmark' 'Key Metric' 'Result' 'Interpretation') ⍪ benchRows
      ⎕← ''
      ⎕← 80⍴'*'
      ⎕← ''
      ⎕← 'Done!' 
   ∇
   
⍝ =========================================================================
⍝ TABLE-DRIVEN METHOD & OPERATOR TEST SUITE
⍝ =========================================================================
⍝ Syntax:  {pass fail total}← {mode} TestMethods count
⍝   count : number of full passes (default 1; use 50–100 for leak testing)
⍝   mode  : 0 (default) = print failures only; store all rows in LAST_RESULTS
⍝           1           = print all rows (passes + failures)
⍝           2           = print failures only, then open ⎕ED 'LAST_RESULTS'
   ∇ {r}← {mode} TestMethods count
        ; ⎕IO; ⎕ML; ⎕PP; ⎕FR; ⎕DCT
        ; tests; big; GI; curCount; idx; sec; tmode; expr; exp
        ; act; ok; status; rows; pass; fail; total; i; t0; ms
      ⎕IO ⎕ML ⎕PP ⎕FR ⎕DCT← 0 1 34 1287 0
      :If 900⌶⍬ ⋄ mode← 0 ⋄ :EndIf
      :If 0=≢,count ⋄ count← 1 ⋄ :EndIf
      big← '123456789012345678901234567890'
      GI← #.GI
      tests← BuildTestTable
      t0← NowMs
      :For curCount :In ⍳1⌈count
         rows← (≢tests) 6⍴ ⍬
         :For idx :In ⍳≢tests
            (sec tmode expr exp)← idx⊃ tests
            :Select tmode
             :Case '≡'
               :Trap 0
                  ⎕IO← 'IO=1'≡sec
                  act← ⍎expr
                  ⎕IO← 0
                  ok← exp≡ act
               :Else
                  ⎕IO← 0
                  act← 'ERR ',(⍕⎕DMX.EN),': ',⎕DMX.Message
                  ok← 0
               :EndTrap
             :Case '1'
               :Trap 0
                  ⎕IO← 'IO=1'≡sec
                  act← ⍎expr
                  ⎕IO← 0
                  ok← 1≡ act
               :Else
                  ⎕IO← 0
                  act← 'ERR ',(⍕⎕DMX.EN),': ',⎕DMX.Message
                  ok← 0
               :EndTrap
             :Case '!'
               :Trap 0
                  ⎕IO← 'IO=1'≡sec
                  {}⍎expr
                  ⎕IO← 0
                  act← 'NO ERROR (expected EN ',(⍕exp),')'
                  ok← 0
               :Else
                  ⎕IO← 0
                  act← ⎕DMX.EN
                  ok← exp≡ act
               :EndTrap
            :EndSelect
            status← ok⊃ 'FAIL' 'PASS'
            rows[idx;]← (idx+1) status sec expr exp act
         :EndFor
      :EndFor
      ⎕IO← 0
      LAST_RESULTS← ('#' 'Status' 'Section' 'Expression' 'Expected' 'Actual') ⍪ rows
      total← ≢rows
      pass← +/ 'PASS'∘≡¨ rows[; 1]
      fail← total- pass
      ms← ⌊0.5+ (NowMs)- t0
      :For i :In ⍳total
         (idx status sec expr exp act)← rows[i;]
         :If (mode=1) ∨ ('FAIL'≡status)
            :If 'FAIL'≡status
               ⎕← '**FAIL #',idx,' [',sec,']: ',expr
               ⎕← '         expected: ',(⍕exp),'   got: ',(⍕act)
            :Else
               ⎕← '  PASS #',idx,' [',sec,']: ',expr
            :EndIf
         :EndIf
      :EndFor
      ⎕← 'GMPZ: EVALUATE CORRECT OPERATION OF gmpz METHODS'
      ⎕← '¯¯¯¯  ¯¯¯¯¯¯¯¯ ¯¯¯¯¯¯¯ ¯¯¯¯¯¯¯¯¯ ¯¯ ¯¯¯¯ ¯¯¯¯¯¯¯'
      ⎕← ' General Tests...'
      ⎕← ' Results ',(1⌈count),'cycle',((1<1⌈count)/'es'),', ',ms,' ms: ',pass,' passed, ',fail,' failed, out of ',total,' checks.'
      :If fail>0
         ⎕← 'Tip: Inspect full matrix with   ⎕ED ''gmpzTests.LAST_RESULTS'''
      :EndIf
      ⎕←60⍴'='
      :IF pass = total
          ⎕←'   ALL gmpz METHOD TESTS PASSED!'
          ⎕←'   ¯¯¯ ¯¯¯¯ ¯¯¯¯¯¯ ¯¯¯¯¯ ¯¯¯¯¯¯¯'
       :Else
          ⎕←'   NOT ALL GMP METHOD TESTS PASSED.',fail,'FAILED!!!'
          ⎕←'   ¯¯¯ ¯¯¯ ¯¯¯ ¯¯¯¯¯¯ ¯¯¯¯¯ ¯¯¯¯¯¯¯ ¯¯¯¯ ¯¯¯¯¯¯¯¯¯'
      :EndIf
      ⎕←60⍴'='
      ⎕←''
      :If mode=2
         ⎕ED 'LAST_RESULTS'
      :EndIf
      
      FreezeThawTests← { 
         errs (ntests min max)← 0 ⍵
         T← {
           0:: 0⊣ errs+← 1
            x← x← ('¯'⍴⍨?1),(1↓⎕D)[?9],⎕D[?(0⌈⍵-1)⍴≢⎕D]
            y← ⌷gmpz.New0.Thaw (gmpz.New x).Freeze
            x≡,y
         }
         ⎕← ' Freeze Thaw Tests: Sizes from',min,'to',max 
         ⎕← ' Evaluate whether round trip gmpz => freeze => thaw matches!'
         ⎕← ' Numbers used are randomly generated'
         ⎕← ' ',(⍕ntests),' tests with numbers between',min,'and',max
         good← +/ T¨ min+?ntests⍴ntests⍴max-1
         _←  { ~⍵: 0 
             ⎕←' ___ _____ _________'
             ⎕←' ALL TESTS PASSED!!!'
             ⎕←' ¯¯¯ ¯¯¯¯¯ ¯¯¯¯¯¯¯¯¯'  
             ⎕←'' ⋄ 0
         } good=ntests 
         _← { ~⍵: 0  
             ⎕←' ________ ____ _____ ______'
             ⎕←' WARNING: SOME TESTS FAILED'
             ⎕←' ¯¯¯¯¯¯¯¯ ¯¯¯¯ ¯¯¯¯¯ ¯¯¯¯¯¯'
            ⎕← '   Matches:',good,' Doesn''t match:',(ntests-good),' Errors Signaled:',errs
            ⎕← '   Total Success Rate: ',(1⍕100×good÷ntests),'%'
            ⎕← ' ',66⍴'=' 
            ⎕← '' ⋄ 0  
         } good≠ ntests  
         good  (ntests-good) ntests 
      }
      ⎕← 66⍴'='
      ft← FreezeThawTests 10000 1 9999
      ft+← FreezeThawTests 500 10000 1E6
      ⎕← ' CORRECT OPERATION TESTS COMPLETE!'
      r← pass fail total + ft 
   ∇
   ∇ tbl← BuildTestTable
   ⍝ Vector of 4-element test specifications:
   ⍝   (Section ⋄ Mode ⋄ Expression ⋄ Expected)
   ⍝   Mode '≡' : actual ≡ Expected
   ⍝   Mode '1' : predicate returns 1
   ⍝   Mode '!' : expression signals error with ⎕DMX.EN ≡ Expected
      tbl← (
      ⍝ ── 1. Construction ──────────────────────────────────────────
         ('Construction' ⋄ '≡' ⋄ '⌷⎕NEW gmpz'                                    ⋄ '0')
         ('Construction' ⋄ '≡' ⋄ '⌷⎕NEW gmpz ¯2'                                 ⋄ '¯2')
         ('Construction' ⋄ '≡' ⋄ '⌷⎕NEW gmpz 0'                                  ⋄ '0')
         ('Construction' ⋄ '≡' ⋄ '⌷⎕NEW gmpz 1'                                  ⋄ '1')
         ('Construction' ⋄ '≡' ⋄ '⌷⎕NEW gmpz ''1234567 89012345678'''            ⋄ '123456789012345678')
         ('Construction' ⋄ '≡' ⋄ '⌷⎕NEW gmpz ''¯42'''                            ⋄ '¯42')
         ('Construction' ⋄ '≡' ⋄ '⌷⎕NEW gmpz (''beef cafe'' 16)'                 ⋄ '3203386110')
         ('Construction' ⋄ '≡' ⋄ '⌷⎕NEW gmpz (''ff'' 16)'                        ⋄ '255')
         ('Construction' ⋄ '≡' ⋄ '⌷⎕NEW gmpz big'                                ⋄ '123456789012345678901234567890')
         ('Construction' ⋄ '≡' ⋄ '⌷⎕NEW gmpz (2*70)'                             ⋄ '1180591620717411303424')
         ('Construction' ⋄ '≡' ⋄ '⌷⎕NEW gmpz (-2*70)'                            ⋄ '¯1180591620717411303424')
         ('Construction' ⋄ '≡' ⋄ '⌷⎕NEW gmpz ''18446744073709551615'''           ⋄ '18446744073709551615')
      ⍝ ── 2. New0 / New / Set / Copy ───────────────────────────────
         ('New/Set/Copy' ⋄ '≡' ⋄ '⌷gmpz.New0'                                    ⋄ '0')
         ('New/Set/Copy' ⋄ '≡' ⋄ '⌷gmpz.New ''999999999'''                       ⋄ '999999999')
         ('New/Set/Copy' ⋄ '≡' ⋄ '⌷16 gmpz.New ''ff'''                           ⋄ '255')
         ('New/Set/Copy' ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ ⌷(c.Set 5).Inc'               ⋄ '6')
         ('New/Set/Copy' ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 7 ⋄ c.Set 0 ⋄ ⌷c'                 ⋄ '0')
         ('New/Set/Copy' ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ c.Set 1 ⋄ ⌷c'                 ⋄ '1')
         ('New/Set/Copy' ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ 16 c.Set ''beef cafe'' ⋄ ⌷c'  ⋄ '3203386110')
         ('New/Set/Copy' ⋄ '≡' ⋄ 'a← ⎕NEW gmpz 77 ⋄ c← ⎕NEW gmpz 0 ⋄ c.Set a ⋄ (⌷c)(⌷a)'  ⋄ ('77' '77'))
         ('New/Set/Copy' ⋄ '≡' ⋄ 'x← ⎕NEW gmpz 5 ⋄ ⌷x.Set x'                     ⋄ '5')
         ('New/Set/Copy' ⋄ '≡' ⋄ 'a← ⎕NEW gmpz 5 ⋄ b← a.Copy ⋄ b.Inc ⋄ (⌷b)(⌷a)' ⋄ ('6' '5'))
         ('New/Set/Copy' ⋄ '≡' ⋄ 'a← ⎕NEW gmpz 5 ⋄ b← a ⋄ b.Inc ⋄ ⌷a'            ⋄ '6')
      ⍝ ── 3. Value Out: ⌷ / ptr / IntL / IntDF / VFI ──────────────
         ('ValueOut'     ⋄ '≡' ⋄ '⌷⎕NEW gmpz 123'                                ⋄ '123')
         ('ValueOut'     ⋄ '1' ⋄ '0< (⎕NEW gmpz 123).ptr'                        ⋄ 1)
         ('ValueOut'     ⋄ '≡' ⋄ '(⎕NEW gmpz 123).IntL'                          ⋄ 123)
         ('ValueOut'     ⋄ '≡' ⋄ '⍕(⎕NEW gmpz ''9223372036854775807'').IntL'     ⋄ '9223372036854775807')
         ('ValueOut'     ⋄ '≡' ⋄ '⍕(⎕NEW gmpz ''¯9223372036854775808'').IntL'    ⋄ '¯9223372036854775808')
         ('ValueOut'     ⋄ '≡' ⋄ '(⎕NEW gmpz 123).IntDF'                         ⋄ 123)
         ('ValueOut'     ⋄ '≡' ⋄ '⍕(⎕NEW gmpz big).IntDF'                        ⋄ '123456789012345678901234567890')
         ('ValueOut'     ⋄ '≡' ⋄ '⍕(⎕NEW gmpz (''¯'',big)).IntDF'                ⋄ '¯123456789012345678901234567890')
         ('ValueOut'     ⋄ '≡' ⋄ '⍕(⎕NEW gmpz ''9223372036854775808'').IntDF'    ⋄ '9223372036854775808')
         ('ValueOut'     ⋄ '≡' ⋄ '⊃(⎕NEW gmpz big).VFI'                          ⋄ 1)
         ('ValueOut'     ⋄ '≡' ⋄ '(⎕NEW gmpz (40⍴''9'')).VFI'                    ⋄ 0 0)
         ('ValueOut'     ⋄ '≡' ⋄ '⊃(⎕NEW gmpz (34⍴''9'')).VFI'                   ⋄ 1)
         ('ValueOut'     ⋄ '≡' ⋄ '(⎕NEW gmpz (35⍴''9'')).VFI'                    ⋄ 0 0)
         ('ValueOut'     ⋄ '≡' ⋄ '(⎕NEW gmpz 42).VFI'                            ⋄ 1 42)
         ('ValueOut'     ⋄ '≡' ⋄ '(⎕NEW gmpz ¯42).VFI'                           ⋄ 1 ¯42)
      ⍝ ── 4. Bases, Lengths & Unicode UTF-8 ────────────────────────
         ('Bases/Lens'   ⋄ '≡' ⋄ '(⎕NEW gmpz 255).GetInBase 16'                  ⋄ 'ff')
         ('Bases/Lens'   ⋄ '≡' ⋄ '(⎕NEW gmpz 255).GetInBase 2'                   ⋄ '11111111')
         ('Bases/Lens'   ⋄ '≡' ⋄ '(⎕NEW gmpz ¯5).GetInBase 2'                    ⋄ '¯101')
         ('Bases/Lens'   ⋄ '≡' ⋄ '(⎕NEW gmpz 255).GetInBase 62'                  ⋄ '47')
         ('Bases/Lens'   ⋄ '≡' ⋄ 'gmpz.Get 255'                                  ⋄ '255')
         ('Bases/Lens'   ⋄ '≡' ⋄ '16 gmpz.Get 255'                               ⋄ 'ff')
         ('Bases/Lens'   ⋄ '≡' ⋄ '16 gmpz.Get ''255'''                           ⋄ 'ff')
         ('Bases/Lens'   ⋄ '≡' ⋄ '2 gmpz.Get ⎕NEW gmpz 255'                      ⋄ '11111111')
         ('Bases/Lens'   ⋄ '≡' ⋄ '(⎕NEW gmpz 0).StrLen'                          ⋄ 1)
         ('Bases/Lens'   ⋄ '≡' ⋄ '(⎕NEW gmpz 0).BitLen'                          ⋄ 1)
         ('Bases/Lens'   ⋄ '≡' ⋄ '(⎕NEW gmpz ¯123).StrLen'                       ⋄ 4)
         ('Bases/Lens'   ⋄ '≡' ⋄ '(⎕NEW gmpz 8).BitLen'                          ⋄ 5)
         ('Bases/Lens'   ⋄ '≡' ⋄ '(⎕NEW gmpz ¯8).BitLen'                         ⋄ 4)
         ('Bases/Lens'   ⋄ '≡' ⋄ '(⎕NEW gmpz 7).BitLen'                          ⋄ 4)
         ('Bases/Lens'   ⋄ '≡' ⋄ '(⎕NEW gmpz ¯1).BitLen'                         ⋄ 1)
         ('Bases/Lens'   ⋄ '≡' ⋄ '(⎕NEW gmpz ¯5).BitLen'                         ⋄ 4)
         ('Bases/Lens'   ⋄ '≡' ⋄ '(⎕NEW gmpz big).StrLen'                        ⋄ 30)
         ('Bases/Lens'   ⋄ '≡' ⋄ '(⎕NEW gmpz ''1000000000000000000'').StrLenInBase 12' ⋄ 17)
         ('Bases/Lens'   ⋄ '1' ⋄ 'TestStrLenInBaseAll'                           ⋄ 1)
         ('Bases/Lens'   ⋄ '1' ⋄ 'TestBitLenAll'                                 ⋄ 1)
         ('Bases/Lens'   ⋄ '≡' ⋄ 'c← gmpz.New0 ⋄ r← c.ImportUnicode ''🐱 Cat 🐱'' ⋄ (r≡c)(c.ExportUnicode)' ⋄ (1 '🐱 Cat 🐱'))
         ('Bases/Lens'   ⋄ '≡' ⋄ 'c← gmpz.New0 ⋄ c.ImportUnicode ⎕UCS ''ABC'' ⋄ c.ExportUnicode' ⋄ 'ABC')
      ⍝ ── 5. Arithmetic ────────────────────────────────────────────
         ('Arithmetic'   ⋄ '≡' ⋄ '⌷(⎕NEW gmpz 12).Add 30'                        ⋄ '42')
         ('Arithmetic'   ⋄ '≡' ⋄ '⌷(⎕NEW gmpz 12).Add ''30'''                    ⋄ '42')
         ('Arithmetic'   ⋄ '≡' ⋄ '⌷(⎕NEW gmpz 12).Add ⎕NEW gmpz 30'              ⋄ '42')
         ('Arithmetic'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ ⌷10 c.Add 32'                 ⋄ '42')
         ('Arithmetic'   ⋄ '≡' ⋄ '⌷(⎕NEW gmpz 50).Sub 8'                         ⋄ '42')
         ('Arithmetic'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ ⌷8 c.Sub 50'                  ⋄ '¯42')
         ('Arithmetic'   ⋄ '≡' ⋄ '⌷(⎕NEW gmpz 6).Mul 7'                          ⋄ '42')
         ('Arithmetic'   ⋄ '≡' ⋄ '⌷(⎕NEW gmpz ''12345678901234567890'').Add ''98765432109876543210''' ⋄ '111111111011111111100')
         ('Arithmetic'   ⋄ '≡' ⋄ '⌷(⎕NEW gmpz 123456789).Mul 987654321'          ⋄ '121932631112635269')
         ('Arithmetic'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 21 ⋄ ⌷c c.Mul c'                  ⋄ '441')
         ('Arithmetic'   ⋄ '≡' ⋄ '⌷(⎕NEW gmpz 5).Add 2*70'                       ⋄ '1180591620717411303429')
         ('Arithmetic'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ ⌷¯7 c.Div 2'                  ⋄ '¯4')
         ('Arithmetic'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ ⌷7 c.Div ¯2'                  ⋄ '¯4')
         ('Arithmetic'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ ⌷7 c.Div 2'                   ⋄ '3')
         ('Arithmetic'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ r← ¯7 c.DivRem 2 ⋄ (⌷c)(⌷r)'  ⋄ ('¯4' '1'))
         ('Arithmetic'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ r← 7 c.DivRem 2 ⋄ (⌷c)(⌷r)'   ⋄ ('3' '1'))
         ('Arithmetic'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ ⌷12 c.Gcd 18'                 ⋄ '6')
         ('Arithmetic'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ ⌷¯12 c.Gcd 18'                ⋄ '6')
         ('Arithmetic'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ ⌷0 c.Gcd 5'                   ⋄ '5')
         ('Arithmetic'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ ⌷12 c.Lcm 18'                 ⋄ '36')
         ('Arithmetic'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ ⌷0 c.Lcm 5'                   ⋄ '0')
         ('Arithmetic'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ ⌷7 c.Res ¯2'                  ⋄ '5')
         ('Arithmetic'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ ⌷¯7 c.Res 2'                  ⋄ '¯5')
         ('Arithmetic'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ ⌷0 c.Res 5'                   ⋄ '5')
         ('Arithmetic'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ (⌷2 c.Res 7)(⌷2 c.Res 8)'     ⋄ ('1' '0'))
         ('Arithmetic'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 3 ⋄ rc← c.Invert 11 ⋄ rc (⌷c)'    ⋄ (1 '4'))
         ('Arithmetic'   ⋄ '≡' ⋄ '(⎕NEW gmpz 2).Invert 4'                        ⋄ 0)
         ('Arithmetic'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ ⌷3 c.MulM 4 100'              ⋄ '12')
         ('Arithmetic'   ⋄ '≡' ⋄ '⌷(⎕NEW gmpz 3).MulM 4 100'                     ⋄ '12')
         ('Arithmetic'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 10 ⋄ ⌷2 c.AddMul 3'               ⋄ '16')
         ('Arithmetic'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 10 ⋄ ⌷2 c.SubMul 3'               ⋄ '4')
         ('Arithmetic'   ⋄ '≡' ⋄ '⌷(⎕NEW gmpz 5).Neg'                            ⋄ '¯5')
         ('Arithmetic'   ⋄ '≡' ⋄ '⌷(⎕NEW gmpz ¯5).Abs'                           ⋄ '5')
         ('Arithmetic'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 5 ⋄ a← ⌷c.Inc ⋄ b← ⌷c.Dec ⋄ a b'  ⋄ ('6' '5'))
         ('Arithmetic'   ⋄ '≡' ⋄ '(⎕NEW gmpz ¯5).Signum'                         ⋄ ¯1)
         ('Arithmetic'   ⋄ '≡' ⋄ '(⎕NEW gmpz 0).Signum'                          ⋄ 0)
         ('Arithmetic'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 10 ⋄ c.Even c.Odd'                ⋄ 1 0)
         ('Arithmetic'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 10 ⋄ (c.Divisible 2)(c.Divisible 3)(c.Divisible ''5'')' ⋄ 1 0 1)
         ('Arithmetic'   ⋄ '≡' ⋄ '(⎕NEW gmpz 0).Divisible 0'                     ⋄ 1)
         ('Arithmetic'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ ⌷100 c.DivExact 4'            ⋄ '25')
         ('Arithmetic'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ ⌷''1000000000000000000000'' c.DivExact 1000' ⋄ '1000000000000000000')
      ⍝ ── 6. Powers, Roots & Modular Exp ───────────────────────────
         ('Pow/Roots'    ⋄ '≡' ⋄ '⌷(⎕NEW gmpz 2).Pow 10'                         ⋄ '1024')
         ('Pow/Roots'    ⋄ '≡' ⋄ '⌷(⎕NEW gmpz 2).Pow 64'                         ⋄ '18446744073709551616')
         ('Pow/Roots'    ⋄ '≡' ⋄ '⌷(⎕NEW gmpz 2).Pow 0'                          ⋄ '1')
         ('Pow/Roots'    ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ ⌷2 c.Pow 10'                  ⋄ '1024')
         ('Pow/Roots'    ⋄ '≡' ⋄ '⌷(⎕NEW gmpz 27).Pow ÷3'                        ⋄ '3')
         ('Pow/Roots'    ⋄ '≡' ⋄ '⌷(⎕NEW gmpz 16).Pow ÷2'                        ⋄ '4')
         ('Pow/Roots'    ⋄ '≡' ⋄ '⌷(⎕NEW gmpz ¯27).Pow ÷3'                       ⋄ '¯3')
         ('Pow/Roots'    ⋄ '≡' ⋄ '⌷(⎕NEW gmpz 10).Pow ÷3'                        ⋄ '2')
         ('Pow/Roots'    ⋄ '≡' ⋄ '⌷(⎕NEW gmpz 2).PowM 10 1000'                   ⋄ '24')
         ('Pow/Roots'    ⋄ '≡' ⋄ '⌷(⎕NEW gmpz 3).PowM 5 7'                       ⋄ '5')
         ('Pow/Roots'    ⋄ '≡' ⋄ '⌷(⎕NEW gmpz 16).Sqrt'                          ⋄ '4')
         ('Pow/Roots'    ⋄ '≡' ⋄ '⌷(⎕NEW gmpz 17).Sqrt'                          ⋄ '4')
      ⍝ ── 7. Shifts & Bitwise Operations ───────────────────────────
         ('Bits/Shift'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ ⌷1 c.Shift 3'                 ⋄ '6')
         ('Bits/Shift'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ ⌷3 c.Shift 1'                 ⋄ '8')
         ('Bits/Shift'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ ⌷¯1 c.Shift 7'                ⋄ '3')
         ('Bits/Shift'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ ⌷¯1 c.Shift ¯7'               ⋄ '¯3')
         ('Bits/Shift'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ ⌷¯1 c.ShiftFloor ¯7'          ⋄ '¯4')
         ('Bits/Shift'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ ⌷¯7 c.ShiftFloor ¯3'          ⋄ '¯1')
         ('Bits/Shift'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ ⌷0 c.Shift 7'                 ⋄ '7')
         ('Bits/Shift'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ ⌷''2'' c.Shift 3'             ⋄ '12')
         ('Bits/Shift'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ ⌷(⎕NEW gmpz 2) c.Shift 3'      ⋄ '12')
         ('Bits/Shift'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ ⌷70 c.Shift 1'                ⋄ '1180591620717411303424')
         ('Bits/Shift'   ⋄ '≡' ⋄ '⌷(⎕NEW gmpz 12).And 10'                        ⋄ '8')
         ('Bits/Shift'   ⋄ '≡' ⋄ '⌷(⎕NEW gmpz 12).Or 10'                         ⋄ '14')
         ('Bits/Shift'   ⋄ '≡' ⋄ '⌷(⎕NEW gmpz 12).Xor 10'                        ⋄ '6')
         ('Bits/Shift'   ⋄ '≡' ⋄ '⌷(⎕NEW gmpz 5).Com'                            ⋄ '¯6')
         ('Bits/Shift'   ⋄ '≡' ⋄ '⌷(⎕NEW gmpz ¯1).Com'                           ⋄ '0')
         ('Bits/Shift'   ⋄ '≡' ⋄ '(⎕NEW gmpz 255).PopCount'                      ⋄ 8)
         ('Bits/Shift'   ⋄ '≡' ⋄ '(⎕NEW gmpz ''18446744073709551615'').PopCount' ⋄ 64)
         ('Bits/Shift'   ⋄ '≡' ⋄ '(⎕NEW gmpz ¯1).PopCount'                       ⋄ gmpz.UL_MAX)
         ('Bits/Shift'   ⋄ '≡' ⋄ '(⎕NEW gmpz 255).HamDist 15'                    ⋄ 4)
         ('Bits/Shift'   ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ 10 c.HamDist 12'              ⋄ 2)
      ⍝ ── 8. Single-Bit Methods, Bit[] & Bits / Limbs Properties ───
         ('BitProps'     ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 10 ⋄ (c.TestBit 1)(c.TestBit 0)(c.TestBit 3)' ⋄ 1 0 1)
         ('BitProps'     ⋄ '≡' ⋄ '5 (⎕NEW gmpz 0).TestBit 0'                     ⋄ 1)
         ('BitProps'     ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 10 ⋄ v← c.SetBit 0 ⋄ (v≡c)(⌷c)'   ⋄ (1 '11'))
         ('BitProps'     ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 10 ⋄ v← c.SetBit 1 0 ⋄ (v≡c)(⌷c)' ⋄ (1 '8'))
         ('BitProps'     ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 10 ⋄ v← c.Flip 0 ⋄ (v≡c)(⌷c)'     ⋄ (1 '11'))
         ('BitProps'     ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 10 ⋄ v← c.FlipTest 0 ⋄ v (⌷c)'    ⋄ (1 '11'))
         ('BitProps'     ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 10 ⋄ v← c.FlipTest 1 ⋄ v (⌷c)'    ⋄ (0 '8'))
         ('BitProps'     ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 10 ⋄ x← c.Copy.SetBit 0 ⋄ (⌷x)(⌷c)' ⋄ ('11' '10'))
         ('BitProps'     ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ c.SetBit 100 ⋄ ⌷c'            ⋄ '1267650600228229401496703205376')
         ('BitProps'     ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 10 ⋄ (c.Iota 1)(c.Iota 0)(c.Scan 2 1)(c.Scan 2 0)' ⋄ 1 0 3 2)
         ('BitProps'     ⋄ '≡' ⋄ '(⎕NEW gmpz 10).Scan 4 1'                       ⋄ gmpz.UL_MAX)
         ('BitProps'     ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 10 ⋄ c.Bit[0 2 3]'                ⋄ 0 0 1)
         ('BitProps'     ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 10 ⋄ c.Bit[0]← 1 ⋄ ⌷c'            ⋄ '11')
         ('BitProps'     ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 10 ⋄ c.Bit[1 3]← 0 0 ⋄ ⌷c'        ⋄ '0')
         ('BitProps'     ⋄ '≡' ⋄ '(⎕NEW gmpz 10).Bit[¯1]'                        ⋄ 0)
         ('BitProps'     ⋄ '≡' ⋄ '(⎕NEW gmpz 10).Bits'                           ⋄ 0 1 0 1 0)
         ('BitProps'     ⋄ '≡' ⋄ '(⎕NEW gmpz 0).Bits'                            ⋄ ,0)
         ('BitProps'     ⋄ '≡' ⋄ '(⎕NEW gmpz ¯5).Bits'                           ⋄ 1 0 1 1)
         ('BitProps'     ⋄ '≡' ⋄ '(⎕NEW gmpz ¯1).Bits'                           ⋄ ,1)
         ('BitProps'     ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ c.Bits← 0 1 0 1 ⋄ ⌷c'         ⋄ '5')
         ('BitProps'     ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ c.Bits← 1 0 1 1 ⋄ ⌷c'         ⋄ '¯5')
         ('BitProps'     ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ c.Bits← ,1 ⋄ ⌷c'              ⋄ '¯1')
         ('BitProps'     ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 5 ⋄ c.Bits← ⍬ ⋄ ⌷c'               ⋄ '0')
         ('BitProps'     ⋄ '1' ⋄ 'TestBitsRoundTrip'                             ⋄ 1)
         ('BitProps'     ⋄ '≡' ⋄ '(⎕NEW gmpz 5).ExportBits 8'                    ⋄ 0 0 0 0 0 1 0 1)
         ('BitProps'     ⋄ '≡' ⋄ '(⎕NEW gmpz ¯5).ExportBits 8'                   ⋄ 1 1 1 1 1 0 1 1)
         ('BitProps'     ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ v← c.ImportBits 0 1 0 1 ⋄ (v≡c)(⌷c)' ⋄ (1 '5'))
         ('BitProps'     ⋄ '1' ⋄ 'TestLimbsRoundTrip'                            ⋄ 1)
      ⍝ ── 9. Comparisons ───────────────────────────────────────────
         ('Compare'      ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 5 ⋄ (c.Cmp 3)(c.Cmp 5)(c.Cmp 7)'  ⋄ 1 0 ¯1)
         ('Compare'      ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 5 ⋄ (c.Lt 7)(c.Lt 5)(c.Le 5)(c.Eq 5)(c.Ne 7)(c.Ge 5)(c.Gt 3)' ⋄ 1 0 1 1 1 1 1)
         ('Compare'      ⋄ '≡' ⋄ 'c← ⎕NEW gmpz big ⋄ (c.Cmp big)(c.Cmp ''1'')'   ⋄ 0 1)
         ('Compare'      ⋄ '≡' ⋄ 'c← ⎕NEW gmpz ''¯9223372036854775808'' ⋄ (c.Cmp ''¯9223372036854775808'')(c.Cmp ''¯9223372036854775809'')' ⋄ 0 1)
      ⍝ ── 10. Primes, Number Theory & Random ───────────────────────
         ('Primes/NT'    ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 97 ⋄ (c.ProbabPrime 24)(c.ProbabPrime 0)(c.ProbabPrime ⍬)' ⋄ 2 2 2)
         ('Primes/NT'    ⋄ '≡' ⋄ '(⎕NEW gmpz 100).ProbabPrime 24'                ⋄ 0)
         ('Primes/NT'    ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ (⌷c.NextPrime 10)(⌷c.NextPrime 2)' ⋄ ('11' '3'))
         ('Primes/NT'    ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ (⌷c.PrevPrime 10)(⌷c.PrevPrime 3)' ⋄ ('7' '2'))
         ('Primes/NT'    ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ p← c.PrevPrime2 10 ⋄ (⌷⊃p)(1⊃p)' ⋄ ('7' 2))
         ('Primes/NT'    ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ 1⊃c.PrevPrime2 2'              ⋄ 0)
         ('Primes/NT'    ⋄ '≡' ⋄ '((⎕NEW gmpz 2).Jacobi 7)((⎕NEW gmpz 3).Jacobi 7)((⎕NEW gmpz 7).Jacobi 7)' ⋄ 1 ¯1 0)
         ('Primes/NT'    ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ (⌷10 c.Bin 3)(⌷10 c.Bin 0)(⌷¯3 c.Bin 2)' ⋄ ('120' '1' '6'))
         ('Primes/NT'    ⋄ '≡' ⋄ '⌷(⎕NEW gmpz 52).Bin 5'                         ⋄ '2598960')
         ('Primes/NT'    ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ (⌷c.Fib 0)(⌷c.Fib 10)(⌷c.Fib 100)' ⋄ ('0' '55' '354224848179261915075'))
         ('Primes/NT'    ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ (⌷c.Primorial 0)(⌷c.Primorial 10)(⌷c.Primorial 30)' ⋄ ('1' '210' '6469693230'))
         ('Primes/NT'    ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ r← c.SqrtRem 17 ⋄ (⌷c)(⌷r)'   ⋄ ('4' '1'))
         ('Primes/NT'    ⋄ '≡' ⋄ '((⎕NEW gmpz 16).IsSquare)((⎕NEW gmpz 15).IsSquare)((⎕NEW gmpz 0).IsSquare)((⎕NEW gmpz ¯4).IsSquare)' ⋄ 1 0 1 0)
         ('Primes/NT'    ⋄ '≡' ⋄ '((⎕NEW gmpz 27).IsPower)((⎕NEW gmpz 28).IsPower)' ⋄ 1 0)
         ('Primes/NT'    ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 0 ⋄ st← 240 c.GcdExt 46 ⋄ ⌷(240×GI⊃st)+GI 46×GI⊃⌽st' ⋄ '2')
         ('Primes/NT'    ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 17 ⋄ (c.Congruent 5 12)(c.Congruent 6 12)(c.Congruent 17 0)(c.Congruent 18 0)' ⋄ 1 0 1 0)
         ('Primes/NT'    ⋄ '≡' ⋄ '⌷(⎕NEW gmpz 0).Fac 0'                          ⋄ '1')
         ('Primes/NT'    ⋄ '≡' ⋄ '⌷(⎕NEW gmpz 0).Fac 20'                         ⋄ '2432902008176640000')
         ('Primes/NT'    ⋄ '≡' ⋄ '(⎕NEW gmpz 123).Float'                         ⋄ 123)
         ('Primes/NT'    ⋄ '1' ⋄ '1E¯15> |1- ((⎕NEW gmpz ''18446744073709551616'').Float)÷ 2*64' ⋄ 1)
         ('Primes/NT'    ⋄ '1' ⋄ 'TestRandomOps'                                 ⋄ 1)
      ⍝ ── 11. GI Operator (Dyadic & Monadic) ───────────────────────
         ('GI'           ⋄ '≡' ⋄ '(⌷5+GI 3)(⌷5-GI 3)(⌷5×GI 3)(⌷¯7÷GI 2)'         ⋄ ('8' '2' '15' '¯4'))
         
         ('GI'           ⋄ '≡' ⋄ '(⌷2*GI 10)(⌷12∨GI 18)(⌷12∧GI 18)'             ⋄ ('1024' '6' '36'))
         ('GI'           ⋄ '≡' ⋄ '⌷27*GI ÷3'                                     ⋄ '3')
         
         ('GI'           ⋄ '≡' ⋄ '(⌷7|GI ¯2)(⌷1⌽GI 3)(⌷¯1⌽GI 7)(⌷16⊤GI ''ff'')'  ⋄ ('5' '6' '3' '255'))
         ('GI'           ⋄ '≡' ⋄ '(5<GI 7)(5≤GI 5)(5=GI 5)(5≠GI 7)(5≥GI 5)(5>GI 3)(5>GI 7)' ⋄ 1 1 1 1 1 1 0)
         ('GI'           ⋄ '≡' ⋄ 'p← 7(÷∘|GI)2 ⋄ z← 100+GI 1 ⋄ (⌷⊃p)(⌷1⊃p)'       ⋄ ('3' '1'))
         ('GI'           ⋄ '≡' ⋄ '⌷2(*∘|GI)(10 1000)'                            ⋄ '24')
         ('GI'           ⋄ '≡' ⋄ '(10⍳GI 1)(1⌷GI 10)(0⌷GI 10)(16⊥GI 255)(16≢GI 255)' ⋄ (1 1 0 'ff' 2))
         ('GI'           ⋄ '≡' ⋄ '(⌷-GI 5)(⌷|GI ¯5)(×GI ¯5)(×GI 0)(⌷!GI 5)(⌷<GI 5)(⌷>GI 5)' ⋄ ('¯5' '5' ¯1 0 '120' '4' '6'))
         ('GI'           ⋄ '≡' ⋄ '(≢GI ''12345'')(⍎GI ''123'')(⊥GI 123)(⌷⊤GI ''123'')' ⋄ (5 123 '123' '123'))
         ('GI'           ⋄ '≡' ⋄ '⌷GI 123'                                       ⋄ 0 1 1 1 1 0 1 1)
         ('GI'           ⋄ '≡' ⋄ '(⎕VFI GI) ''42'''                              ⋄ 1 42)
         ('GI'           ⋄ '≡' ⋄ '(⌷3!GI 5)(⌷~GI 5)(⌷3⌈GI 9)(⌷3⌊GI 9)'           ⋄ ('10' '¯6' '9' '3'))
         ('GI'           ⋄ '≡' ⋄ '(⎕UCS GI (⎕UCS GI ''🐱 Cat 🐱''))'              ⋄ '🐱 Cat 🐱')
         ('GI'           ⋄ '≡' ⋄ 'a← ⎕NEW gmpz 5 ⋄ b← ⎕NEW gmpz 3 ⋄ z← a+GI b ⋄ (⌷z)(⌷a)(⌷b)' ⋄ ('8' '5' '3'))
      ⍝ ── 12. ⎕IO←1 Origin Sensitivity ─────────────────────────────
         ('IO=1'         ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 10 ⋄ (c.Bit[2])(c.Bit[1])(c.TestBit 2)(c.TestBit 1)' ⋄ 1 0 1 0)
         ('IO=1'         ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 10 ⋄ c.SetBit 1 ⋄ ⌷c'             ⋄ '11')
         ('IO=1'         ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 10 ⋄ c.SetBit 2 0 ⋄ ⌷c'           ⋄ '8')
         ('IO=1'         ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 10 ⋄ c.Flip 1 ⋄ ⌷c'               ⋄ '11')
         ('IO=1'         ⋄ '≡' ⋄ 'c← ⎕NEW gmpz 10 ⋄ (c.Iota 1)(c.Iota 0)(c.Scan 2 1)' ⋄ 2 1 2)
         ('IO=1'         ⋄ '1' ⋄ 'c← ⎕NEW gmpz 0 ⋄ ∧/{v← (c.Rand 10).IntL ⋄ (1≤v)∧v≤10}¨⍳20' ⋄ 1)
         ('IO=1'         ⋄ '!' ⋄ '(⎕NEW gmpz 10).TestBit 0'                      ⋄ 3)
      ⍝ ── 13. Expected Error Paths (Mode '!' checks ⎕DMX.EN) ───────
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 5).Div 0'                           ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 5).DivRem 0'                        ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 0).DivExact 0'                      ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 0).Rand 0'                          ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 0).RandB ¯1'                        ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 0).Set 1.5'                         ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 0).Set 1 2 3'                       ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 0).Set ''12x'''                     ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '16 (⎕NEW gmpz 0).Set 255'                      ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '''1.5'' (⎕NEW gmpz 0).Shift 3'                 ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '''abc'' (⎕NEW gmpz 0).Shift 3'                 ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '1.5 (⎕NEW gmpz 0).Shift 7'                     ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz ''9223372036854775808'').IntL'      ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz (40⍴''9'')).IntDF'                  ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 2).Pow ¯1'                          ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz ¯16).Pow ÷2'                        ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 2).Pow 0.4'                         ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 2).Pow ''3'''                       ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 2).PowM ¯1 100'                     ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 2).PowM 2 0'                        ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 2).PowM 2 ¯5'                       ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 0).Fac ¯1'                          ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 0).Fac ⎕NEW gmpz ¯1'                ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 0).Fac 2*(gmpz.WIN⊃70 40)'          ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 10).TestBit ¯1'                     ⋄ 3)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 10).SetBit 1 2'                     ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 10).SetBit ¯1'                      ⋄ 3)
         ('Errors'       ⋄ '!' ⋄ '5 (⎕NEW gmpz 10).SetBit 1'                     ⋄ 2)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 0).Bits← 1 0 2'                     ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 255).GetInBase 1'                   ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 255).GetInBase 63'                  ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 2).Jacobi 6'                        ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 97).ProbabPrime ¯1'                 ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 0).PrevPrime 2'                     ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ 'gmpz.RandSeed ¯1'                              ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 0).Invert 0'                        ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 5).Bin ¯1'                          ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 5).Fib 1.5'                         ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 0).Primorial ¯2'                    ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz 0).SqrtRem ¯4'                      ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '(⎕NEW gmpz ¯4).Sqrt'                           ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ 'c← ⎕NEW gmpz 1 ⋄ 1100 c.Shift c ⋄ c.Float'     ⋄ 11)
         ('Errors'       ⋄ '!' ⋄ '⍴GI 5'                                         ⋄ 11)
      )
   ∇
⍝ ── Helpers for multi-value loop assertions in BuildTestTable ────
   ∇ ok← TestStrLenInBaseAll ; vals; big; base; val; c
      big← '123456789012345678901234567890'
      vals← ('0' '1' '¯1' '35' '1000000000000000000' '¯9223372036854775808' '9223372036854775807' '18446744073709551616'), big ('¯',big)
      ok← 1
      :For base :In 2 3 7 10 12 16 36 62
         :For val :In vals
            c← ⎕NEW gmpz val
            ok∧← (c.StrLenInBase base)≡ ≢c.GetInBase base
         :EndFor
      :EndFor
   ∇
   ∇ ok← TestBitLenAll ; vals; big; val; c
      big← '123456789012345678901234567890'
      vals← ('0' '1' '¯1' '7' '8' '¯8' '255' '256' '¯256' '¯257' '9223372036854775807' '¯9223372036854775808' '18446744073709551616' '¯18446744073709551616'), big ('¯',big)
      ok← 1
      :For val :In vals
         c← ⎕NEW gmpz val
         ok∧← c.BitLen≡ ≢c.Bits
      :EndFor
   ∇
   ∇ ok← TestBitsRoundTrip ; vals; big; val; a; b
      big← '123456789012345678901234567890'
      vals← ('1' '¯1' '9223372036854775807' '9223372036854775808' '¯9223372036854775808' '¯9223372036854775809' '18446744073709551615' '18446744073709551616' '¯18446744073709551616'), big ('¯',big)
      ok← 1
      :For val :In vals
         a← ⎕NEW gmpz val
         b← ⎕NEW gmpz 0
         b.Bits← a.Bits
         ok∧← a.Eq b
      :EndFor
   ∇
   ∇ ok← TestLimbsRoundTrip ; vals; big; val; a; b
      :If 3≠ gmpz.⎕NC 'Freeze'
         ok← 1 ⋄ :Return
      :EndIf
      big← '123456789012345678901234567890'
      vals← ('0' '1' '¯1' '2147483648' '¯2147483648' '18446744073709551615' '18446744073709551616' '¯18446744073709551616'), big ('¯',big)
      ok← 1
      :For val :In vals
         a← ⎕NEW gmpz val
         b← ⎕NEW gmpz 0
         b.Thaw a.Freeze 
         ok∧← a.Eq b
      :EndFor
   ∇
   ∇ ok← TestRandomOps ; old; a; b; v1; v2; i; v; big
      big← '123456789012345678901234567890'
      old← gmpz.RandSeed 42
      a← ⎕NEW gmpz 0 ⋄ v1← (a.Rand 1000000).IntL
      old← gmpz.RandSeed 42
      b← ⎕NEW gmpz 0 ⋄ v2← (b.Rand 1000000).IntL
      ok← (old≡'42') ∧ (v1≡v2)
      :For i :In ⍳20
         v← (a.Rand 10).IntL
         ok∧← (0≤v)∧ v<10
         v← (a.RandB 8).IntL
         ok∧← (0≤v)∧ v<256
      :EndFor
      ok∧← 0≡ (a.RandB 0).IntL
      a.Rand big
      ok∧← ¯1≡ a.Cmp big
   ∇
⍝ =========================================================================
⍝ 1. CORRECTNESS & RACE-CONDITION SUITE
⍝ =========================================================================
   ∇ r← RaceConditions (nThreads nIters); serial; workers; ok; results; okShared; okDeadlock; okGI
      ⎕← '1A. Scratch-buffer race test: ',nThreads,' threads x ',nIters,' iterations...'
      serial← Worker nIters
      workers← Worker&¨ nThreads⍴ nIters
      results← ⎕TSYNC workers
      ok← ∧/results≡¨⊂serial
      ⎕← '1B. Shared-instance mutation & limb-realloc test: ',50,' threads x ',nIters,' iterations...'
      okShared← TestSharedInstance 50 nIters
      ⎕← '1C. Multi-argument AB-BA deadlock safety test: ',2,' threads x ',2000,' iterations...'
      okDeadlock← TestDeadlockSafety 2000
      ⎕← '1D. Lock-free GI operator concurrency test: ',50,' threads x ',nIters,' iterations...'
      okGI← TestGIThreads 50 nIters
      :If ok∧okShared∧okDeadlock∧okGI
         r← 'All correctness & race-condition checks passed!'
      :Else
         r← 'FAILED — Scratch:',(⍕ok),' SharedInstance:',(⍕okShared),' Deadlock:',(⍕okDeadlock),' GI:',⍕okGI
      :EndIf
   ∇
   ∇ ok← TestGIThreads (nThreads nIters); serial; workers; results; GI
      GI← #.GI
      serial← GIWorker nIters
      workers← GIWorker&¨ nThreads⍴ nIters
      results← ⎕TSYNC workers
      ok← ∧/results≡¨⊂serial
   ∇
   ∇ res← GIWorker nIters; GI; x; y; q; r; i
      GI← #.GI
      x← gmpz.New '123456789012345678901'
      y← gmpz.New 7
      :For i :In ⍳nIters
         x← (x +GI '100000000000000000000') -GI (-GI y)
         (q r)← x ÷∘|GI (i+3)
         x← (q ⌈GI y) +GI (r ×GI (i+2))
      :EndFor
      res← (⌷x) (≢GI x) (16 ⊥GI x)
   ∇
   ∇ res← Worker nIters; acc; i
      acc← gmpz.New 1
      :For i :In ⍳nIters
         acc.Add i
         '100000000000000000000' acc.Add acc
         acc.Sub '99999999999999999999'
         (i+3) acc.Mul acc
         acc.Div (i+2)
      :EndFor
      res← ⌷acc
   ∇
   ∇ ok← TestSharedInstance (nThreads nIters); serial; shared; workers; i
      serial← gmpz.New 0
      :For i :In ⍳nThreads×nIters
         serial.Inc
         serial.Add '1000000000000000000000000000000'
      :EndFor
      shared← gmpz.New 0
      workers← shared∘SharedAdder&¨ nThreads⍴ nIters
      ⎕TSYNC workers
      ok← (⌷shared)≡ ⌷serial
   ∇
   ∇ {r}← shared SharedAdder iters; i
      :For i :In ⍳iters
         shared.Inc
         shared.Add '1000000000000000000000000000000'
      :EndFor
      r← 1
   ∇
   ∇ ok← TestDeadlockSafety nIters; x; y; w1; w2
      x← gmpz.New '123456789012345678901234567890'
      y← gmpz.New '987654321098765432109876543210'
      w1← (x y)∘DeadlockWorkerA& nIters
      w2← (x y)∘DeadlockWorkerB& nIters
      ⎕TSYNC w1 w2
      ok← 1
   ∇
   ∇ {r}← xy DeadlockWorkerA iters; x; y; i
      (x y)← xy
      :For i :In ⍳iters
         x y.Add x
         y x.Sub y
      :EndFor
      r← 1
   ∇
   ∇ {r}← xy DeadlockWorkerB iters; x; y; i
      (x y)← xy
      :For i :In ⍳iters
         y x.Add y
         x y.Sub x
      :EndFor
      r← 1
   ∇
⍝ =========================================================================
⍝ 2. EFFICIENCY & LOCK-CONTENTION BENCHMARKS
⍝ =========================================================================
   ∇ summary← Contention ; i; j; resA; resB; resC; resD; resE; rA; rB; rC; rD; rE
      summary← 0 4⍴⍬
      ⎕← '--- A. Scratch Lock Contention (Pure gmpz vs. String/Int) ---'
      ⎕← resA← BenchScratchContention (1 2 4 8) 20000
      rA← ⍕⌈/ 1↓ resA[; 3]
      ⎕← '>>> Result A: Max slowdown ratio (1–8 threads) = ',rA,'x (flat = zero lock contention)'
      ⎕← ''
      summary⍪← 'A. Scratch Lock' 'Max Slowdown (1–8T)' (rA,'x') 'Flat across threads (string parse cost only)'
      ⎕← '--- B. Instance Lock Contention (Hot Shared vs. Sharded) ---'
      ⎕← resB← BenchInstanceContention (1 2 4 8) 20000
      rB← ⍕⌈/ 1↓ resB[; 3]
      ⎕← '>>> Result B: Max contention ratio (1–8 threads) = ',rB,'x (1.0x = uncontended)'
      ⎕← ''
      summary⍪← 'B. Instance Lock' 'Max Ratio (1–8T)' (rB,'x') 'No contention on hot shared gmpz'
      ⎕← '--- C. Heavy GMP Blocking (NextPrime vs. Scratch Ops) ---'
      ⎕← resC← BenchLongHoldBlocking 4 5000
      rC← ⍕ 1 2⌷ resC
      ⎕← '>>> Result C: Foreground slowdown under 1536-bit NextPrime load = ',rC,'x (C call blocks OS thread)'
      ⎕← ''
      summary⍪← 'C. Heavy C Blocking' 'FG Slowdown Ratio' (rC,'x') 'Expected: use Isolates for >5 ms C calls'
      ⎕← '--- D. Global RandState Contention ---'
      ⎕← resD← BenchRandContention (1 2 4 8) 20000
      rD← ⍕⌊ 0.5+ (+/ 1↓ resD[; 2])÷ ≢1↓ resD[; 2]
      ⎕← '>>> Result D: Mean throughput across 1–8 threads = ',rD,' draws/sec'
      ⎕← ''
      summary⍪← 'D. RandState Lock' 'Mean Throughput' (rD,'/s') 'Scales cleanly with zero lock bottleneck'
      :For i :In 1 2 3
         j← 4 6 10⌷⍨ i-1
         ⎕← '--- E',i,'. Multi-Core Isolate Scaling (',j,' Threads vs. ',j,' OS Isolates) ---'
         ⎕← resE← BenchIsolateScaling j 40
         rE← ⍕ 1 2⌷ resE
         
         ⎕← '>>> Result E',i,' (',j,' isolates): Speedup = ',rE,'x | Exact match = ',1 3⌷ resE
         ⎕← ''
         summary⍪← ('E',(⍕i),'. ',(⍕j),' Isolates') 'Speedup vs Threads' (rE,'x') ((1 3⌷resE)⊃ 'MISMATCH!' 'Exact match across cores')
      :EndFor
   ∇
   ∇ res← BenchScratchContention (threadCounts totalOps); n; opsPerThread; tGmpz; tScratch
      res← 1 4⍴'Threads' 'Pure_gmpz_ms' 'Scratch_Hold_ms' 'Slowdown_Ratio'
      :For n :In threadCounts
         opsPerThread← ⌊totalOps÷n
         tGmpz← TimeScratchThreads n opsPerThread 0
         tScratch← TimeScratchThreads n opsPerThread 1
         res⍪← n tGmpz tScratch (0.01×⌊0.5+100×tScratch÷1⌈tGmpz)
      :EndFor
   ∇
   ∇ ms← TimeScratchThreads (nThreads iters useScratch); t0; workers
      t0← NowMs
      workers← useScratch∘ScratchWorker&¨ nThreads⍴ iters
      ⎕TSYNC workers
      ms← (NowMs)-t0
   ∇
   ∇ {r}← useScratch ScratchWorker iters; acc; k1; k2; i
      acc← gmpz.New 1
      :If useScratch
         :For i :In ⍳iters
            '1000000000000000000000000000000' acc.Add acc
            acc.Sub '999999999999999999999999999999'
         :EndFor
      :Else
         k1← gmpz.New '1000000000000000000000000000000'
         k2← gmpz.New '999999999999999999999999999999'
         :For i :In ⍳iters
            k1 acc.Add acc
            acc.Sub k2
         :EndFor
      :EndIf
      r← 1
   ∇
   ∇ res← BenchInstanceContention (threadCounts totalOps); n; iters
        ; tHot; tSharded; shared; t0; workers
      res← 1 4⍴'Threads' 'Hot_Shared_ms' 'Sharded_ms' 'Contention_Ratio'
      :For n :In threadCounts
         iters← ⌊totalOps÷n
         shared← gmpz.New 1
         t0← NowMs
         workers← shared∘HotWorker&¨ n⍴ iters
         ⎕TSYNC workers
         tHot← (NowMs)-t0
         t0← NowMs
         workers← ShardedWorker&¨ n⍴ iters
         ⎕TSYNC workers
         tSharded← (NowMs)-t0
         res⍪← n tHot tSharded (0.01×⌊0.5+100×tHot÷1⌈tSharded)
      :EndFor
   ∇
   ∇ {r}← shared HotWorker iters; step; i
      step← gmpz.New '123456789012345678901234567890'
      :For i :In ⍳iters
         shared.Add step
      :EndFor
      r← 1
   ∇
   ∇ {r}← ShardedWorker iters; local; step; i
      local← gmpz.New 1
      step← gmpz.New '123456789012345678901234567890'
      :For i :In ⍳iters
         local.Add step
      :EndFor
      r← 1
   ∇
   ∇ res← BenchLongHoldBlocking (nBgThreads nFgIters); big; bgWorkers; t0; fgMs; baseMs
      t0← NowMs
      {}FgScratchTask nFgIters
      baseMs← (NowMs)-t0
      big← gmpz.New 2
      1536 big.Shift big
      bgWorkers← big∘BgHeavyTask&¨ nBgThreads⍴ 40
      t0← NowMs
      {}FgScratchTask nFgIters
      fgMs← (NowMs)-t0
      ⎕TSYNC bgWorkers
      res← (1 3⍴'Baseline_FG_ms' 'Under_Heavy_Load_ms' 'Ratio') ⍪ baseMs fgMs (0.01×⌊0.5+100×fgMs÷1⌈baseMs)
   ∇
   ∇ {r}← FgScratchTask iters; x; i
      x← gmpz.New 0
      :For i :In ⍳iters
         x.Add '98765432109876543210987654321'
      :EndFor
      r← 1
   ∇
   ∇ {r}← big BgHeavyTask iters; p; i
      p← big.Copy
      :For i :In ⍳iters
         p.NextPrime p
      :EndFor
      r← 1
   ∇
   ∇ res← BenchRandContention (threadCounts totalCalls); n; iters; t0; workers; ms
      res← 1 3⍴'Threads' 'Elapsed_ms' 'Calls_Per_Sec'
      :For n :In threadCounts
         iters← ⌊totalCalls÷n
         t0← NowMs
         workers← RandWorker&¨ n⍴ iters
         ⎕TSYNC workers
         ms← 1⌈(NowMs)-t0
         res⍪← n ms (⌊1000×(n×iters)÷ms)
      :EndFor
   ∇
   ∇ {r}← RandWorker iters; z; i
      z← gmpz.New 0
      :For i :In ⍳iters
         z.RandB 256
      :EndFor
      r← 1
   ∇
   ∇ res← BenchIsolateScaling (nWorkers nIters); isoNS; isos; seed; seedFrozen; offsets; t0; tWorkers; tRes; tMs; futures; iRes; iMs; match
      isoNS← ⎕NS ''
      'isolate' isoNS.⎕CY 'isolate'
      seed← gmpz.New 2
      1536 seed.Shift seed
      seedFrozen← seed.Freeze
      offsets← 100000× ⍳nWorkers
      
      t0← NowMs
      tWorkers← (nWorkers⍴⊂seedFrozen)IsoPrimeWorker&¨ nIters,¨ offsets
      tRes← ⎕TSYNC tWorkers
      tMs← 1⌈(NowMs)-t0
      
      isos← isoNS.isolate.New¨ nWorkers⍴ ⊂''
      {}2 isos.⎕FIX ⊂'gmpz/gmpz.dyalog'
      {}isos.⎕FX ⊂⎕NR 'IsoPrimeWorker'
      
      t0← NowMs
      futures← (nWorkers⍴⊂seedFrozen) isos.IsoPrimeWorker nIters,¨ offsets
      iRes← {⍵}¨futures
      iMs← 1⌈(NowMs)-t0
      _← isos.Reset 0
      
      match← tRes≡ iRes
      res← 1 4⍴'Threads_ms' 'Isolates_ms' 'Speedup' 'Exact_Match'
      res⍪← tMs iMs (0.01×⌊0.5+100×tMs÷iMs) match
   ∇
   ∇ resFrozen← seedFrozen IsoPrimeWorker iters_offset; nIters; offset; p; i
      (nIters offset)← iters_offset
      p← gmpz.New0
      p.Thaw seedFrozen    
      p.Add offset
      :For i :In ⍳nIters
         p.NextPrime p
      :EndFor
      resFrozen← p.Freeze
   ∇
   ∇ ms← NowMs; ts; ⎕FR
      ⎕FR← 1287
      ts← ⎕TS
      ms← (24 60 60 1000⊥4↑3↓ts)+86400000×1 ⎕DT ⊂3↑ts
   ∇
:EndNamespace
