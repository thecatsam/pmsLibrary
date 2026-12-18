GitPublish arg
⍝ Minimal mode...
  ;lib;srcL;dstL;pandoc;B;C;R
  ; Precedes; BaseName 

lib←'/Users/petermsiegel/MyDyalogLibrary/'
srcL←lib,'pmsLibrary/'

pandoc←'/opt/homebrew/Cellar/pandoc/3.14/bin/pandoc '

 Precedes ← { ∧/⎕NEXISTS ⍺ ⍵: </ 13 ⎕NINFO ⍺ ⍵ ⋄ 0  }
 BaseNames ← {
    names types ← 0 1 (⎕NINFO⍠1) ⍵,'/*'
    ∊¨1∘↓¨ ⎕NPARTS (types=2)/names
}

  B←{50⍴'-='⊃⍨2=⍵}

:If '∆F'≡arg
   dstL←lib,'f-string-apl/'
    C←{⎕←'> ',R ⍵ ⋄ ' ',' ',↑0 0⊃⎕SHELL ⍵}
    R←{(¯1↓lib)⎕R'${LIB}'⊣⍵}

    ⎕←' ∆FPublish does minimum to copy files to the f-string library'
    ⎕←' There are no modifications along the way'
    ⎕←' EXCEPT to generate the README.html from README.md'
    B 2

    ⎕←'Copying ∆F into the f-string library'
    ⎕←'Lib: ',lib

    B 1
    :FOR base :IN BaseNames srcL,'src/∆F'
        :IF 1∊ 'html'⍷⎕C base  ⍝ handled separately
            :CONTINUE
        :EndIf 
        in← srcL,'src/∆F/',base 
        ut← dstL,'∆F',base 
        :IF in Precedes ut 
            ⎕←'Up to date: ', base 
        :Else 
            ⎕CMD 'cp ',in,' ',ut 
            ⎕← '*** Updated:    ',base 
         :EndIf 
     :EndFor 
      :IF (in← srcL,'∆F/README.md') Precedes (ut← srcL,'∆F/README.html')
          ⎕← 'Up to date: README.html'
     :Else 
        C pandoc,'-f gfm -t html5 -s ∆F/README.md -o ∆F/README.html' 
         ⎕←'Generating    README.html from ∆F/README.md'
         ⎕←'Generating ../README.html  from ∆F/README.md'
        'cp ',in,' ',dstL,'/README.html'
      :EndIf 

     :IF (in← srcL,'∆F.dyalog') Precedes (ut← dstL,'∆F.dyalog')
          ⎕← 'Up to date: ∆F.dyalog'
     :Else 
         ⎕CMD 'cp ',in,' ',ut
         ⎕← '*** Updated:  ../∆F.dyalog'
      :EndIf 
      :IF (in← srcL,'src/README.md') Precedes (ut← dstL,'README.md')
           ⎕←'Up to date: ../README.md'
      :Else 
          ⎕CMD 'cp ',in,' ',ut 
          ⎕← '*** Updated: ../README.md'
      :EndIf  
    B 2
    ''
:ElseIf 'gmpz'≡arg
   dstL←lib
    ⎕SHADOW 'base' 'in' 'ut'  
    C←{⎕←⍵ ⋄ ⎕CMD ⍵}  
    :For base :IN BaseNames srcL,'src/gmpz'
        in← srcL,'src/gmpz/',base
        ut← dstL,'gmpz-apl/',base
        :IF in Precedes ut 
            ⎕← '    Up to date: ',base 
        :Else 
           ⎕CMD 'cp ',in,' ',ut 
           ⎕← '*** Updated:    ',base 
        :EndIf 
    :EndFor 
      B 2
:Else
     '!!! Error! arg must be ''∆F'' or ''gmpz'''
:EndIf

'Exiting now...'
→0
