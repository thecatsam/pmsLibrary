# ∆F: Formatted String Literals for Dyalog APL

<a id="top"></a>
**∆F** (version v.0.6.1) is a tool that interprets APL *f-strings*&mdash; character vectors that mix multiline literal
text with embedded code, variables, and formatting instructions. It evaluates code in the caller's
environment and formats each text, code, or spacing sequence (a *field*) as a two-dimensional block, aligns the blocks, and catenates them
left to right into a single character matrix. Concise *shortcuts* are available to handle boxing, dates and times, numerical and text formatting, and more, using Dyalog utilities.
**∆F** is inspired by Python f-strings, but comes with an APL array style and syntax.

**∆F** is `⎕IO`- and `⎕ML`-independent; the examples below use `⎕IO←0` and `⎕ML←1`, but you can use whatever you wish.

<a id="contents"></a>
## Contents

- [Quick start](#quick-start)
- [Install and load](#install-and-load)
- [Call syntax](#call-syntax)
- [Options](#options)
- [Fields](#fields)
- [Arguments and omega shortcuts](#arguments-and-omega-shortcuts)
- [Self-documenting code fields](#self-documenting-code-fields)
- [Shortcuts](#shortcuts)
- [Session library](#session-library)
- [Precomputed dfns and caching](#precomputed-dfns-and-caching)
- [Future behaviours](#future-behaviours)
- [Special calls](#special-calls)
- [Load-time configuration](#load-time-configuration)
- [Limitations and known issues](#limitations-and-known-issues)

<p align="right"><small></small><small><strong style="font-weight: 900;">Note: This sequence on the right:&emsp;<a href="#contents" title="Returns to top (TOC)"> ☰↑</a><br>returns you to the Table of Contents.&emsp;</strong></small></small></small></p>

## Quick start

```
   ⎕IO ⎕ML← 0 1      ⍝ Used for all examples...
```

Embed variables or arbitrary expressions in braces:

```
   n← 1+⍳3 ◇ nPi← ○n ◇ IsOk← ⊃∘'no' 'yes' 
   ∆F 'For n={ ⍪n }, n×Pi={⍪nPi}  OK? {IsOk ∧/n=nPi÷○1} '
For n=1, n×Pi=3.141592654  OK? yes 
      2       6.283185307          
      3       9.424777961          
```

Multiline text is built with the newline escape `` `◇ ``. Space fields such
as `{ }` keep adjacent multiline fields in their own rectangles. Double quotes (`"like these"`) create character strings inside code fields, which look just like APL *dfns*:

```
   ∆F 'Cats`◇Elephants`◇Monkeys{ }like`◇enjoy`◇eat{ }{"toys.`◇tv.`◇fruit."}'
Cats      like  toys.
Elephants enjoy tv.
Monkeys   eat   fruit.
```

`$` is a shortcut for `⎕FMT`. **∆F** arguments after the f-string are referenced
with omega shortcuts such as `` `⍵1 `` and `` `⍵2 ``:

```
   ∆F 'For n={ ⍪`⍵2 }, n×Pi={ `⍵1 $ ○`⍵2 }' 'F7.5' (1 2 3)
For n=1, n×Pi=3.14159
      2       6.28319
      3       9.42478
```

The box shortcut `` `B `` boxes one field; the `box` option (to **∆F**) boxes every
field. A code field ending in `↓` is self-documenting: its source is shown
above its value.

```
    ∆F 'f:{`B f} ≢f:{`B ≢¨f}'
f:┌───┬──┬─────────┐ ≢f:┌─────┐
  │   │  │┌─┬─┬───┐│    │2 1 3│
  │1 0│12││1│0│0 1││    └─────┘
  │   │  │└─┴─┴───┘│           
  └───┴──┴─────────┘           
      
   names←  ⍪'Ted' 'Mary' 'Sam'
   scores← ⍪(70 66 44) (82 88 92) (90 77 83)
   Ave← +/÷≢
   (box: 1) ∆F '{names↓}{scores↓}{1⍕Ave¨scores↓}'
┌──────┬──────────┬─────────────┐
│names↓│ scores↓  │1⍕Ave¨scores↓│
│ Ted  │ 70 66 44 │     60.0    │
│ Mary │ 82 88 92 │     87.3    │
│ Sam  │ 90 77 83 │     83.3    │
└──────┴──────────┴─────────────┘
```

The session library shortcut `£` can fetch utilities on demand, by default searching
in order <small>files in</small> `./MyDyalogLib` &#10132; <small>objects in the</small> `dfns` <small>workspace</small> &#10132; <small>files in</small> `./`:

```
⍝  Call hex from the dfns workspace.
   ∆F '{ £.hex 57005 48879 51966}'
 dead  beef  cafe
```

<p align="right"><sub><a href="#contents" title="Returns to top (TOC)">☰↑</a></sub></p>

## Install and load

Download or clone [thecatsam/f-string-apl](https://github.com/thecatsam/f-string-apl)
from GitHub. The file `∆F.dyalog` and the directory
`∆F` must be peers in your current working directory (`]cd` shows it):

```
∆F.dyalog          loader
∆F/
  FString.aplns    ∆F itself (namespace FString)
  Globals.aplns    load-time configuration
  LibUtils.aplns   session library autoload
  Shortcuts.aplf   code field shortcuts
  ParmDefs.apla    default library parameters
  README.html      in-APL help
  LICENCE          licensing doc
```

Load **∆F** into `⎕SE` (or another target namespace):

```
    ]load ∆F -target=⎕SE
```

This creates the namespace `⎕SE.FString`, containing `∆F`, and by default
prepends it to `⎕PATH`, so **∆F** can be called simply as `∆F`. It can always be
called in full as `⎕SE.FString.∆F`, and you may alias it, for example
 
```
   mydir.∆F← ⎕SE.FString.∆F
```

Paths such as `∆F/Shortcuts.aplf`, `∆F/ParmDefs.apla`, and `∆F/Help.html`
are resolved relative to the current directory when **∆F** is loaded, and the
help and parameter files are looked for relative to the then-current
directory when they are reloaded later. Keep the layout above intact.

Display the in-APL help (via Dyalog's HtmlRenderer, falling back to Ride)
with either:

   `∆F⍨ 'help'`    or    `'help' ∆F ⍬`

The help information is displayed in an HTML document that can remain open independently.
(Press the escape key, command-Q, or command-W to close the window).

<p align="right"><sub><a href="#contents" title="Returns to top (TOC)">☰↑</a></sub></p>

## Call syntax

| Call | Meaning |
| --- | --- |
| `∆F fstr` | Evaluate f-string `fstr` with default options; return a character matrix. |
| `∆F fstr arg1 arg2 …` | As above with arguments; the args may be referenced from code fields with omega shortcuts. |
| <code>options&nbsp;∆F&nbsp;fstr&nbsp;<small>[arg1&nbsp;arg2&nbsp;…]</small></code> | As above, with positional or keyword options (see [Options](#options)). |
| `'help' ∆F ⍬` *or* `∆F⍨ 'help'` | Display help; the right argument is ignored. See [Special calls](#special-calls). |

Details:

- `fstr` is a character vector, or a vector of character vectors. The *former* is the
  typical style for most expressions:

  ```
     ∆F  'If the radius is {`⍵1}, the area is {○`⍵1*2}' 10
   If the radius is 10, the area is 314.1592654
  ```

  The *latter* form&mdash; which is automatically
  enlisted (`∊`) with nothing added between the pieces&mdash; lets
  an f-string span source lines using APL array notation. When there are no following
  arguments, as here, enclose it (via `⊂`) or add a dummy argument (like `⍬`), so the pieces are not taken
  as separate arguments.

  ```
     radius← 10 
     ∆F ( 
        'If the radius is '
        '{radius}, '
        'the area is '
        '{○radius*2}'
     ) ⍬
   If the radius is 10, the area is 314.1592654
  ```

- Arguments after the f-string form a strand. Enclose any argument that is
  not a scalar or a simple vector of scalars as needed, for example
  `∆F '…' (11 15 20)` passes one vector argument, while
  `∆F '…' 11 15 20` passes three scalar arguments.
- On success ∆F returns a character matrix of at least one row (an empty
  f-string, `∆F ''`, returns shape `1 0`), unless the `dfn` option asks for
  a precomputed dfn instead. On failure it signals an APL error; by default
  the error message is prefixed with `∆F`.
- Fields are evaluated left to right, so side effects&mdash; e.g. setting/values of variables&mdash; happen in that order.
  Within a field, normal APL right-to-left evaluation applies.
- Code fields run in the caller's environment: names resolve there (and via
  `⎕PATH`), not inside `FString`.

<p align="right"><sub><a href="#contents" title="Returns to top (TOC)">☰↑</a></sub></p>

## Options

Options are given as the left argument to **∆F**, either *positionally* as a
boolean vector or *by keyword* as a namespace in APL array notation. Omitted
options take the defaults shown. Option values must be boolean (`0` or `1`),
except `dfn`, which may also be `¯1`.

Defaults, in positional order and by keyword:

```
0 0 0 1 0 1    ⍝ dfn, verbose, box, auto, inline, cache
(
   dfn: 0 ◇ verbose: 0 ◇ box: 0 
   auto: 1 ◇ inline: 0 ◇ cache: 1
)
```

| # | Keyword | Default | Meaning |
| --- | --- | --- | --- |
| 0 | `dfn` | `0` | `1`: return a dfn that produces the matrix when called, instead of the matrix itself. `¯1`: return the source code of that dfn as a character vector. See [Precomputed dfns and caching](#precomputed-dfns-and-caching). |
| 1 | `verbose` | `0` | `1`: display the generated APL code before executing it, render `` `◇ `` newlines visibly as <big><big>`␤`</big></big>, and report session library autoloads. |
| 2 | `box` | `0` | `1`: box every field separately, except *null space fields*  `{}`; these are discarded after separating their neighbours, so they get no box. |
| 3 | `auto` | `1` | `0`: never autoload session library objects for this call; objects already in the library remain usable. `1` honours the library parameters. |
| 4 | `inline` | `0` | `1`: embed the code of each shortcut used in the generated code, instead of using their names in `FString`. This makes the dfn largely standalone, though session library references (`£`) still point at the library namespace. <small>Experimental: there suprisingly appears to be no performance benefit or cost!</small> |
| 5 | `cache` | `1` | `1`: reuse code generated for an earlier call with the same f-string and options. `0`: rescan the f-string on every call. |

Positional options may be truncated on the right; a scalar sets `dfn` only,
so `1 ∆F t` is `(dfn: 1) ∆F t`, and `0 1 1 ∆F t` is
`(verbose: 1 ◇ box: 1) ∆F t`. Extra positional elements signal an error.
Keyword options may be given in any order and subset, for example
`(verbose: 1 ◇ auto: 0) ∆F t`. The `verbose` and `inline` defaults come from
the load-time globals `VERBOSE_RUNTIME` and `INLINE_DEF`.

Box mode is often the fastest way to see how an f-string was split into
fields:

```
   (box: 1) ∆F 'abc{}def{}{}ghi{""}jkl{ }mno'
┌───┬───┬───┬┬───┬─┬───┐
│abc│def│ghi││jkl│ │mno│
└───┴───┴───┴┴───┴─┴───┘
```

Note that a code field returning a null value, such as `{""}`, still gets a
(zero-width) box, while a null space field `{}` does not.

<p align="right"><sub><a href="#contents" title="Returns to top (TOC)">☰↑</a></sub></p>

## Fields

As you know by now, an f-string is a mixture of three kinds of field. ∆F inserts no automatic
spacing between fields; all spacing is under your control.

| Field | Syntax | Example |
| --- | --- | --- |
| Text | literal Unicode text | `` Cats`◇and`◇dogs! `` |
| Code | `{` APL code `}` | `{tempC}`, `{"F5.1" $ cv}` |
| Space | `{` spaces `}` | `{ }`, `{     }`, `{}` |

Each field is formatted behind the scenes with `⎕FMT`, so numbers, nested arrays, and
higher-dimensional arrays display as APL would display them. Fields are
top-aligned and padded below to the height of the tallest field.

### Text fields

Text is literal, including any Unicode characters. The escape character is
the backtick (configurable at load time; see
[Load-time configuration](#load-time-configuration)):

- `` `⋄ `` <small>(`⎕UCS 8900`)</small> and `` `◇ `` <small>(`⎕UCS 9761`)</small> insert a newline (actually <small>`⎕UCS 13`</small>, a carriage return) into text and quoted strings.
  In verbose mode it is rendered as the visible <big>`␤`</big>. 
- `` `{ `` and `` `} `` insert literal braces. A lone `}` in text needs no
  escape, but `` `} `` is accepted.
- <code>``</code> (two backticks) inserts one literal backtick.
- A backtick before any other character is literal: both characters appear.

Adjacent multiline text fields would otherwise merge into one rectangle.
Separate them with a space field:

```
   ∆F 'Felix`◇Dumbo`◇Mickey{ }the{ }cat`◇elephant`◇mouse'
Felix  the cat     
Dumbo      elephant
Mickey     mouse 
```

### Space fields

A space field is comprised of braces with zero or more spaces 
inside: <code>{&nbsp;}</code> is one column of
spaces, <code>{&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;}</code> is five, 
and `{}` is a null space field of width zero.
The field is as tall as the tallest neighbouring field. For very wide gaps,
use a code field expression instead, for example `{15⍴""}`. A null space field's
only job is to separate adjacent fields, typically two text fields, so each
is formatted in its own rectangle:

```
   ∆F 'Cat`◇Elephant `◇Mouse{}Felix`◇Dumbo`◇Mickey'
Cat      Felix
Elephant Dumbo
Mouse    Mickey
```

### Code fields

A code field is a dfn body in braces. It may contain arbitrary APL:
variables, ∆F shortcuts, APL expressions of any shape, depth, and type, multiple statements
separated by `⋄`, guards, and local assignments. It must return a value on
every path; that value becomes the field. It may not include comments.

```
   name← 'Fred' ◇ age← 43
   ∆F 'The patient''s name is {name}. {name} is {age} years old.'
The patient's name is Fred. Fred is 43 years old.

   tempC← ⍪35 85
   ∆F 'The temperature is {tempC}{2 2⍴"°C"} or {32+tempC×9÷5}{2 2⍴"°F"}'
The temperature is 35°C or  95°F.
                   85°C    185°F
```

Points to remember:

- Braces nest, so a code field may contain inner dfns: `{{⍵+1} 41}`.
  Braces inside quoted strings do not count.
- Inside a code field, *unescaped* `⍵` is assigned the whole right argument to ∆F: the f-string
  followed by any extra arguments. Prefer the omega shortcuts below for
  picking out individual arguments. No left argument `⍺` is supplied.
- Regular assignments in a code field are local to that field's dfn and do not
  persist into the caller or into later fields. To keep state, assign into
  the session library (`£.ctr←0`) or another namespace.
- Shortcuts (next sections) are recognised anywhere in a code field outside
  quoted strings, including inside nested dfns.
- Outside quoted strings, a backtick in a code field must start a shortcut or an omega expression. Anything else is an error, as is an
  unknown shortcut letter such as `` `X ``. Current shortcut letters are uppercase only.
- An unpaired `{` or an unpaired quote in a code field is an error.

### Quoted strings in code fields

Code fields accept three quote styles. By default these are double quotes,
APL single quotes, and guillemets `« »`; more or different pairs can be enabled at load
time.

```
   ∆F '{"like «this» one"}'
   ∆F '{«like "this" or ''this''»}'
   ∆F '{''shown like ''''this'''', "this" or «this».''}'
```

- To include the closing quote character inside its own string, double it:
  `{"like ""this"" example"}`, `{«or «this»» one»}`. Backtick escapes do not
  do this job. The opening quote of a pair such as `«` is an ordinary
  character inside the string.
- `` `◇ `` and `` `⋄ `` insert a newline inside a quoted string, and
  `` `` `` inserts one backtick. A backtick before any other character is
  literal.
- Braces, `$`, `%`, `£`, `⍹`, and shortcut sequences are not special inside
  a quoted string.
- The clumsiness of the single-quote examples is only because the whole
  f-string is itself an APL single-quoted literal, so every `'` in it must
  be doubled at the APL level.

### Escapes at a glance

| Escape | Inserts | Where |
| --- | --- | --- |
| `` `◇ ``| newline (`⎕UCS 13`) | text fields, quoted strings |
| `` `` `` | backtick | text fields, quoted strings |
| `` `{ `` | `{` | text fields |
| `` `} `` | `}` | text fields |

Any other backtick in a text field or quoted string is literal. In a code
field outside a quoted string, backtick sequences are shortcuts, described
below.

<p align="right"><sub><a href="#contents" title="Returns to top (TOC)">☰↑</a></sub></p>

## Arguments and omega shortcuts

Omega shortcuts select arguments after the f-string, independently of
`⎕IO`. They are valid only in code fields, outside quoted strings. `⍹`
(omega-underscore, <small>`⎕UCS 9081`</small>) is a synonym for `` `⍵ `` in every form.

| Form | Meaning |
| --- | --- |
| `` `⍵0 `` or `⍹0` | The f-string itself. Explicit only. |
| `` `⍵dd `` or `⍹dd` | The `dd`-th argument after the f-string, i.e. `(dd+⎕IO)⊃⍵`. `dd` is a non-negative integer, independent of index origin. |
| `` `⍵ `` or `⍹` | The "next" argument: one more than the most recent omega expression to its left in the f-string, or argument 1 if there is none. |

Omega expressions are counted textually, left to right across the whole
f-string, including inside nested dfns. An explicit `` `⍵5 `` sets the
counter, so a following bare `` `⍵ `` means `` `⍵6 ``. The selected argument
must exist, or evaluation signals an index error.

```
   C2F← 32+9×÷∘5
   ∆F 'The temp is {"I2" $ `⍵1}°C or {"F5.1" $ C2F `⍵1}°F' (11 15 20)
The temp is 11°C or 51.8°F
            15      59.0
            20      68.0

   a← ↑'elephants' 'cats' 'rhinoceroses'
   ∆F '{`⍵ `J a}  {`⍵ `J a}  {`⍵ `J a}' ¯1 0 1
elephants      elephants       elephants
cats              cats              cats
rhinoceroses  rhinoceroses  rhinoceroses
```

The f-string itself is available as `` `⍵0 `` (but never as `` `⍵ ``):

```
   bL bR← '«»'
   ∆F 'Our string {bL, `⍵0, bR} has {≢`⍵0} chars.'
Our string «Our string {bL, `⍵0, bR} has {≢`⍵0} chars» has 47 chars.
```

<p align="right"><sub><a href="#contents" title="Returns to top (TOC)">☰↑</a></sub></p>

## Self-documenting code fields

If the last non-space character of a code field is `→` or `↓`, the
field is self-documenting: its source text is displayed alongside its value.
`→` puts the source to the left of the value; `↓` centres it above
the value. Spaces immediately before and after the symbol are preserved
verbatim in the output.

```
   name←'John Smith' ◇ age← 34
   ∆F 'Current employee: {name → }, {age→ }.'
Current employee: name → John Smith, age→ 34.

   ∆F 'Current employee: {name↓} {age↓}.'
Current employee:  name↓     age↓.
                  John Smith  34
```


<p align="right"><sub><a href="#contents" title="Returns to top (TOC)">☰↑</a></sub></p>

## Shortcuts

Shortcuts are concise names for useful functions, valid in code fields
outside quoted strings. They are ordinary APL functions under the covers.

| Shortcut | Name | Syntax | Meaning |
| --- | --- | --- | --- |
| `` `A ``, `%` | Above | `[⍺] % ⍵` | Centre `⍺` above `⍵`. Omitted `⍺` is a blank line. |
| `` `B `` | Box | `` [⍺]`B ⍵ `` | Box `⍵`, including scalars and vectors. Optional `⍺` is passed to `disp` (from the *dfn* workspace). |
| `` `C `` | Commas | `` [⍺]`C ⍵ `` | Insert separators into the integer part of each number or numeric string in `⍵`. Default: a comma every 3 digits. |
| `` `D ``, `` `T `` | Date-time | `` [⍺]`T ⍵ `` | Format `⎕TS`-style timestamp(s) `⍵` with *string* template `⍺`, default `'%ISO%'`. |
| `` `F ``, `$` | Format | `[⍺] $ ⍵` | Exactly `[⍺] ⎕FMT ⍵`. |
| `` `G `` | GetUrl | `` [⍺]`G ⍵ `` | Fetch the text at URL `⍵`. `⍺=1` (default): cleaned text as a vector of lines. `⍺=0`: raw text. |
| `` `J `` | Justify | `` [⍺]`J ⍵ `` | Justify each row of `⍵` left (`'L'` or `¯1`, the default), centre (`'C'` or `0`), or right (`'R'` or `1`). |
| `` `L ``, `£` | Session library | `£`, `£.name` | Reference the private session library namespace or associated objects, with autoload. See [Session library](#session-library). |
| `` `Q `` | Quote | `` [⍺]`Q ⍵ `` | Recursively put character scalars, vectors, and rows of character arrays in quotes, doubling internal closing quotes. Non-character data is unchanged. Default quotes are APL single quotes. |
| `` `S `` | Serialise | `` [⍺]`S ⍵ `` | Show `⍵` in APL array notation. `⍺=0` (default): tabular. `⍺=1`: compact, with `◇` separators. |
| `` `W `` | Wrap | `` [⍺]`W ⍵ `` | Wrap each row of the simple arrays in `⍵` in left and right decorators from `⍺`. Default decorator is a single quote on both sides. |
| `` `⍵dd ``, `⍹dd` | Omega, explicit | `` `⍵1 `` | Argument `dd` after the f-string. |
| `` `⍵ ``, `⍹` | Omega, implicit | `` `⍵ `` | Next argument after the f-string. |
| `→`, `↓` at field end | Self-documenting | `{name→}`, `{name↓}` | Show the field source beside or above its value. |

Notes on individual shortcuts:

- **Above** (`` `A ``, `%`) formats both arguments with `⎕FMT`, centres the
  narrower over the wider, and stacks them. It is the usual way to add a
  heading over a column:

  ```
     ∆F '{"Employee" % ⍪`⍵1} {"Age" % ⍪`⍵2}' ('John Smith' 'Mary Jones')(29 23)
  Employee    Age
  John Smith  29
  Mary Jones  23 
  ```

- **Box** (`` `B ``) boxes even simple scalars and vectors, unlike Dyalog's
  `]box` display mode. The optional left argument is the options argument
  to `⎕SE.Dyalog.Utils.disp`, default `0`.

- **Commas** (`` `C ``) needs no field-width guesswork, unlike the `⎕FMT`
  `C` specifier. The left argument may give the group size `n`, the
  separator character `s`, or both, in either order: `4`, `'_'`,
  `4 '_'`, `'_' 4`, and the character vectors `'5_'` and `'_5'` are all
  accepted; omitted parts default to `3` and `','`. Only the integer part
  is grouped; the fractional part and exponent are left alone, and other
  characters mixed in with the digits are tolerated. The separator may
  even be a newline, written `` "`◇" ``, putting each group on its own line.

  ```
     sun_core← 15E6
     ∆F 'The sun''s core is at {`C sun_core}°C.'
  The sun's core is at 15,000,000°C.
  ```

- **Date-time** (`` `T ``, alias `` `D ``) calls `⎕DT` on an APL timestamp. The
  right argument is one timestamp or several (for example a vector of
  timestamp vectors); trailing timestamp elements may be omitted and are
  treated as `0`. The left argument is a `⎕DT` template; see the Dyalog
  documentation for version 21.

  ```
     ∆F 'It is now {"t:mm pp" `T ⎕TS}.'
  It is now 8:08 am.

     ∆F '{"D MMM YYYY ''was a'' Dddd." `T 2025 01 01}'
  1 JAN 2025 was a Wednesday.
  ```

- **Format** (`$`, alias `` `F ``) is `⎕FMT`, monadic or dyadic.

- **GetUrl** (`` `G ``) prepends `https://` if the URL contains no `://`.
  It loads Dyalog's `HttpCommand` on first use. With the default `⍺=1` it
  strips scripts, styles, comments, and tags, unescapes the common HTML
  entities, and returns the remaining text as a vector of lines with blank
  lines collapsed; with `⍺=0` it returns the raw response text. It signals
  a domain error if HttpCommand is unavailable, the URL is invalid, or the
  URL cannot be found.

  ```
   ⍝ Show the first line of the website at dyalog.com
     ∆F'{ ⊃`G "dyalog.com"}'
	Dyalog - Dyalog APL - Array-Oriented Programming Language 
  ```

- **Justify** (`` `J ``) justifies each row of
  `⎕FMT ⍵`, depending on the left argument: if `"R"` or `1`, it right justifies; if `"L"` or `¯1`, jusifies left; if `0`, it centers the text.  Numbers are shown with maximum
  print precision. 
  An invalid left argument signals a domain error.

  ```
      ∆F '{1`J ["Elephant"⋄ "Cat" ⋄ "A"]}'
   Elephant
        Cat
          A
   ```

- **Quote** (`` `Q ``) distinguishes character data from numeric data. The
  left argument gives the quote pair: a scalar is used on both sides, and
  a two-element argument gives left and right quotes, as in `'«»'`. Rows of
  a character matrix are quoted individually; a character vector is quoted
  whole; nesting is scanned recursively.

  ```
     iv← 1 2 '3' 4 '5'
     ∆F '{iv}'
  1 2 3 4 5
     ∆F '{`Q iv}'
  1 2 '3' 4 '5'
  ```

- **Serialise** (`` `S ``) displays data arrays and namespaces (name classes
  2 and 9) in APL array notation, via `⎕SE.Dyalog.Array.Serialise`, much as
  `]APLAN.output on` would. If the object contains a function or operator,
  or cannot be serialised, it is displayed unformatted instead.

 <small>

  ```
     ∆F '{ `S (scal: 3 ◇ vec: ⍳3 ◇ mx: 3 3⍴⎕A ◇ vv: "cats" "dogs" )}'
  (
    mx:[
     'ABC'
     'DEF'
     'GHI'
    ]
    scal:3
    vec:0 1 2
    vv:(
     'cats'
     'dogs'
    )
  )
     ∆F '{ 1 `S (scal: 3 ◇ vec: ⍳3 ◇ mx: 3 3⍴⎕A ◇ vv: "cats" "dogs" )}'
  (mx:[◇'ABC'◇'DEF'◇'GHI'◇]◇scal:3◇vec:0 1 2◇vv:('cats'◇'dogs'◇)◇)
  ```

  </small>

- **Wrap** (`` `W ``) decorates every row of every simple array in its right
  argument, numeric or character, recursing into nesting. The left argument
  `⍺` supplies the decorators as `0⊃2⍴⍺` (left) and `1⊃2⍴⍺` (right): a
  scalar or single enclosed string is replicated to both sides, so `'[]'`
  brackets each row, while a suffix alone needs an explicit empty left
  decorator, as in `(⍬ '°C')` or `'wins ' ''`. Unlike `` `Q ``, Wrap does
  not double quote characters inside the wrapped text.

  ```
     ∆F '{"[]" `W ("cats")(⍳2 2 1)(2 2⍴⍳4)(3 3⍴⎕A) }'
   [cats]   [0 0 0]   [0 1]  [ABC]
            [0 1 0]   [2 3]  [DEF]
                             [GHI]
            [1 0 0]
            [1 1 0]
  ```

<p align="right"><sub><a href="#contents" title="Returns to top (TOC)">☰↑</a></sub></p>

## Session library

`£` (alias `` `L ``) denotes a private namespace, `⎕SE.FString.userLibrary`,
when ∆F is loaded into `⎕SE`, that persists for the APL session. Use it for
utilities you want on hand in code fields, and for state that must survive
between ∆F calls, without cluttering your own namespace. Reloading ∆F
discards the library and its contents; reloading library parameters with
`∆F⍨ 'parms'` does not.

Objects can be placed there explicitly, by assignment or by copying:

```
   ∆F '{"sieve" "to" £.⎕CY "dfns"}{£.sieve 2 £.to 100}'
2 3 5 7 11 13 17 19 23 29 31 37 41 43 47 53 59 61 67 71 73 79 83 89 97

   ∆F '{ ⍬⊣£.ctr←0 }'         ⍝ Initialise £.ctr.
   t← 'We''ve been called {£.ctr← £.ctr+1} times.'
   ∆F t
We've been called 1 times.
   ∆F t
We've been called 2 times.
```

`£` on its own is the namespace reference, so ordinary namespace operations
work: `£.⎕NL ¯3`, `£.(name1 name2)`, and so on. Only the `£.name` form
triggers autoload, described next.

### Autoload rules

When a code field references `£.name` (or `` `L.name ``) and `name` is not
yet defined in the library, ∆F tries to load it during its scan of the
f-string, before any field is evaluated, searching in order:

1. directory `./MyDyalogLib`,
2. workspace `dfns`,
3. directory `./`.

The search path, file types, and related behaviour are configurable; see
[Library parameters](#library-parameters). With the defaults, utilities
from the `dfns` workspace are available on first use:

```
   ∆F '{ ⍸ 1 £.pco ⍳60 }'
2 3 5 7 11 13 17 19 23 29 31 37 41 43 47 53 59
```

The rules, precisely:

- Autoload is attempted at most once per name per ∆F call, the first time
  the name is seen in the scan, whether or not the code containing it is
  eventually executed. A name already in the library, or not a valid APL
  name, is not loaded.
- For a qualified name `£.nm1.nm2`, the first segment `nm1` is loaded,
  presumed to be a namespace; the whole namespace comes with it.
- A simple assignment `£.name←value` never autoloads: you are defining the
  object. As usual in APL, an existing object can only be reassigned a
  value of a compatible class. A modified assignment such as `£.name+←1`
  does autoload first if needed.
- Other forms, such as `£.(name1 name2)` or `£.⎕NC "name"`, never autoload.
- `(auto: 0)` disables autoload for one call; objects already loaded still
  work, and explicit assignment and `⎕CY` still work. Autoload also stays
  off if the library parameters set `auto: 0`, or if ∆F was loaded with
  the `LIB_AUTO` global set to `0`.
- If the object cannot be found or loaded, the default behaviour
  (the *global* `SIGNAL_LIB_ERRS←0`) is quiet unless the option `verbose` is set: the failure is
  reported as information only, and the expected APL error (typically a
  value error) is signalled later if and when the code field actually
  executes. Code that is guarded off therefore does not error. With
  `SIGNAL_LIB_ERRS←1` at load time, the error is signalled during
  the scan even if the code never runs.
- With the ∆F option `(verbose: 1)`, or library parameter  `verbose: 1`, each
  autoload is reported, for example:
  `∆F: Copied "pco" into £ibrary from "ws:dfns"`. Later uses of an object
  already in the library are quiet.
- Because generated code is cached, a repeated identical call does not
  rescan the f-string and so does not retry autoload. After deleting a
  library object, replacing a library file, or changing parameters, use
  `(cache: 0)` once to force a rescan. See
  [Precomputed dfns and caching](#precomputed-dfns-and-caching).

### Library parameters

Default parameters live in `∆F/ParmDefs.apla`. User parameters live in a
file named `.∆F` in the current directory, in APL array notation, as a
namespace. The file is optional: with no `.∆F`, the defaults are used
as they stand, and any parameter may be omitted to keep its default.

After editing `.∆F`, apply the changes without losing library objects:

```
   ∆F⍨ 'parms'     ⍝ reload and display parameters
   ∆F⍨ 'parms-c'   ⍝ same, compact display
   ∆F⍨ 'path'      ⍝ display the effective search path
```

These display their result and return an empty `1 0` matrix.

The parameters are:

| Parameter | Default | Meaning |
| --- | --- | --- |
| `auto` | `1` | `1`: autoload undefined `£.name` objects. `0`: never autoload. |
| `verbose` | `⎕NULL` | `1`: report autoloads and parameter loading. `⎕NULL` means take the `VERBOSE_RUNTIME` global. |
| `path` | `(`<br>&nbsp;`'MyDyalogLib/'`<br>&nbsp;`(`<br>&emsp;`'dfns'`<br>&nbsp;`)` <br>&nbsp;`'./'`<br>`)` | Directories and workspaces to search, left to right. |
| `prefix` | `⍬` | File name prefixes to try in each directory. Ignored for workspaces. |
| `suffix` | see below | File suffixes to try, in order, each with its leading dot. Ignored for workspaces. |

In `path`, a simple character vector is a directory, and a vector of
character vectors is a list of workspaces to copy from with `⎕CY`, in
order. Only the named object is copied from a workspace, not anything it
may reference there. For directories, candidate file names are built from
each `prefix` in turn, then each `suffix` in turn, so the search order is:
path entry, then prefix, then suffix. For example, with
`(prefix: '∆F_' 'MyLib/' ⋄ suffix: ⊂'.aplf')`, the name `mydfn` is sought
as `∆F_mydfn.aplf` and then `MyLib/mydfn.aplf` in each directory.

The first candidate file that exists decides the outcome: if it fails to
load, or loads without defining the requested name, the search stops with
an error rather than falling through to later candidates. A file fixed
with `⎕FIX` may define several objects; all of them stay in the library,
but the requested name must be among them. To disable autoload entirely,
set `auto: 0` here, use `(auto: 0)` per call, or set the `LIB_AUTO` global
to `0` before loading ∆F.

An example `.∆F` that searches two directories and two workspaces, with a
file name prefix:

```
(
  auto: 1
  verbose: 0
  path: ('MyDyalogLib' ⋄ ('dfns' 'myDfns') ⋄ '.' ⋄)
  prefix: ⊂'∆F_'
  suffix: ('.aplf' ⋄ '.apla' ⋄ '.aplo' ⋄ '.apln' ⋄ '.json' ⋄ '.dyalog' ⋄ '.txt' ⋄ '.aplv' ⋄ '.aplvv' ⋄ '.aplm')
)
```

### Library file types

The default suffix list, in search order, is `.aplf`, `.apla`, `.aplo`,
`.apln`, `.json`, `.dyalog`, `.txt`, `.aplv`, `.aplvv`, `.aplm`. Put the
suffixes you use most first. A suffix not in the list is never tried;
adding your own suffix enables that file type, handled like `.dyalog` with
an array-notation fallback.

| Suffix | Action on load |
| --- | --- |
| `.aplf`, `.aplo`, `.apln`, `.dyalog` | `⎕FIX` the file into the library. The requested name must be among the objects fixed. The expected class (function, operator, namespace) is not enforced. |
| `.apla` | Deserialise APL array notation and assign the resulting array or namespace. |
| `.json` | Parse as JSON5 (nulls become `⎕NULL`) and assign the resulting namespace. |
| `.txt`, `.aplv` | Assign the file contents as a character vector with line feeds. |
| `.aplvv` | Assign as a vector of character vectors, one per line. |
| `.aplm` | Assign as a character matrix. |
| any other suffix you add | Try `⎕FIX`; if that fails, deserialise as APL array notation and assign. |


<p align="right"><sub><a href="#contents" title="Returns to top (TOC)">☰↑</a></sub></p>

## Precomputed dfns and caching

By default, ∆F caches the code generated for each f-string together with
the options used (all options except `cache` itself), so repeated calls
with the same f-string and options skip the scan. The cache holds up to
100 entries by default (`FS_CACHE_MAX` global), trimming back to 50
(`FS_CACHE_KEEP`) when full; it can be disabled at load time with
`FS_CACHE_ENABLED`, or per call with `(cache: 0)`, which is also the way
to force a rescan after library objects or parameters change.

For a heavily used f-string, `(dfn: 1)` goes further: ∆F returns a dfn
that produces the same matrix when called, with no scanning at all. The
dfn's right argument is the vector of extra arguments only; the f-string
is embedded in the dfn and remains available inside it as `` `⍵0 ``.

```
   cv← 11 30 60
   t← 'The temperature is {"I2" $ `⍵1}°C or {"F5.1" $ 32+9×`⍵1÷5}°F'
   T← (dfn: 1) ∆F t        ⍝ or: T← 1 ∆F t

   ∆F t cv
The temperature is 11°C or  51.8°F
                   30       86.0
                   60      140.0

   T ⊂cv                   ⍝ one vector argument, enclosed
The temperature is 11°C or  51.8°F
                   30       86.0
                   60      140.0
```

Calling conventions for the returned dfn `T`:

- No extra arguments: `T ⍬`.
- Several extra arguments: pass them as a strand, `T arg1 arg2`, exactly
  as they would follow the f-string in a ∆F call.
- One extra argument that is a character vector or a non-simple array:
  enclose it, as in `T ⊂cv` above, so it is taken as a
  single argument rather than as a vector of arguments.

The dfn evaluates its code fields in the environment where it is called,
just as ∆F does, so it sees the current values of the variables it
references. Combining `(dfn: 1 ◇ inline: 1)` embeds the shortcut code in
the dfn, making it independent of the `FString` namespace except for
session library references, which still point at the library namespace,
and Dyalog system services such as `disp`, array serialisation, and
HttpCommand. `(verbose: 1)` with `(dfn: 1)` displays the generated dfn
source, including the embedded f-string, and still returns the dfn.

With `(dfn: ¯1)`, equivalently `¯1 ∆F t`, ∆F returns the output *f-string* source as a
character vector instead of fixing it as a dfn, which is handy for
inspecting exactly what an f-string compiles to, or for saving the
generated code. Combining it with `(verbose: 1)` displays the source as
well as returning it, with `` `◇ `` newlines rendered visibly as `␤` in
the returned text.

<p align="right"><sub><a href="#contents" title="Returns to top (TOC)">☰↑</a></sub></p>

## Future behaviours

Three proposed APL behaviours are available inside code fields, controlled
by the `FUTURES` load-time global, which defaults to `'⍥⊇…'` (all three
on). Remove a glyph from `FUTURES` and reload to disable that behaviour;
the glyph is then passed through untouched.

- **Depth, `⍥`**: Adám Brudzewsky's depth operator, extending circle
  diaeresis. Like rank `⍤`, but it selects array components by depth
  rather than rank: `f⍥d` applies `f` at depth `d`. See
  [Depth (operator)](https://aplwiki.com/wiki/Depth_(operator)) on the
  APL wiki.
- **Select / last, `⊇`**: dyadically, sane indexing, selecting cells of
  the right argument at the indices given on the left; monadically, the
  last cell of the argument, with scalars and empty arrays returned
  unchanged, so `⊇1 2 3` displays `3`. See
  [From](https://aplwiki.com/wiki/From) on the APL wiki.
- **Ellipsis, `…`**: a range function, like `to` in the `dfns` workspace
  extended to characters: `'a'…'j'` is `'abcdefghij'` and `1…10` is
  `1 2 3 4 5 6 7 8 9 10`, inclusive at both ends, with the step inferred
  from the first one or two items on the left when given. The ellipss is `⎕UCS 8230`. 
  See Adám B's
  [`to` documentation](https://dfns.dyalog.com/n_to.htm) in the *dfns* workspace.

<p align="right"><sub><a href="#contents" title="Returns to top (TOC)">☰↑</a></sub></p>

## Special calls

A character left argument selects a special call instead of an f-string
evaluation. The right argument is ignored, matching is case-insensitive,
and each call displays its result and returns an empty `1 0` matrix.
`∆F⍨ 'help'` and `'help' ∆F ⍬` are equivalent, and likewise for the rest.

| Left argument | Effect |
| --- | --- |
| `'help'` | Display Help information in a separate window. |
| `'parms'` | Reload library parameters from `∆F/ParmDefs.apla` and `./.∆F`, and display them, one element per line. Library objects are preserved. |
| `'parms-c'` | Same as `'parms'`, but with a compact display. |
| `'path'` | Display the effective library search path. |
| `'globals'` | Display all load-time globals and their values. |
| `'symbols'` | Display special hard-to-type symbols:<br>&emsp;Special: ⍹ £ `<br>&emsp;Futures: ⍥ ⊇ … |
| `'*'` | Display symbols, globals, library parameters, and library path. |

<p align="right"><sub><a href="#contents" title="Returns to top (TOC)">☰↑</a></sub></p>

## Load time configuration

Installation-level settings live in `∆F/Globals.aplns` and take effect when
∆F is loaded. Edit that file and reload to change them. `∆F⍨ 'globals'`
shows the current values.
> Installation-level settings are typically not reset after optional initial customization.

| Global | Default | Meaning |
| --- | --- | --- |
| `VERSION` | `'v.0.6.1'` | Package version. |
| `ADD_∆F_TO_PATH` | `1` | Prepend the `FString` namespace to `⎕PATH` at load time. |
| `TRAP_ERRORS` | `1` | Wrap errors from ∆F with a `∆F` message prefix, preserving the error number. `0` lets raw errors through, which can help debugging. |
| `VERBOSE_RUNTIME` | `0` | Default for the `verbose` option. |
| `VERBOSE_LOADTIME` | `0` | Report progress while loading. |
| `ESCAPE_CHAR` | `` '`' `` | The escape character used in f-strings. Must be a scalar; empty means backtick. All syntax in this document assumes the default. |
| `QUOTES_SUPPLEMENTAL` | `'«»'` | Extra quote pairs for code fields, as left/right pairs. May be empty. |
| `QUOTE_STYLES` | see file | A menu of ready-made quote pairs (French, Japanese, German, Chinese styles) to assign to `QUOTES_SUPPLEMENTAL`. Several pairs may be enabled at once. |
| `INLINE_DEF` | `0` | Default for the `inline` option. |
| `FUTURES` | `'⍥⊇…'` | Which future behaviours are recognised in code fields. |
| `LIB_AUTO` | `2` | Session library autoload: `2` load default and user parameters, `1` default parameters only, `0` no autoload services (the `£` namespace still exists). |
| `LIB_PARM_FI` | `'∆F/ParmDefs.apla'` | Default library parameter file. |
| `LIB_USER_FI` | `'.∆F'` | User library parameter file, relative to the current directory. |
| `LIB_SRC_FI` | `'∆F/LibUtils.aplns'` | Library autoload source file. |
| `HELP_HTML_FI` | `'∆F/README.html'` | Help file loaded at load time, or on demand. |
| `SRC_FI` | `'∆F/FString.aplns'` | Main source file, used by the loader. |
| `OPTS_KW`, `OPTS_DEFval`, `OPTS_DEFns` | see file | Option names, default values, and defaults as a namespace. |
| `FS_CACHE_ENABLED` | `1` | Enable the generated-code cache for all calls. |
| `FS_CACHE_MAX`, `FS_CACHE_KEEP` | `100`, `50` | Cache size limit, and the number of entries kept when trimming. Keep the second well below the first. |
| `SIGNAL_LIB_ERRS` | `0` | `1`: signal library autoload failures during the scan, even for code that never executes. `0`: report only when verbose, and let execution raise the error if the code runs. |
| `KEEP_SRC_CM` | `0` | Keep source comments in the loaded `FString` and library namespaces. |

<p align="right"><sub><a href="#contents" title="Returns to top (TOC)">☰↑</a></sub></p>

## Limitations and known issues

- **Dyalog 20 or later is required. (Version 21, if the Date or Time shortcut is used.)** 
Keyword options and APL array
  notation parameters depend on it.
- **Reserved glyphs in code fields.** Outside quoted strings, `$`, `%`,
  `£`, `⍹`, backtick sequences, and any enabled future-behaviour glyphs
  (`⍥`, `⊇`, `…`) always have their ∆F meanings. Enabling
  `⍥` in `FUTURES` (the default) augments its standard Dyalog meaning inside code fields.
- **Cached calls do not rescan.** Autoload is a scan-time side effect, so
  a cached call will not retry loading a library object that has since
  been deleted or replaced. Use `(cache: 0)` to force a rescan.
- **GetUrl needs the network** and Dyalog's HttpCommand, which is loaded on first
  use. The cleaned-text mode is a simple tag stripper, not an HTML parser.
- **Performance.** Scanning an f-string is interpreted APL and is
  relatively slow on first use. The code cache makes repeated calls much
  faster, and `(dfn: 1)` avoids scanning entirely. ∆F is designed for ease
  of use, ad hoc debugging, fine-grained formatting, and informal
  interaction, not for bulk output in a hot loop.

<p align="right"><sub><a href="#contents" title="Returns to top (TOC)">☰↑</a></sub></p>

## Copyright

Copyright © 2025, 2026 Sam the Cat Foundation. ∆F version 0.6.0. All rights reserved.
