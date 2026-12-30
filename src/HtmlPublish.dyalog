∇ {force} HtmlPublish args
     ; base; in; lib; srcL; dstL; pandoc; skipMe; oldV; ut; version
     ; BaseName; BaseNames; Copy; CopyPan; NoDots; Precedes; Ruler
   
   lib← '/Users/petermsiegel/MyDyalogLibrary/'
   srcL← lib,'pmsLibrary/src/'
   pandoc← '/opt/homebrew/Cellar/pandoc/3.14/bin/pandoc '
   
   HELP_FONT_SIZE← '130%'
   CODE_FONT_SIZE← ' 85%'  
   
   Read← { ⊃⎕NGET ⍵ 1  } 
   Write← { ⍺ ⊂⍛⎕NPUT ⍵ 1 }
   Copy← { recs← Read ⍺ ⋄ 1: _← recs Write ⍵ }
   Precedes← { ∧/⎕NEXISTS ⍺ ⍵: </ 13 ⎕NINFO ⍺ ⍵ ⋄ 0  }
   NoDots← { ('.'≠⊃¨⍵)/⍵ }
   BaseNames← { names types← 0 1 (⎕NINFO⍠1) ⍵,'/*' ⋄ ∊¨1∘↓¨ ⎕NPARTS (types=2)/names }
   Ruler← {50⍴'-='⊃⍨2=⍵}
   PanEdit← {  
      _Opt1← ⍠ ('ML' ¯1) 
      _Opt2← ⍠('Mode' 'M')('ML' 1)
      _Opt3← ⊢   
      FS← '%' ⎕R '\\\%'
      fSizI fSizO← (
         'html\h*\{'   
         '\0\nfont-size: ', (FS HELP_FONT_SIZE),';'
      )
      FS← fSizI ⎕R fSizO  _Opt1 
      cSizI cSizO← (
         '(code\h*([\n\r]|.)*?font-size:\h*)\d+\%;' ⋄ '\1 ',(FS CODE_FONT_SIZE), ';\n     background-color:#f4f4f4; '
      )
      CS← cSizI  ⎕R cSizO _Opt2
      fntFI fntFO← 'font-family: '                   '\0"APL387 Unicode", "APL", '
      schmI schmO← ' color-scheme:\h*light\h+dark;'  ' color-scheme: light only;'
      colrI colrO← 'pre\h*\{'                        '\0\n     background-color: #f4f4f4;\n'
      FSC← fntFI colrI schmI  ⎕R fntFO colrO schmO _Opt3  
      FSC CS FS  ⍵  
   }
   
   :FOR arg :IN ⊆args 
    ⎕← '***** ',arg,' *****'
   :If '∆F'≡arg
      ⍝:Section ∆F 
         version← (⎕FIX '∆F/Globals.aplns').VERSION
         Copy← version { 1: _← ⍵ Write⍨ '[vV](\.\d+){2,}' ⎕R ⍺⍺⊣ Read ⍺  }
         CopyPan← version { 1: _← ⍵ Write⍨ PanEdit '[vV](\.\d+){2,}' ⎕R ⍺⍺⊣ Read ⍺  }
         dstL← lib,'f-string-apl/'
         oldV← { ⎕NEXISTS ⍵: ⊃⊃⎕NGET ⍵ 1 ⋄ 1  }'.GitPublish' 
         Ruler 2
         :If version≢ oldV ⋄ :Orif {⍵: 0 ⋄ force} 900⌶0 
            (⍕version) ⎕NPUT '.GitPublish' 1   
            ⎕← '> Updating version number to ',version 
            Precedes← 0⍨
         ⍝ Be sure Readme.md and ∆F.dyalog have the most recent version!
            Copy⍨ srcL,'∆F/Readme.md' 
            Copy⍨ srcL,'∆F.dyalog' 
            Ruler 1
         :Else 
            ⎕← 'Version number is up to date: ',version
         :EndIf 
         
         ⎕← '∘  Where required, we will copy ∆F from the source library'
         ⎕← '   into the f-string library'
         ⎕← '       Source lib: ',srcL 
         ⎕← '       Dest lib:   ',dstL 
         Ruler 1 
         
         skipMe← 'html'
         :For base :In NoDots BaseNames srcL,'∆F'
            :If 1∊ skipMe  ⍷ ⎕C base ⋄ :Continue ⋄ :EndIf              ⍝ handled elsewhere 
            in ut← srcL dstL,¨⊂'∆F/',base 
            :If in  Precedes ut ⋄  ⎕← '    Up to date: ', base 
            :Else ⋄ in Copy ut ⋄  ⎕← '*** Updated:    ',base 
            :EndIf 
         :EndFor
         
      ⍝ Handle README.md => README.html
         in ut← srcL ⊂⍛(,¨) '∆F/README.md' '∆F/README.html' 
         :If in Precedes ut 
            ⎕← '    Up to date: README.html'
         :Else 
            ⎕← '*** Generating ∆F HELP FILE:  README.html <== ∆F/README.md'
            ⎕← '>  pandoc -f gfm -t html5 -s README.md -o README.html'
            ⎕SH pandoc,' -f gfm -t html5 -s ',in,' -o ', ut 
            CopyPan⍨ ut 
            ut Copy dstL,'∆F/README.html' 
         :EndIf 
         
      ⍝  Copy our ../∆F.dyalog into the destination
         in ut← srcL dstL,¨ ⊂'∆F.dyalog'
         :If in Precedes ut ⋄ ⎕← '    Up to date: ../∆F.dyalog'
         :Else ⋄ in Copy ut ⋄ ⎕← '*** Updated:  ../∆F.dyalog'
         :EndIf 
         
      ⍝  Copy the README file one level up (so github at ∆F level sees it)
         in ut← srcL dstL,¨ '∆F/README.md' 'README.md'
         :If in Precedes ut ⋄ ⎕← '    Up to date: ../README.md'
         :Else ⋄ in Copy ut ⋄ ⎕← '*** Updated: ../README.md'
         :EndIf  
         Ruler 2
         ⎕← ']load ∆F '
         ⎕←  UCMD 'load ∆F'
      ⍝:EndSection ∆F 
      
   :ElseIf 'gmpz'≡arg
      
      ⍝:Section gmpz 
         dstL← lib
         :IF {⍵: 0 ⋄ force} 900⌶0 
            Precedes← 0⍨
         :EndIf 
         :For base :In NoDots BaseNames srcL,'gmpz'
            in ut← srcL dstL,¨ 'gmpz/' 'gmpz-apl/',¨ ⊂base
            :If in Precedes ut ⋄ ⎕← '    Up to date: ',base 
            :Else ⋄ in Copy ut ⋄ ⎕← '*** Updated:    ',base 
            :EndIf 
         :EndFor 
         Ruler 2
      ⍝:EndSection gmpz 
      
   :Else
      'GitPublish arg must be ''∆F'' or ''gmpz''' ⎕SIGNAL 11 
   :EndIf

   :EndFor 
   
   'Bye...'
   
