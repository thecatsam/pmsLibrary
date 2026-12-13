∆FPublish  
⍝ Minimal mode...
  ; lib; srcL; dstL; pandoc; B; C; R

lib← '/Users/petermsiegel/MyDyalogLibrary/'
srcL← lib, 'pmsLibrary/'
dstL← lib, 'f-string-apl/'
pandoc← '/opt/homebrew/Cellar/pandoc/3.14/bin/pandoc '

C← {⎕← '> ',R ⍵ ⋄ ' ',' ',↑0 0⊃⎕SHELL ⍵}
R← {(¯1↓lib) ⎕R '${LIB}'⊣ ⍵}
B← {50⍴'-='⊃⍨ 2=⍵}

⎕← ' ∆FPublish does minimum to copy files to the f-string library'
⎕← ' There are no modifications along the way'
⎕← ' EXCEPT to generate the README.html from README.md'
B 2

⎕← 'Generating ∆F/README.html from ∆F/README.md'
C  pandoc, '-f gfm -t html5 -s ∆F/README.md -o ∆F/README.html' 
B 2

⎕← 'Copying ∆F into the f-string library' 
⎕← 'Lib: ',lib 

B 1 
C 'cp  ',srcL,'src/∆F/*',' ', dstL,'∆F'
C 'cp  ',srcL,'src/∆F.dyalog',' ', dstL, '∆F.dyalog'
C 'cp  ',srcL,'src/∆F/README.md', ' ',dstL
B 2

C 'ls  -l ',dstL 
B 1
C 'ls  -l ',dstL,'∆F'
B 2 

''
'Exiting now...'
→0 

