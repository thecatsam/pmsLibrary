∆FPublish  
⍝ Minimal mode...
  ; pfx1; pfx2; pandoc; R   

 R← '/Users/petermsiegel/MyDyalogLibrary' ⎕R '${LIB}'

 ⎕←' ∆FPublish does minimum to copy files to the f-string library'
 ⎕←' There are no modifications along the way'
 ⎕←' EXCEPT to generate the README.html from README.md'
  ⎕←70⍴'='

 pandoc← '/opt/homebrew/Cellar/pandoc/3.14/bin/pandoc '
 ⎕SH ⎕←pandoc, '-f gfm -t html5 -s ∆F/README.md -o ∆F/README.html' 
   ⎕←70⍴'='

 ⎕← 'Copying ∆F into the f-string library' 
 ⎕← 'Lib: /Users/petermsiegel/MyDyalogLibrary'
 pfx1← '/Users/petermsiegel/MyDyalogLibrary/pmsLibrary'
 pfx2← '/Users/petermsiegel/MyDyalogLibrary/f-string-apl'
 ⎕←70⍴'-'
⎕SH {⍵ ⊣ ⎕← R ⍵}'cp  ',pfx1,'/src/∆F/*',' ', pfx2,'/∆F'
⎕SH {⍵ ⊣ ⎕← R ⍵}'cp  ',pfx1,'/src/∆F.dyalog',' ', pfx2, '/∆F.dyalog'
⎕SH {⍵ ⊣ ⎕← R ⍵}'cp  ',pfx1,'/src/∆F/README.md', ' ',pfx2
 ⎕←70⍴'='
  ⎕SH ⎕←'ls  -l /Users/petermsiegel/MyDyalogLibrary/f-string-apl'
   ⎕←60⍴'-'
  ⎕SH ⎕←'ls  -l /Users/petermsiegel/MyDyalogLibrary/f-string-apl/∆F'
 ⎕←70⍴'='

 ''
  'Exiting now...'
  →0 

