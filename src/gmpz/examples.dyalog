:Namespace examples                                                       ⍝ Anonymous and Temporary 
   
   ⎕FIX'gmpz/gmpz.dyalog'                                                 ⍝ Load gmpz here in examples
   
⍝ There are three examples included here. See EXAMPLE #1, #2, and #3 below.
   
⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝
⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝
⍝⍝⍝⍝   EXAMPLE #1
⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝
⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝
   
   ⎕← '∘ examples.Rsa  An example using gmpz method calls'
   ⎕← '                Encoding/decoding a message using RSA encoding'
   ⎕← ''
   ⎕← '  examples.Rsa ''🐱 This is a cat 🐱'''
   ⎕← 60⍴'='
   
   ∇ ret← {modBits} Rsa secretMsg
   ⍝  A nice example of gmpz in operation: RSA encoding of a "secret" message.
   ⍝  To run:
   ⍝    examples.Rsa secretMsg
   ⍝  Example:
   ⍝    examples.Rsa '🐱 This is a cat 🐱'
   ⍝
   ⍝  Choose a secret message (⍵) to encode using a private and public key.
   ⍝  Here everything else is done for you.
   ⍝
   ⍝  You can also change the modBits (⍺) from the default (1024) to (say) 2048 or 4096.
   ⍝  modBits must be even.
   ⍝    2048 examples.Rsa '🐱 This is a cat 🐱'
   ⍝
   ⍝  Note: The message (in Unicode UTF-8) must be smaller than the key size (determined by modBits).
   ⍝        Bigger messages are best handled by using a faster method to encode the message, PLUS
   ⍝        RSA for safeguarding that message's encryption key.
      
   ⍝==1 DECLARATIONS AND INITIALIZATION ==================================================================
   ⍝  Declarations, definitions, etc.
        ; Nice; Print; _; ⎕IO; ⎕TRAP                                      ⍝ Declare helper functions / miscellany
        ; GenKeys; Encrypt; Decrypt                                       ⍝ Declare major services
        ; pub; prv; d; e; n                                               ⍝ Declare the key pairs and elements  
        ; cipher                                                          ⍝ Declare the encrypted msg
        ; decrypted                                                       ⍝ Declare the decrypted msg
      
      ⎕IO← 0 
      ⎕TRAP← 0 'E'  '⎕SIGNAL⊂⎕DMX.( ''EN'' EN ⋄ ''Message'' Message )'
      
   ⍝  Ensure gmpz is loaded...
      :If 0= ⎕NC 'gmpz' ⋄ ret← 'Load gmpz first' ⋄ :Return ⋄ :EndIf 
      
   ⍝  Initialise modBits: max # of bits in the modulus.  Must be even.
      :If 900⌶⍬
         modBits← 1024                                                    ⍝ Best practices: modBits∊ 2048 4096
      :EndIf 
      ⎕SIGNAL  (0≠ 2|modBits)/  ⊂('EN' 11 ⋄ 'Message' 'Modulus must be an even number')
      
   ⍝==2 GENERATE PUBLIC AND PRIVATE KEYS ===============================================================--
   ⍝  Initialize random number generator with entropy
   ⍝     (This is the default when RandB is first called)
   ⍝  Generate two distinct probable primes (p and q)
      
   ⍝  pub prv←  GenKeys nBits
   ⍝    Generates keys of nBits bits and returns them.
   ⍝  Each "key" consists of an exponent, e or d, and a modulus n:
   ⍝   public key: (e n), private key: (d n).
      GenKeys← { 
         modBits← ⍵ 
         p q n phi e d← gmpz.New¨ 6⍴0
      ⍝  Create p and q, which will be multiplied to create the public key modulus ¨n¨
         _← p.(NextPrime RandB) modBits÷2                                 ⍝  p...
         _← { 
            _← q.(NextPrime RandB) ⍵                                      ⍝  q...
           q.Eq p: ∇ ⍵ ⋄ 0
         } modBits÷2 
      ⍝  Compute the modulus n: n ← p × q, where n.BitLen is approx modBits long.
         _← p n.Mul q 
      ⍝  Compute Euler's totient: phi← (p - 1) × (q - 1)
         _← p.Dec phi.Mul q.Dec                                           ⍝ p is now p-1, q is now q-1
      ⍝  Set public exponent ¨e¨ to 65537 (recommended value).
      ⍝  ¨e¨ is interesting: a prime with bit pattern:  0 1 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 1
         _← e.Set 65537
      ⍝  Invert: d← e*-1 mod phi
        0=e d.Invert phi:  ⎕SIGNAL ⊂ ('EN' 11 ⋄ 'Message'  'Error: e and phi are not coprime.')
         (e n) (d n)            
      }                                   
      
   ⍝==3 ENCRYPT ====================================================================================--
   ⍝  Encrypt: cipher ← (msg * e) mod n
      Encrypt← { 
         (e n) secretMsg← ⍺  ⍵
         msg cipher← gmpz.New¨ 0 0  
         _← msg.ImportUnicode secretMsg                                   ⍝ Convert from APL Unicode string to gmpz
        msg.BitLen ≥ n.BitLen: ⎕SIGNAL ⊂ ('EN' 11 ⋄ 'Message' 'The message is too big') 
         _← msg cipher.PowM e n
         cipher 
      }  
      
   ⍝==4 DECRYPT ====================================================================================-
   ⍝  Decrypt: decrypted ← (cipher * d) mod n
      Decrypt← {
         (d n) cipher← ⍺ ⍵ 
         decrypted← gmpz.New 0 
         _← cipher decrypted.PowM d n                                     ⍝ Decrypt the key using d and n
         decrypted.ExportUnicode                                          ⍝ decrypted => APL Unicode string
      } 
      
   ⍝==5 Print
      Print← { 
         (e n) (d _)← ⍵   
         ⎕← '***** RSA EXAMPLE USING gmpz METHODS DIRECTLY *****'
         ⎕← ''
         ⎕← '(Key Components are displayed in Base 62 for compactness.)'                                   
         ⎕← 'Public/Private Key Modulus (n) '  ⋄  ⎕← Nice n.GetInBase 62               
         ⎕← 'Public Key Exponent (e)        '  ⋄  ⎕← Nice e.GetInBase 62               
         ⎕← 'Private Key Exponent (d)       '  ⋄  ⎕← Nice d.GetInBase 62              
         ⎕← 'Encrypted Message              '  ⋄  ⎕← Nice cipher.GetInBase 62         
         ⎕← 'Decrypted Message              '  ⋄  ⎕← Nice decrypted                    
      }
      
   ⍝  Define helper fn Nice: Print long results in nice rows of 64 bytes, with left margin of 4 spaces
   ⍝  Nice:    ∇ str@CV
      Nice← 64 { ⍺← ⍬ ⋄ p← ⍵⍵⍴'' ⋄ ⍺⍺≥ ≢⍵: ↑⍺,⊂p, ⍵ ⋄ (⍺, ⊂p, ⍺⍺↑⍵) ∇ ⍺⍺↓⍵ } 4
      
   ⍝==6 ========================================================================⍝
   ⍝============================================================================⍝
   ⍝============     MAIN:  Generate Keys, Encrypt, and Decrypt      ===========⍝
   ⍝============================================================================⍝
   ⍝============================================================================⍝
   ⍝  pub: The public key in two parts:  the exponent (e) and the modulus (n)
   ⍝  prv: The private key in two parts: the exponent (d) and the same modulus (n)
      pub prv← GenKeys modBits                                            ⍝ pub: e n, prv: d n
      cipher← pub Encrypt secretMsg                                       ⍝ Use the public key to encrypt the msg
      decrypted← prv Decrypt cipher                                       ⍝ Use the private key to decrypt the msg
      
      Print pub prv 
      
   ⍝==7 Verify correctness
      :If decrypted ≡ secretMsg 
         ret← '🙂🙂🙂 Success: Decrypted message matches original'
      :Else
         ret← '😖😖😖 Failure: Decrypted message does not match original'
      :EndIf
      
   ⍝⍝==7 === CLEAN UP / FREE MEMORY ===================================== ⍝
   ⍝⍝                                                                     ⍝
   ⍝⍝                     THERE'S NOTHING TO DO!                          ⍝
   ⍝⍝                     gmpz DOES IT ALL FOR YOU                        ⍝
   ⍝⍝                                                                     ⍝
   ⍝⍝ ==================================================================- ⍝
   ∇  
   
   
⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝
⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝
⍝⍝⍝⍝   EXAMPLE #2
⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝
⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝
   
   ⎕← '∘ examples.Diffie: An example using the ∆Z "APL-style" interface'
   ⎕← '                   A Diffie-Hellman key exchange'
   ⎕← '  examples.Diffie ''🐱 This is a cat 🐱'''
   ⎕← 60⍴'='  
   Diffie← {
   ⍝ Diffie — Diffie-Hellman key exchange, then encrypt/decrypt, all with ∆Z.
   ⍝ Requires gmpz loaded, and ∆Z with ○ (next/prev/current prime).
   ⍝ Run:   examples.Diffie '🐱 This is a cat 🐱'
   ⍝ ⍵ is an ASCII/Unicode message string. Returns 1 if the decrypted message matches.
   ⍝
   ⍝ Public parameters are fixed and shared; only the private secrets are random.
   ⍝ p is the smallest prime above 2^1024; g is 2.
   ⍝ Production DH wants a safe prime and a verified generator — this is a demo.
   ⍝ The cipher is a one-time-pad-style addition of the shared secret:
   ⍝ it shows the exchange working; it is not a production cipher.
   ⍝
      ⎕IO← 0 ⋄ ⍺← 0 
     0=⎕NC 'gmpz':   'Load gmpz first'
      keyBits← 1024
      p← 1○∆Z (2*∆Z keyBits)                                              ⍝ public prime 
      g← 2                                                                ⍝ public generator
      
      GenerateKeys← {                                                     ⍝ ⍵: private-key bits → (private public)
         a← >∆Z (?∆Z -⍵)
         a,(g *∘|∆Z (a p))
      }
      
      Encrypt← {                                                          ⍝ ⍺: shared secret; ⍵: message (APL char vec => UTF-8 => gmpz)
         ⍺+∆Z  ⎕UCS ∆Z  ⍵                                                 ⍝ ⎕UCS ∆Z takes a char vec and returns a gmpz integer!
      }
      
      Decrypt← {                                                          ⍝ ⍺: shared secret; ⍵: ciphertext => UTF-8 => char vec 
         ⎕UCS ∆Z ⍵-∆Z ⍺                                                   ⍝ ⎕UCS ∆Z takes a gmpz and returns a char vec!
      }
      
   ⍝  Define helper fn Nice: Print long results in nice rows of 64 bytes, with left margin of 4 spaces
   ⍝  Nice:    ∇ str@CV
      Nice← 64 { ⍺← ⍬ ⋄ p← ⍵⍵⍴'' ⋄ ⍺⍺≥ ≢⍵: ↑⍺,⊂p, ⍵ ⋄ (⍺, ⊂p, ⍺⍺↑⍵) ∇ ⍺⍺↓⍵ } 4
      
      (aA A)← GenerateKeys keyBits
      (aB B)← GenerateKeys keyBits 
      sA← B *∘|∆Z aA p                                                    ⍝ Alice: B*aA mod p
      sB← A *∘|∆Z aB p                                                    ⍝ Bob:   A*aB mod p
      
      ⎕← '***** DIFFIE - HELLMAN EXAMPLE USING ∆Z CALLS *****' 
      ⎕← ''
      ⎕← '(Key components shown in base 62 for compactness)'
      ⎕← 'Prime (p):        ' ⋄ ⎕← Nice 62⍕∆Z p
      ⎕← 'Alice public (A): ' ⋄ ⎕← Nice 62⍕∆Z A
      ⎕← 'Bob public (B):   ' ⋄ ⎕← Nice 62⍕∆Z B
      ⎕← 'Shared secret:    ' ⋄ ⎕← Nice 62⍕∆Z sA
      ⎕← 'Secrets match:    ','no' 'yes'⊃⍨ sA=∆Z sB
      
      c← sA Encrypt ⍵                                                     ⍝ Alice encrypts with her secret
      m← sB Decrypt c                                                     ⍝ Bob decrypts with his secret
      ⎕← 'Ciphertext:       ' ⋄ ⎕← Nice 62⍕∆Z c
      ⎕← 'Decrypted:        ',m
      ok← m≡⍵
      ⎕← ok⊃'🙁 Decrypted message does NOT match original' '🙂🙂🙂 Success: Decrypted message matches original'
     1: _← ok
   }
   
⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝
⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝
⍝⍝⍝⍝   EXAMPLE #3
⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝
⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝⍝
   
   ⎕← '∘ examples.TestIsos'
   ⎕← '  - Partitions a fixed computational workload of 240 prime searches across nWorkers'
   ⎕← '    parallel OS processes (Dyalog isolates), running 60 sequential iterations per '
   ⎕← '    worker when called with 4 workers.'
   ⎕← '  - Try TestIsos on a small # of isolates, comparable to or perhaps a bit larger than the # of cores.'
   ⎕← '  examples.TestIsos¨ 1 4 6 10' 
   ⎕← 60⍴'='  
   
   ∇ {primes}← TestIsos nWorkers
        ; chunk; futures; itersEach; portions; primes
        ; seedState; t0; totIters; ∆t; workers; ⎕IO
      ⎕IO← 0
      'isolate' ⎕CY 'isolate'                                             ⍝ Grab isolate code
   ⍝  Initiate our workers (isolates)
      workers← isolate.New¨ nWorkers⍴⊂''               
      _← 2 workers.⎕FIX ⊂'gmpz/gmpz.dyalog'                               ⍝ ship gmpz code to each 
      _← workers.⎕FX ⊂⎕NR 'PrimeWorker'                                   ⍝ ship worker code
   ⍝  Initialise data in home task
      totIters← 240                                                       ⍝ Fixed total work
      itersEach← ⌈totIters ÷ nWorkers
      chunk← ⌈1E6 ÷ nWorkers 
   ⍝  Generate an initial mpz value and freeze it via ⎕OR ∆Z so it can be shipped to each isolate.
      seedState← ⎕OR ∆Z (1536 ⌽∆Z 2)                 
   ⍝  Apportion work to each worker
      portions← (⊂itersEach),¨ chunk× ⍳nWorkers                           ⍝ Work each
   ⍝  Start the clock
      t0← ⎕AI[2]                                                          ⍝ Wallclock in ms   
   ⍝  Ship the work (lhs) and assignment (rhs) to each
   ⍝  Each runs its own assignment through PrimeWorker code
      futures← seedState⊂⍛workers.PrimeWorker portions  
   ⍝  Gather results from workers and thaw each via ⎕OR ∆Z
   ⍝  While we return <primes> as the result, we don't use the result in the demo.
   ⍝ For fun, try: 
   ⍝       ∊⌷¨∊TestIsos 4
      primes← ⎕OR ∆Z¨ futures
   ⍝  Stop the clock
      ∆t← ⌊0.5 + ⎕AI[2]- t0                                               ⍝ Elapsed in ms                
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
   
:EndNamespace
