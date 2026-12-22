∇ r←∆FTests;⎕IO;⎕ML;⎕PP;⎕FR;rows;row;id;section;kind;code;expected;expRows;got;gotMat;gotRows;pass;fail;skip;total;fails;skips;errMsg;ok;Trim;_;line;f;n;nPi;names;scores;Ave;tempC;name;age;C2F;a;bL;bR;sun_core;iv;cv;t;T;T2;T3;T4;lastNm;firstNm;MI;street;city;state;p;s
⍝ Test — test suite for the ∆F v0.6.0 README examples.
⍝
⍝ Prerequisite: ∆F is already loaded and callable as ∆F (for example
⍝ ]load ∆F -target=⎕SE), Dyalog 20+ (21 for the `T/`D rows).  This
⍝ function does not load or reload ∆F: reloading would discard the
⍝ session library.  Fix this file, then call:  Test
⍝
⍝ One tabular row per README code example, in README order:
⍝   (id  section  kind  code  expected)
⍝ code is executed with ⍎ in this function's environment, so the
⍝ examples' variables (n, names, a, t, ...) are locals declared
⍝ above and do not leak into the calling namespace.  Rows run in
⍝ order and some are stateful on purpose: the £.ctr rows count
⍝ 1, 2, 3, and the £ rows leave sieve/to/pco/hex/ctr and
⍝ brandNew∆FTest in the session library, as the examples do.
⍝ The £.hex, £.sieve/to and £.pco rows need the dfns workspace
⍝ reachable by the library search path, as in the README.
⍝
⍝ kind:
⍝   'run'   code must return the character matrix in expected
⍝           (a vector of row vectors).  Comparison trims trailing
⍝           blanks from each row, since printed README output
⍝           cannot show them; leading and internal blanks and
⍝           the row count must match exactly.
⍝   'ok'    code is a predicate and must return 1; expected says
⍝           what is being asserted.  Used where the README gives
⍝           no printed matrix (shapes, equivalences, dfn source).
⍝   'err'   code must signal an error; expected says why.
⍝   'skip'  not run; expected is the reason (display-only calls,
⍝           live network/time results, load-time configuration,
⍝           fragments with undefined names).  Skips are listed
⍝           in the output and counted, never silently dropped.
⍝ A section name ending in * means the expected result was derived
⍝ from the README prose rather than transcribed from printed
⍝ output; those are the rows to suspect first if one fails.
⍝ Setup values the README leaves implicit (CS1's Smith/Mary J./
⍝ Omaha address) are taken from its printed output.
⍝
⍝ ⎕IO←0 ⎕ML←1 as in the README examples; ⎕PP←34 ⎕FR←1287.
⍝ Displays every failure (id, section, code, expected, got or the
⍝ error message), then the skipped rows, then a tally line.
⍝ Returns (passed failed skipped total).
⍝ Not run in Dyalog by Muse; Pete's session is the verdict.
  ⎕IO ⎕ML ⎕PP ⎕FR←0 1 34 1287
  Trim←{(-+/∧\⌽' '=⍵)↓⍵}
  rows←(
    ('QS1'  'Quick start'           'run'  'n← ⍪1+⍳3 ⋄ nPi← ⍪○n ⋄ ∆F ''For n={ n }, n×Pi={ nPi }''' ('For n=1, n×Pi=3.141592653589793' '      2       6.283185307179586' '      3       9.42477796076938'))
    ('QS2'  'Quick start'           'run'  '∆F ''Cats`⋄Elephants`⋄Monkeys{ }like`⋄enjoy`⋄eat{ }{"toys.`⋄tv.`⋄fruit."}''' ('Cats      like  toys.' 'Elephants enjoy tv.' 'Monkeys   eat   fruit.'))
    ('QS3'  'Quick start'           'run'  '∆F ''For n={ ⍪`⍵2 }, n×Pi={ `⍵1 $ ○`⍵2 }'' ''F7.5'' (1 2 3)' ('For n=1, n×Pi=3.14159' '      2       6.28319' '      3       9.42478'))
    ('QS4'  'Quick start'           'run'  'names← ⍪''Ted'' ''Mary'' ''Sam'' ⋄ scores← ⍪(70 66 44) (82 88 92) (90 77 83) ⋄ Ave← +/÷≢ ⋄ (box: 1) ∆F ''{names↓}{scores↓}{1⍕Ave¨scores↓}''' ('┌──────┬──────────┬─────────────┐' '│names↓│ scores↓  │1⍕Ave¨scores↓│' '│ Ted  │ 70 66 44 │     60.0    │' '│ Mary │ 82 88 92 │     87.3    │' '│ Sam  │ 90 77 83 │     83.3    │' '└──────┴──────────┴─────────────┘'))
    ('QS5'  'Quick start'           'run'  '∆F ''{ £.hex 57005 48879 51966}''' (⊂' dead  beef  cafe'))
    ('IN1'  'Install and load'      'skip' '∆F.dyalog / ∆F/ directory listing' 'not code: required file layout')
    ('IN2'  'Install and load'      'skip' ']load ∆F -target=⎕SE' 'prerequisite, not run: reloading would discard the session library')
    ('IN3'  'Install and load'      'skip' 'mydir.∆F← ⎕SE.FString.∆F' 'fragment: mydir is undefined in the example')
    ('IN4'  'Install and load'      'skip' '∆F⍨ ''help''  /  ''help'' ∆F ⍬' 'opens the help window; see also SP1')
    ('CS1'  'Call syntax'           'run'  'lastNm←''Smith'' ⋄ firstNm←''Mary'' ⋄ MI←''J'' ⋄ street←''5108 Grover St.'' ⋄ city←''Omaha'' ⋄ state←''Nebraska'' ⋄ ∆F (''Name: '' ''{lastNm}, '' ''{firstNm} {MI}. '' ''Address is: '' ''{street} in {city}, {state}.'') ⍬' (⊂'Name: Smith, Mary J. Address is: 5108 Grover St. in Omaha, Nebraska.'))
    ('CS2'  'Call syntax*'          'ok'   '(⍴∆F '''')≡1 0' 'empty f-string returns shape 1 0')
    ('CS3'  'Call syntax*'          'run'  '∆F ''{`⍵1} {`⍵2} {`⍵3}'' 11 15 20' (⊂'11 15 20'))
    ('CS4'  'Call syntax*'          'run'  '∆F ''{≢`⍵1}'' (11 15 20)' (⊂'3'))
    ('OP1'  'Options'               'ok'   '(((0 0 0 1 0 1) ∆F ''{1+1}'')≡(∆F ''{1+1}''))∧(((dfn: 0 ⋄ verbose: 0 ⋄ box: 0 ⋄ auto: 1 ⋄ inline: 0 ⋄ cache: 1) ∆F ''{1+1}'')≡(∆F ''{1+1}''))' 'positional and keyword defaults 0 0 0 1 0 1 match no options')
    ('OP2'  'Options'               'run'  '(box: 1) ∆F ''abc{}def{}{}ghi{""}jkl{ }mno''' ('┌───┬───┬───┬┬───┬─┬───┐' '│abc│def│ghi││jkl│ │mno│' '└───┴───┴───┴┴───┴─┴───┘'))
    ('OP3'  'Options*'              'ok'   '((cache: 0 ⋄ box: 1) ∆F ''{42}'')≡(box: 1) ∆F ''{42}''' 'keyword options in any order and subset')
    ('OP4'  'Options*'              'err'  '0 0 0 1 0 1 0 ∆F ''{1}''' 'extra positional option element is an error')
    ('OP5'  'Options'               'skip' '0 1 1 ∆F t  (verbose: 1 ⋄ box: 1)' 'verbose displays the generated code; t is a fragment')
    ('FI1'  'Fields*'               'run'  '∆F ''Cats`⋄and`⋄dogs!''' ('Cats' 'and' 'dogs!'))
    ('FI2'  'Fields*'               'run'  '∆F ''a{ }b{     }c{}d''' (⊂'a b     cd'))
    ('FI3'  'Fields*'               'run'  'cv← 11 30 60 ⋄ ∆F ''{"F5.1" $ cv}''' (' 11.0' ' 30.0' ' 60.0'))
    ('FI4'  'Fields*'               'ok'   '(⍴∆F ''a{1000⍴""}b'')≡1 1002' 'wide gap via code field {1000⍴""}')
    ('TF1'  'Text fields'           'run'  '∆F ''Cat`⋄Elephant`⋄Mouse{ }Felix`⋄Dumbo`⋄Mickey''' ('Cat      Felix' 'Elephant Dumbo' 'Mouse    Mickey'))
    ('TF2'  'Text fields*'          'run'  '∆F ''a`{b`}c``d`xe''' (⊂'a{b}c`d`xe'))
    ('TF3'  'Text fields*'          'run'  '∆F ''a`⋄b''' ('a' 'b'))
    ('SF1'  'Space fields'          'run'  '∆F ''Cat`⋄Elephant `⋄Mouse{}Felix`⋄Dumbo`⋄Mickey''' ('Cat      Felix' 'Elephant Dumbo' 'Mouse    Mickey'))
    ('CF1'  'Code fields'           'run'  'name← ''Fred'' ⋄ age← 43 ⋄ ∆F ''The patient''''s name is {name}. {name} is {age} years old.''' (⊂'The patient''s name is Fred. Fred is 43 years old.'))
    ('CF2'  'Code fields'           'run'  'tempC← ⍪35 85 ⋄ ∆F ''The temperature is {tempC}{2 2⍴"°C"} or {32+tempC×9÷5}{2 2⍴"°F"}''' ('The temperature is 35°C or  95°F.' '                   85°C    185°F'))
    ('CF3'  'Code fields*'          'run'  '∆F ''{{⍵+1} 41}''' (⊂'42'))
    ('CF4'  'Code fields*'          'ok'   '_←∆F ''{zz∆FTest←5}'' ⋄ 0=⎕NC ''zz∆FTest''' 'assignment in a code field is local to that field')
    ('CF5'  'Code fields*'          'err'  '∆F ''{`X 1}''' 'unknown shortcut letter is an error')
    ('CF6'  'Code fields*'          'err'  '∆F ''{1''' 'unpaired { is an error')
    ('CF7'  'Code fields*'          'err'  '∆F ''{"abc}''' 'unpaired quote is an error')
    ('QT1'  'Quoted strings*'       'run'  '∆F ''{"like «this» one"}''' (⊂'like «this» one'))
    ('QT2'  'Quoted strings*'       'run'  '∆F ''{«like "this" or ''''this''''»}''' (⊂'like "this" or ''this'''))
    ('QT3'  'Quoted strings*'       'run'  '∆F ''{''''shown like ''''''''this'''''''', "this" or «this».''''}''' (⊂'shown like ''this'', "this" or «this».'))
    ('QT4'  'Quoted strings*'       'run'  '∆F ''{"like ""this"" example"}''' (⊂'like "this" example'))
    ('QT5'  'Quoted strings*'       'run'  '∆F ''{«or «this»» one»}''' (⊂'or «this» one'))
    ('QT6'  'Quoted strings*'       'run'  '∆F ''{"a`⋄b``c"}''' ('a' 'b`c'))
    ('OM1'  'Omega'                 'run'  'C2F← 32+9×÷∘5 ⋄ ∆F ''The temperature is {"I2" $ `⍵1}°C or {"F5.1" $ C2F `⍵1}°F'' (11 15 20)' ('The temperature is 11°C or 51.8°F' '                   15      59.0' '                   20      68.0'))
    ('OM2'  'Omega'                 'run'  'a← ↑''elephants'' ''cats'' ''rhinoceroses'' ⋄ ∆F ''{`⍵ `J a}  {`⍵ `J a}  {`⍵ `J a}'' ¯1 0 1' ('elephants      elephants       elephants' 'cats              cats              cats' 'rhinoceroses  rhinoceroses  rhinoceroses'))
    ('OM3'  'Omega'                 'run'  'bL bR← ''«»'' ⋄ ∆F ''Our string {bL, `⍵0, bR} has {≢`⍵0} characters.''' (⊂'Our string «Our string {bL, `⍵0, bR} has {≢`⍵0} characters» has 47 characters.'))
    ('OM4'  'Omega*'                'run'  '∆F ''{`⍵5} {`⍵}'' 10 20 30 40 50 60' (⊂'50 60'))
    ('OM5'  'Omega*'                'run'  '∆F ''{⍹1} {⍹}'' 7 8' (⊂'7 8'))
    ('OM6'  'Omega*'                'run'  '∆F ''{⍹0}''' (⊂'{⍹0}'))
    ('OM7'  'Omega*'                'err'  '∆F ''{`⍵2}'' 1' 'missing argument signals an index error')
    ('SD1'  'Self-documenting'      'run'  'name←''John Smith'' ⋄ age← 34 ⋄ ∆F ''Current employee: {name → }, {age→ }.''' (⊂'Current employee: name → John Smith, age→ 34.'))
    ('SD2'  'Self-documenting'      'run'  '∆F ''Current employee: {name↓} {age↓}.''' ('Current employee:  name↓     age↓.' '                  John Smith  34'))
    ('SC1'  'Shortcuts*'            'ok'   '(∆F ''{(`B ⍳`⍵1) % `B ⍳`⍵2}'' 10 11)≡(∆F ''{%/ `B∘⍳¨ `⍵1 `⍵2}'' 10 11)' 'the two composition examples agree (box glyphs not transcribed)')
    ('AB1'  'Above'                 'run'  '∆F ''{"Employee" % ⍪`⍵1} {"Age" % ⍪`⍵2}'' (''John Smith'' ''Mary Jones'')(29 23)' ('Employee    Age' 'John Smith  29' 'Mary Jones  23'))
    ('AB2'  'Above*'                'run'  '∆F ''{% ⍪1 2}''' ('' '1' '2'))
    ('BX1'  'Box*'                  'ok'   '(3=≢∆F ''{`B 42}'')∧(3=≢∆F ''{`B ⍳3}'')∧(3=≢∆F ''{0 `B 42}'')' '`B boxes scalars and vectors; optional left arg is disp options')
    ('CM1'  'Commas'                'run'  'sun_core← 15E6 ⋄ ∆F ''The sun''''s core is at {`C sun_core}°C.''' (⊂'The sun''s core is at 15,000,000°C.'))
    ('CM2'  'Commas*'               'run'  '∆F ''{4 `C 123456789}''' (⊂'1,2345,6789'))
    ('CM3'  'Commas*'               'run'  '∆F ''{"_" `C 123456789}''' (⊂'123_456_789'))
    ('CM4'  'Commas*'               'run'  '∆F ''{4 "_" `C 123456789}''' (⊂'1_2345_6789'))
    ('CM5'  'Commas*'               'run'  '∆F ''{"_" 4 `C 123456789}''' (⊂'1_2345_6789'))
    ('CM6'  'Commas*'               'run'  '∆F ''{"5_" `C 123456789}''' (⊂'1234_56789'))
    ('CM7'  'Commas*'               'run'  '∆F ''{"_5" `C 123456789}''' (⊂'1234_56789'))
    ('CM8'  'Commas*'               'run'  '∆F ''{`C 1234567.891}''' (⊂'1,234,567.891'))
    ('CM9'  'Commas*'               'run'  '∆F ''{"`⋄" `C 1234567}''' ('1' '234' '567'))
    ('DT1'  'Date-time'             'skip' '∆F ''It is now {"t:mm pp" `T ⎕TS}.''' 'time-dependent: expected output is the current time')
    ('DT2'  'Date-time'             'run'  '∆F ''{"D MMM YYYY ''''was a'''' Dddd." `T 2025 01 01}''' (⊂'1 JAN 2025 was a Wednesday.'))
    ('DT3'  'Date-time*'            'run'  '∆F ''{"D MMM YYYY ''''was a'''' Dddd." `D 2025 01 01}''' (⊂'1 JAN 2025 was a Wednesday.'))
    ('FM1'  'Format*'               'run'  '∆F ''{"F5.1" `F 3.14159}''' (⊂'  3.1'))
    ('FM2'  'Format*'               'run'  '∆F ''{$ 1 2 3}''' (⊂'1 2 3'))
    ('GU1'  'GetUrl'                'skip' '∆F ''{ ∊" ",⍨¨2↑ `G "www.dyalog.com"}''' 'network-dependent: live page text, not a fixed expected result')
    ('GU2'  'GetUrl'                'skip' '∆F ''{0 `G "www.dyalog.com"}''' 'network-dependent: raw live page text')
    ('JU1'  'Justify*'              'run'  'a← ↑''elephants'' ''cats'' ''rhinoceroses'' ⋄ ∆F ''{"R" `J a}''' ('   elephants' '        cats' 'rhinoceroses'))
    ('JU2'  'Justify*'              'run'  '∆F ''{"C" `J a}''' (' elephants' '    cats' 'rhinoceroses'))
    ('JU3'  'Justify*'              'run'  '∆F ''{`J a}''' ('elephants' 'cats' 'rhinoceroses'))
    ('JU4'  'Justify*'              'err'  '∆F ''{"X" `J a}''' 'invalid `J left argument signals a domain error')
    ('QU1'  'Quote'                 'run'  'iv← 1 2 ''3'' 4 ''5'' ⋄ ∆F ''{iv}''' (⊂'1 2 3 4 5'))
    ('QU2'  'Quote'                 'run'  '∆F ''{`Q iv}''' (⊂'1 2 ''3'' 4 ''5'''))
    ('QU3'  'Quote*'                'run'  'iv← 1 2 ''3'' 4 ''5'' ⋄ ∆F ''{"«»" `Q iv}''' (⊂'1 2 «3» 4 «5»'))
    ('QU4'  'Quote*'                'run'  '∆F ''{"""" `Q iv}''' (⊂'1 2 "3" 4 "5"'))
    ('SE1'  'Serialise'             'run'  '∆F ''{ `S (scal: 3 ⋄ vec: ⍳3 ⋄ mx: 3 3⍴⎕A ⋄ vv: "cats" "dogs" )}''' ('(' '  mx:[' '   ''ABC''' '   ''DEF''' '   ''GHI''' '  ]' '  scal:3' '  vec:0 1 2' '  vv:(' '   ''cats''' '   ''dogs''' '  )' ')'))
    ('SE2'  'Serialise'             'run'  '∆F ''{ 1 `S (scal: 3 ⋄ vec: ⍳3 ⋄ mx: 3 3⍴⎕A ⋄ vv: "cats" "dogs" )}''' (⊂'(mx:[⋄''ABC''⋄''DEF''⋄''GHI''⋄]⋄scal:3⋄vec:0 1 2⋄vv:(''cats''⋄''dogs''⋄)⋄)'))
    ('WR1'  'Wrap'                  'run'  '∆F ''{"[]" `W ("cats")(⍳2 2 1)(2 2⍴⍳4)(3 3⍴⎕A) }''' (' [cats]   [0 0 0]   [0 1]  [ABC]' '          [0 1 0]   [2 3]  [DEF]' '                           [GHI]' '          [1 0 0]' '          [1 1 0]'))
    ('WR2'  'Wrap*'                 'run'  '∆F ''{(⍬ "°C") `W ⍪35 85}''' ('35°C' '85°C'))
    ('WR3'  'Wrap*'                 'run'  '∆F ''{("wins " "") `W 3}''' (⊂'wins 3'))
    ('WR4'  'Wrap*'                 'run'  '∆F ''{`W "cats"}''' (⊂'''cats'''))
    ('LB1'  'Session library'       'run'  '∆F ''{"sieve" "to" £.⎕CY "dfns"}{£.sieve 2 £.to 100}''' (⊂'2 3 5 7 11 13 17 19 23 29 31 37 41 43 47 53 59 61 67 71 73 79 83 89 97'))
    ('LB2'  'Session library*'      'run'  '∆F ''{ ⍬⊣£.ctr←0 }''' (⊂''))
    ('LB3'  'Session library'       'run'  't← ''We''''ve been called {£.ctr← £.ctr+1} times.'' ⋄ ∆F t' (⊂'We''ve been called 1 times.'))
    ('LB4'  'Session library'       'run'  '∆F t' (⊂'We''ve been called 2 times.'))
    ('LB5'  'Session library'       'run'  '∆F ''{ ⍸ 1 £.pco ⍳100 }''' (⊂'2 3 5 7 11 13 17 19 23 29 31 37 41 43 47 53 59 61 67 71 73 79 83 89 97'))
    ('LB6'  'Session library*'      'run'  '∆F ''{0<≢£.⎕NL ¯3}''' (⊂'1'))
    ('LB7'  'Session library*'      'run'  '∆F ''{⊃£.(ctr)}''' (⊂'2'))
    ('LB8'  'Session library*'      'run'  '∆F ''{£.⎕NC "ctr"}''' (⊂'2'))
    ('LB9'  'Session library*'      'run'  '(auto: 0) ∆F ''{⍸ 1 £.pco ⍳20}''' (⊂'2 3 5 7 11 13 17 19'))
    ('LB10' 'Session library*'      'err'  '(auto: 0) ∆F ''{£.noSuch∆FTest}''' '(auto: 0): undefined £.name is not autoloaded, so it errors')
    ('LB11' 'Session library*'      'run'  '∆F ''{£.brandNew∆FTest←42}''' (⊂'42'))
    ('LB12' 'Session library*'      'run'  '∆F ''{£.ctr+←1}''' (⊂'3'))
    ('LB13' 'Session library'       'skip' '(verbose: 1) autoload report' 'display-only, and needs a name not yet in the library')
    ('LB14' 'Session library'       'skip' 'cached call does not retry autoload after deleting a library object' 'stateful and destructive to the session library; use (cache: 0) by hand')
    ('LP1'  'Library parms'         'skip' '∆F⍨ ''parms''' 'reloads .∆F and displays parameters (side effect + display)')
    ('LP2'  'Library parms'         'skip' '∆F⍨ ''parms-c''' 'reloads .∆F and displays parameters (side effect + display)')
    ('LP3'  'Library parms'         'skip' '∆F⍨ ''path''' 'display-only; the effective path depends on the current directory')
    ('LP4'  'Library parms*'        'ok'   'p←(auto: 1 ⋄ verbose: 0 ⋄ path: (''MyDyalogLib'' ⋄ (''dfns'' ''myDfns'') ⋄ ''.'' ⋄) ⋄ prefix: (⊂''∆F_'' ⋄ suffix: (''.aplf'' ⋄ ''.apla'' ⋄ ''.aplo'' ⋄ ''.apln'' ⋄ ''.json'' ⋄ ''.dyalog'' ⋄ ''.txt'' ⋄ ''.aplv'' ⋄ ''.aplvv'' ⋄ ''.aplm'')) ⋄ (p.auto=1)∧(p.verbose=0)∧(1=≢p.prefix)∧(10=≢p.suffix)' 'the example .∆F file parses as an array-notation namespace')
    ('LP5'  'Library parms*'        'ok'   'p←(prefix: ''∆F_'' ''MyLib/'' ⋄ suffix: (⊂''.aplf'') ⋄ (2=≢p.prefix)∧(1=≢p.suffix)' 'the prefix/suffix example parses as array notation')
    ('LP6'  'Library parms'         'skip' 'path/prefix/suffix defaults table' 'configuration defaults, not a ∆F call')
    ('DF1'  'Precomputed dfns'      'run'  'cv← 11 30 60 ⋄ t← ''The temperature is {"I2" $ `⍵1}°C or {"F5.1" $ 32+9×`⍵1÷5}°F'' ⋄ T← (dfn: 1) ∆F t ⋄ ∆F t cv' ('The temperature is 11°C or  51.8°F' '                   30       86.0' '                   60      140.0'))
    ('DF2'  'Precomputed dfns'      'run'  'T ⊂cv' ('The temperature is 11°C or  51.8°F' '                   30       86.0' '                   60      140.0'))
    ('DF3'  'Precomputed dfns*'     'run'  'T2← (dfn: 1) ∆F ''hi {1+1}'' ⋄ T2 ⍬' (⊂'hi 2'))
    ('DF4'  'Precomputed dfns*'     'run'  'T3← (dfn: 1) ∆F ''{`⍵1}+{`⍵2}'' ⋄ T3 3 4' (⊂'3+4'))
    ('DF5'  'Precomputed dfns*'     'run'  'T4← (dfn: 1) ∆F ''{`⍵1}'' ⋄ T4 (⊂''abc''' (⊂'abc'))
    ('DF6'  'Precomputed dfns*'     'ok'   '(((dfn: 1 ⋄ inline: 1) ∆F t) ⊂cv)≡(∆F t cv)' '(dfn: 1 ⋄ inline: 1) produces the same matrix')
    ('DF7'  'Precomputed dfns*'     'ok'   's← (dfn: ¯1) ∆F ''{1+1}'' ⋄ (1=≢⍴s)∧∨/''1+1''⍷s' '(dfn: ¯1) returns the dfn source as a character vector')
    ('DF8'  'Precomputed dfns*'     'ok'   '((dfn: ¯1) ∆F ''{1+1}'')≡(¯1 ∆F ''{1+1}'')' '¯1 ∆F t is (dfn: ¯1) ∆F t')
    ('DF9'  'Precomputed dfns*'     'ok'   '((1 ∆F t) ⊂cv)≡(∆F t cv)' '1 ∆F t is (dfn: 1) ∆F t')
    ('DF10' 'Precomputed dfns'      'skip' '(verbose: 1 ⋄ dfn: 1) ∆F t' 'displays the generated dfn source')
    ('DF11' 'Caching*'              'ok'   '((cache: 0) ∆F ''{2+2}'')≡(∆F ''{2+2}'')' '(cache: 0) rescans and gives the same result')
    ('FU1'  'Futures'               'run'  '∆F ''{⊇⍪1 2 3}''' (⊂'3'))
    ('FU2'  'Futures'               'run'  '∆F ''{''''a''''…''''j''''}''' (⊂'abcdefghij'))
    ('FU3'  'Futures'               'run'  '∆F ''{1…10}''' (⊂'1 2 3 4 5 6 7 8 9 10'))
    ('FU4'  'Futures'               'skip' 'depth operator ⍥ (f⍥d)' 'no concrete example with a result in the README')
    ('SP1'  'Special calls'         'skip' '∆F⍨ ''help''' 'opens the help window')
    ('SP2'  'Special calls'         'skip' '∆F⍨ ''globals''' 'display-only; values are the load-time configuration')
    ('SP3'  'Special calls'         'skip' '∆F⍨ ''symbols''' 'display-only')
    ('SP4'  'Special calls'         'skip' '∆F⍨ ''*''' 'display-only (symbols, globals, parms, path); parms/path are LP1/LP3')
    ('LC1'  'Load-time config'      'skip' 'Globals.aplns table (VERSION, FUTURES, LIB_AUTO, ...)' 'load-time configuration; changing it means editing the file and reloading')
  )
  pass fail skip←0 0 0
  fails←⍬ ⋄ skips←⍬
  :For row :In rows
      id section kind code expected←row
      :If kind≡'skip'
          skip+←1
          skips,←⊂id,'  ',code,'  — ',expected
          :Continue
      :EndIf
      expRows←expected
      :If (kind≡'run')∧0=≢⍴expRows ⋄ expRows←,expRows ⋄ :EndIf
      :If kind≡'ok' ⋄ expRows←,⊂expected ⋄ :EndIf
      :If kind≡'err' ⋄ expRows←,⊂'an error to be signalled: ',expected ⋄ :EndIf
      gotRows←,⊂'(no result)'
      errMsg←'' ⋄ ok←0
      :Trap 0
          got←⍎code
          :If kind≡'ok'
              gotRows←,⊂'predicate returned: ',∊⍕got
              ok←∧/1=,got
          :ElseIf kind≡'run'
              gotMat←got
              :If 1=≢⍴gotMat ⋄ gotMat←(1,≢gotMat)⍴gotMat ⋄ :EndIf
              :If 0=≢⍴gotMat ⋄ gotMat←1 1⍴gotMat ⋄ :EndIf
              gotRows←Trim¨↓gotMat
              ok←(Trim¨expRows)≡gotRows
          :Else
              gotRows←,⊂'no error; result: ',∊⍕got
              ok←0
          :EndIf
      :Else
          :If 1000=⎕DMX.EN ⋄ ⎕SIGNAL 1000 ⋄ :EndIf
          errMsg←⎕DMX.Message,' (EN ',(⍕⎕DMX.EN),')'
          gotRows←,⊂errMsg
          ok←kind≡'err'
      :EndTrap
      :If ok
          pass+←1
      :Else
          fail+←1
          fails,←⊂(id section code expRows gotRows)
      :EndIf
  :EndFor
  total←pass+fail+skip
  :If 0<≢fails
      ⎕←''
      ⎕←'FAILURES (',(⍕≢fails),')'
      :For f :In fails
          id section code expRows gotRows←f
          ⎕←''
          ⎕←id,'  [',section,']  ',code
          ⎕←'  expected:'
          :For line :In expRows ⋄ ⎕←'    ',line ⋄ :EndFor
          ⎕←'  got:'
          :If ∧/0=≢¨gotRows
              ⎕←'    (empty)'
          :Else
              :For line :In gotRows ⋄ ⎕←'    ',line ⋄ :EndFor
          :EndIf
      :EndFor
  :EndIf
  :If 0<≢skips
      ⎕←''
      ⎕←'SKIPPED (',(⍕≢skips),') — in the table, not run:'
      ⎕←↑skips
  :EndIf
  ⎕←''
  ⎕←'∆F README tests: ',(⍕pass),' passed, ',(⍕fail),' failed, ',(⍕skip),' skipped, ',(⍕total),' total.'
  r←pass fail skip total
