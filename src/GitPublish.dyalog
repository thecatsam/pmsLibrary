GitPublish arg
  ; base; in; lib; srcL; dstL; pandoc; skipMe; ut; version; versionHasChanged
  ; BaseName; BaseNames; Copy; NoDots; Precedes; Rule 

lib← '/Users/petermsiegel/MyDyalogLibrary/'
srcL← lib,'pmsLibrary/src/'
pandoc← '/opt/homebrew/Cellar/pandoc/3.14/bin/pandoc '

Read←  { ⊃⎕NGET ⍵ 1  } 
Write← { ⍺ ⊂⍛⎕NPUT ⍵ 1 }
Copy←  { recs← Read ⍺ ⋄ 1: _← recs Write ⍵ }
Precedes← { ∧/⎕NEXISTS ⍺ ⍵: </ 13 ⎕NINFO ⍺ ⍵ ⋄ 0  }
NoDots← { ('.'≠⊃¨⍵)/⍵ }
BaseNames← { names types← 0 1 (⎕NINFO⍠1) ⍵,'/*' ⋄ ∊¨1∘↓¨ ⎕NPARTS (types=2)/names }
Rule← {50⍴'-='⊃⍨2=⍵}

:If '∆F'≡arg
   dstL← lib,'f-string-apl/'
   version← (⎕FIX '∆F/Globals.aplns').VERSION
   versionHasChanged← version { ⎕NEXISTS ⍵: ⍺≢ ⊃⊃⎕NGET ⍵ 1 ⋄ 1  }'.GitPublish' 
     Rule 2
   :If versionHasChanged 
      (⍕version) ⎕NPUT '.GitPublish' 1   
      ⎕← '> Updating version number to ',version 
      Copy← version { v← ⍺⍺ ⋄  recs← '[vV](\.\d+){2,}' ⎕R v⊣ Read ⍺ ⋄ 1: _← recs Write ⍵ }
      Precedes← 0⍨
   ⍝ Be sure Readme.md and ∆F.dyalog have the most recent version!
      Copy⍨ srcL,'∆F/Readme.md' 
      Copy⍨ srcL,'∆F.dyalog' 
      Rule 1
   :Else 
      ⎕← '  Version number is up to date: ',version
   :EndIf 
   
   ⎕← 'Copying ∆F into the f-string library (where required)'
   ⎕← 'Source: ',srcL 
   ⎕← 'Dest:   ',dstL 
   Rule 1 
   
   skipMe← 'html'
   :For base :In NoDots BaseNames srcL,'∆F'
      :If 1∊ skipMe  ⍷ ⎕C base ⋄ :Continue ⋄ :EndIf            ⍝ handled elsewhere 
      in ut← srcL dstL,¨⊂'∆F/',base 
      :If in  Precedes ut ⋄  ⎕← '    Up to date: ', base 
      :Else ⋄ in Copy ut ⋄  ⎕← '*** Updated:    ',base 
      :EndIf 
   :EndFor 
   
⍝ Handle README.md => README.html
   :If (in← srcL,'∆F/README.md') Precedes (ut← srcL,'∆F/README.html')
      ⎕← '    Up to date: README.html'
   :Else 
      ⎕← '*** Generating ∆F HELP FILE:  README.html <== ∆F/README.md'
      ⎕← '>  pandoc -f gfm -t html5 -s README.md -o README.html'
      ⎕SH pandoc,' -f gfm -t html5 -s ',in,' -o ', ut 
      ut Copy dstL,'∆F/README.html' 
   :EndIf 
   
⍝  Copy our ../∆F.dyalog into the destination
   :If (in← srcL,'∆F.dyalog') Precedes (ut← dstL,'∆F.dyalog')
      ⎕← '    Up to date: ../∆F.dyalog'
   :Else ⋄ in Copy ut ⋄ ⎕← '*** Updated:  ../∆F.dyalog'
   :EndIf 
   
⍝  Copy the README file one level up (so github at ∆F level sees it)
   :If (in← srcL,'∆F/README.md') Precedes (ut← dstL,'README.md')
      ⎕← '    Up to date: ../README.md'
   :Else ⋄ in Copy ut ⋄ ⎕← '*** Updated: ../README.md'
   :EndIf  
   Rule 2
:ElseIf 'gmpz'≡arg
   dstL← lib
   :For base :In NoDots BaseNames srcL,'gmpz'
      in← srcL,'gmpz/',base
      ut← dstL,'gmpz-apl/',base
      :If in  Precedes ut  ⋄  ⎕← '    Up to date: ',base 
      :Else ⋄ in Copy ut ⋄  ⎕← '*** Updated:    ',base 
      :EndIf 
   :EndFor 
   Rule 2
:Else
   '!!! Error! arg must be ''∆F'' or ''gmpz'''
:EndIf

'Bye...'
