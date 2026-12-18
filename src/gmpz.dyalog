:namespace 
⍝ gmpz top-level loader. 
⍝ Generates namespace gmpz in the current namespace
∇ df← LOAD
  ⎕DF df← ⍕1 (1⊃⎕RSI).⎕FIX 'gmpz/gmpz.dyalog'
∇
LOAD

:EndNamespace 
