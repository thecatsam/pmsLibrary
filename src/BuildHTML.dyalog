BuildHTML←{
    0=⎕NC'#.MarkAPL':∇ ⍵⊣⎕SE.Tatin.LoadPackages'[tatin]aplteam-MarkAPL' '#'
    f←{0=≢⍵:'∆F/README' ⋄ ⍵}⍵
    p←#.MarkAPL.CreateParms
    p.(homeFolder inputFilename outputFilename verbose)←#.MarkAPL.⎕THIS.##.∆HOME(f,'.md')(f,'.html')0
    ⊃⌽p #.MarkAPL.Markdown2HTML''
}
