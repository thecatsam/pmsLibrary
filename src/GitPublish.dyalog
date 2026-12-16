GitPublish arg
⍝ Minimal mode...
  ;lib;srcL;dstL;pandoc;B;C;R
  ; Earlier; FilesOnly; BaseName 

lib←'/Users/petermsiegel/MyDyalogLibrary/'
srcL←lib,'pmsLibrary/'

pandoc←'/opt/homebrew/Cellar/pandoc/3.14/bin/pandoc '

 Earlier ← {  ~∧/⎕NEXISTS ⍺ ⍵: 0 ⋄ >/ 13 ⎕NINFO ⍺ ⍵ }
 FilesOnly ← { names types ← 0 1 (⎕NINFO⍠1) ⍵,'/*' ⋄ (types=2)/names }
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

    ⎕←'Generating ∆F/README.html from ∆F/README.md'
    C pandoc,'-f gfm -t html5 -s ∆F/README.md -o ∆F/README.html'
    B 2

    ⎕←'Copying ∆F into the f-string library'
    ⎕←'Lib: ',lib

    B 1
    C'cp  ',srcL,'src/∆F/*',' ',dstL,'∆F'
    C'cp  ',srcL,'src/∆F.dyalog',' ',dstL,'∆F.dyalog'
    C'cp  ',srcL,'src/∆F/README.md',' ',dstL
    B 2

    C'ls  -l ',dstL
    B 1
    C'ls  -l ',dstL,'∆F'
    B 2

    ''
:ElseIf 'gmpz'≡arg
   dstL←lib
    ⎕SHADOW 'base' 'in' 'ut'  
    C←{⎕←⍵ ⋄ ⎕CMD ⍵}  
    :For base :IN BaseNames srcL,'src/gmpz'
        in← srcL,'src/gmpz/',base
        ut← dstL,'gmpz-apl/',base
        :IF in Earlier ut 
           ⎕CMD 'cp ',in,' ',ut 
           ⎕← '*** Updated:    ',base 
        :Else 
           ⎕← '    Up to date: ',base 
        :EndIf 
    :EndFor 
      B 2
:Else
     '!!! Error! arg must be ''∆F'' or ''gmpz'''
:EndIf

'Exiting now...'
→0
