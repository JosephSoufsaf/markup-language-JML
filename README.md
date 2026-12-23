# jml syntax

A `.jml` file is a list of notes, written in the order you think of them. Tags say where each note belongs. The compiler builds the organized views from the tags, and the file itself is never rearranged.

## 1. Notes

<<<<<<< HEAD
A Note is the fundamental unit of the language.

- It contains exactly one idea.
- It is independent of all other notes.
- It may have zero or more tags.
- It may have additional metadata.
- It is never moved after being written.
- Organization is achieved by referencing the note through its tags rather than changing its position in the source file.

# Structure

It follows the usual markup language structure.

- Parses a file into notes, assigning each one a number based on its position in the file.
- Reads optional settings written at the top of the file to decide which view, sort order and style to use.
- Reports every mistake with its line number, without stopping: the notes that can be read are still shown.
- Organizes the notes into a view (currently a flat view grouped by tag, and a tree view nested by tag).
- Sorts the chosen view, either alphabetically or by the order the notes were originally written in.
- Renders the view directly to HTML with Haskell, no intermediate file or second language involved.
- The main program opens the rendered HTML file in the browser.

Text -> Parser -> Organizer/Tree -> Render -> HTML page

Math and Python blocks have their own tokenizer and render, in the Math and Python folders.

# How to use it

Write a plain text file with one note per line. Add a tag to a note by writing @ followed by the tag name, right after the note's text. A note can have more than one tag by writing more @tags right after each other, with no space between them. A note with no @ at all is untagged.
=======
A note is **one line**. Write the idea, then its tags at the end of the line.
>>>>>>> f4b0975a85291d3c22a441afe0ea7d3efe335617

```
Buy milk @shopping@walmart
Finish the report @todo@work
Just a thought with no tag
```

| Line                         | Text             | Tags               |
| ---------------------------- | ---------------- | ------------------ |
| `Buy milk @shopping@walmart` | `Buy milk`       | shopping > walmart |
| `Just a thought`             | `Just a thought` | none               |

Blank lines are ignored. The text of a note is trimmed.

## 2. Tags

A tag is `@` followed by a **name**. A name is made of letters, digits and `_` (accented letters are fine). Nothing else: no spaces, no `-`, no `.`.

Several tags are written **together, with no spaces**. This is a **chain**, and it reads parent first:

```
@hello@goodbye
@hello_chocolate@goodbye_melon
```

<<<<<<< HEAD
This reads notes.jml, organizes the notes, writes the result to notes.html (next to your file), and opens it in your default browser automatically. Each tag section is collapsible, click it to expand or hide its contents. The page is a single file that works offline.

While you are writing, use watch mode. The page updates by itself every time you save, until you press Ctrl+C:

```
jml.exe --watch notes.jml
```

During development, the same commands are "cabal run jml -- notes.jml" and "cabal run jml -- --watch notes.jml".
=======
In `@a@b`, `a` is the parent of `b`.
>>>>>>> f4b0975a85291d3c22a441afe0ea7d3efe335617

### Where the tags go on a note line

<<<<<<< HEAD
# Blocks

A block gives several notes the same tags, written once. Blocks can be inside other blocks.

```
@study{
    Read chapter 3
    Do the exercises @homework
    @haskell{
        Maybe is how you say "this can fail"
    }
}
```

Three names are special when they are written right before a {. What is inside is not split into notes:

- @python shows code with colors.
- @math shows a formula, written with a normal keyboard. It is drawn with MathML.
- @drawing shows a Mermaid diagram.

```
@python{
def area(r):
    return 3.14 * r ** 2
}@code

@math{ x = (-b +- sqrt(b^2 - 4*a*c)) / (2*a) }@formulas

@drawing{
flowchart LR
    Idea --> Tag --> View
}@diagrams
```

Notes can also have **bold** and *italic* text. The full syntax is in documentation/grammar.md, and the demos folder has an example of everything.

# Settings at the top of a file
=======
The **last word** of the line is the chain, if it is a valid chain. Everything before it is the text. If the last word is not a valid chain, the whole line is text and the note has no tags.
>>>>>>> f4b0975a85291d3c22a441afe0ea7d3efe335617

| Line                             | Text                   | Tags      |
| -------------------------------- | ---------------------- | --------- |
| `something is written @category` | `something is written` | category  |
| `@wow @chocolate`                | `@wow`                 | chocolate |
| `hello @a more text`             | whole line             | none      |
| `bob@example.com`                | whole line             | none      |
| `hello @python`                  | `hello`                | python    |
| `hello @`                        | whole line             | none      |
| `hello @a@`                      | whole line             | none      |
| `hello @well-known`              | whole line             | none      |
| `@a`                             | (empty)                | a         |

An `@` with no name after it is never a tag, so there are no empty tags.

### Writing a literal `@`

To end a note with a literal `@word`, put a backslash before it: `mail bob \@home` gives the text `mail bob @home`.

## 3. Bold and italic

Inside the text of a note:

```
**bold**    *italic*
```

- An opening marker must be followed by a non-space, and a closing marker must be preceded by one.
- A marker that has no match stays as plain text: `2 * 3 * 4` and `price is **5` are not changed.
- Styles do not nest.
- Escapes: `\@`, `\*` and `\\` give a literal `@`, `*` and `\`.

## 4. Blocks of notes

A block gives several notes the same tags, written once. The tags before the `{` are the **path**, parent first.

### One line

Everything between `{` and the last `}` is one note. A chain at the end of the content **continues** the path.

```
@wow@chocolate{hello }
@wow@chocolate{hello @amazing}
@wow{}
```

| Line                             | Text           | Path                      |
| -------------------------------- | -------------- | ------------------------- |
| `@wow@chocolate{hello }`         | `hello`        | wow > chocolate           |
| `@wow@chocolate{hello @amazing}` | `hello`        | wow > chocolate > amazing |
| `@wow{}`                         | (empty note)   | wow                       |
| `@wow{use {x} here}`             | `use {x} here` | wow                       |

### Several lines

Write the opener alone on its line, then the notes, then a closing `}` (it may be indented, and nothing may follow it).

```
@wow{
    first idea
    @chocolate{
        second idea @amazing
    }
}
```

| Note        | Path                      |
| ----------- | ------------------------- |
| first idea  | wow                       |
| second idea | wow > chocolate > amazing |

Blocks **nest**, and the paths add up. A note inside a block can have its own tags, which continue the path.

Tags written **after** the closing `}` of a notes block are an error. Write the path before the `{`.

## 5. Raw blocks

A raw block holds text that is kept **exactly as written**: blank lines, `#` lines, braces and `@` characters are left alone. Its kind is chosen by a **reserved name**, written as the last tag before the `{`.

| Opener      | The body is                           |
| ----------- | ------------------------------------- |
| `@python{`  | Python code, with syntax highlighting |
| `@math{`    | math (see section 6)                  |
| `@drawing{` | a Mermaid diagram                     |

Tags can go **before** the opener and **after** the closing `}`. Together they form the path. The reserved name itself is not a tag.

```
@python{x = 1}@coding

@work@python{x = 1}@coding

@python{
def f(x):
    return {"a": x}
}@coding

@drawing{
graph TD
  A-->B
}@diagram
```

| Opener                       | Path          |
| ---------------------------- | ------------- |
| `@python{x = 1}@coding`      | coding        |
| `@work@python{x = 1}@coding` | work > coding |
| `@math{x^2}`                 | none          |

### Where a raw block ends

A raw block ends at the first line that starts with `}` at the **same indentation as the line that opened it** (column 0 for a block at the top level). A `}` that is indented more belongs to the code:

```
@python{
d = {
    'a': 1
    }
x = 2
}@c
```

This is one block. A `}` in column 0 inside the code would end the block early, so write the code indented deeper than the opener if it needs one.

### What the body looks like

- The indentation of the opener is removed from every line.
- Blank lines at the start and at the end are dropped. Blank lines in the middle are kept.
- Raw blocks can sit inside notes blocks.

### The reserved names are only special before a `{`

Everywhere else, `python`, `math` and `drawing` are ordinary tags: `remember this @python` files a note under `python`.

A reserved name must be the **last** tag before the `{`. `@python@code{` and `@python@math{` are errors.

## 6. Math

The body of an `@math{...}` block is written in a plain-keyboard notation, not LaTeX. There are no backslashes, and parentheses are the only way to group.

```
@math{ x = (-b +- sqrt(b^2 - 4*a*c)) / (2*a) }
@math{ sum(i=1..n) i = (n*(n+1))/2 }
@math{ int(0..1) x^2 dx = 1/3 }
@math{ lim(x->0) sin(x)/x = 1 }
@math{ A = [1 2; 3 4] }
@math{ "area of circle" = pi*r^2 }
```

The body is read in three steps: it is cut into **tokens** (section 6.1), the tokens are read into a **tree** that says what applies to what (section 6.2), and the tree is shown as MathML. Spaces are ignored everywhere except inside quotes.

### 6.1 Tokens

| Kind      | What it is                                      | Examples                                                                                                                                                                                  |
| --------- | ----------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Number    | digits, with an optional decimal part           | `42`, `3.14`                                                                                                                                                                              |
| Variable  | one letter, shown in italics                    | `x`, `n`                                                                                                                                                                                  |
| Functions | a word that is a function name                  | `sqrt`, `root`, `abs`, `sin`, `cos`, `tan`, `log`, `ln`                                                                                                                                   |
| Iterator  | a big operator                                  | `sum`, `prod`, `int`, `lim`                                                                                                                                                               |
| Name      | a Greek letter, shown upright                   | `alpha`, `beta`, `gamma`, `delta`, `epsilon`, `theta`, `lambda`, `mu`, `pi`, `sigma`, `phi`, `omega`, and the capitals `Gamma`, `Delta`, `Theta`, `Lambda`, `Pi`, `Sigma`, `Phi`, `Omega` |
| Symbol    | a named symbol, shown upright                   | `inf`                                                                                                                                                                                     |
| Operators | a sign                                          | `+` `-` `*` `/` `=` `<` `>` `+-` `->` `=>` `!=` `<=` `>=` `~=` `...` `..`                                                                                                                 |
| Structure | a character that groups or separates            | `(` `)` `[` `]` `;` `,` `^` `_`                                                                                                                                                           |
| Text      | anything between double quotes, kept as written | `"area of circle"`                                                                                                                                                                        |
| Unchanged | any other character, shown exactly as typed     | `@`, `$`, `%`, `!`, `&`, `{`, `}`                                                                                                                                                         |

How the characters are cut into tokens:

- A run of letters is one token if the **whole run** is a known word (a function, a big operator, a Greek name or a symbol). Otherwise every letter is its own variable: `xy` is `x` and `y`, and `sinx` is `s`, `i`, `n`, `x`. Words are case sensitive: `pi` is π, `Pi` is Π, and `PI` is three variables.
- A `.` belongs to a number only when a digit follows it, and a number has at most one decimal part. So `3.14` is one number, and `1..n` is `1`, `..`, `n`.
- When several operators start the same way, the longest one wins: `->` is read before `-`, and `...` before `..`.
- A multi-letter word that is **not** known is never an error. Put real words in quotes: `"area" = pi*r^2` gives text, while `area` would give four variables.
- A character that nothing else claims is not an error. It is shown as typed.

### 6.2 How the tokens are read

An **item** is one number, variable, name, text, sign, group `( )`, matrix `[ ]`, function call or big operator. A **factor** is an item with its `^` and `_` attached. A **term** is a factor, followed by any number of `/ factor`. A formula is a row of terms side by side.

| You type         | You get                                             |
| ---------------- | --------------------------------------------------- |
| `a/b`            | a stacked fraction                                  |
| `(x+1)/(x-1)`    | a fraction; the parentheses are not shown           |
| `x^2`, `x^(n+1)` | superscript                                         |
| `x_i`, `x_(i+1)` | subscript                                           |
| `x_i^2`, `x^2_i` | both on the same symbol (the order does not matter) |
| `e^-x`           | a `-` or `+` is allowed right after `^` or `_`      |

`/` takes **one factor** on each side, so:

| You type    | It is read as       | Because                                   |
| ----------- | ------------------- | ----------------------------------------- |
| `a+b/c`     | `a + (b/c)`         | `/` only reaches `b` and `c`              |
| `x^2/3`     | `(x^2)/3`           | the factor on the left includes its `^2`  |
| `a/b^2`     | `a/(b^2)`           | the factor on the right includes its `^2` |
| `a/b/c`     | `(a/b)/c`           | left to right                             |
| `n*(n+1)/2` | `n*` then `(n+1)/2` | `(n+1)` is the single item before the `/` |

To put a whole product or sum on one side of a fraction, group it: `(n*(n+1))/2`.

### Operators and symbols

| You type | You get | You type | You get |
| -------- | ------- | -------- | ------- |
| `*`      | ·       | `!=`     | ≠       |
| `+-`     | ±       | `<=`     | ≤       |
| `->`     | →       | `>=`     | ≥       |
| `=>`     | ⇒       | `~=`     | ≈       |
| `...`    | …       | `inf`    | ∞       |

Greek letters are written as their English name (see the table in 6.1). A capitalized name gives the capital letter: `Delta`, `Sigma`, `Omega`.

### Groups and commas

`( ... )` groups. The parentheses are shown, except around a side of a fraction. Commas inside parentheses are kept and shown: `(1, 2)`. A comma only separates arguments in `root(3, x)` and never in the limits of a big operator.

### Functions

| You type                                    | You get                                     |
| ------------------------------------------- | ------------------------------------------- |
| `sqrt(x)`                                   | square root                                 |
| `root(3, x)`                                | cube root (the first argument is the index) |
| `abs(x)`                                    | \|x\|                                       |
| `sin(x)` `cos(x)` `tan(x)` `log(x)` `ln(x)` | the name upright, then a normal group       |

`sqrt` and `abs` take exactly one argument, `root` exactly two, and all three must be followed directly by `(`. `sin(x)` is not special: it is the upright name `sin` followed by the group `(x)`, so in `sin(x)/x` only `(x)` goes on top of the fraction. Write `(sin(x))/x` to put the whole call on top.

### Big operators

The limits go in parentheses **right after** the name, and `..` separates the lower limit from the upper one. Whatever follows is the body.

| You type       | You get                                     |
| -------------- | ------------------------------------------- |
| `sum(i=1..n)`  | Σ with `i=1` below and `n` above            |
| `prod(i=1..n)` | Π with limits                               |
| `int(0..1)`    | ∫ with `0` below and `1` above              |
| `lim(x->0)`    | lim with `x→0` below (no `..`, so no upper) |
| `int`          | ∫ with no limits                            |

- The body is not part of the operator: in `sum(i=1..n) i`, the `i` is simply the next item.
- A `(` right after `sum`, `prod`, `int` or `lim` is **always** the limits. For an integral with no limits, write `int x^2`, not `int(x^2)`.
- A limit may be left empty: `int(..1)` has only an upper limit.

This part of the syntax may change (see section 12).

### Matrices

Rows are separated by `;` and columns by spaces, inside `[ ]`:

```
[1 2; 3 4]
[a b c]
[1 -2; a/b c]
```

Every cell is **one term**. A cell with a sum in it is grouped: `[(a+b) c]`. A cell may start with `-` or `+`.

### Text

Anything inside double quotes is shown as normal text, not as math: `"area of circle" = pi*r^2`. A quote that is never closed takes the rest of the formula as text.

### Math errors

A formula that cannot be read is an error, reported with the line of its `@math` block. The notes around it are still shown.

| Mistake                                          | Example          | Message                              |
| ------------------------------------------------ | ---------------- | ------------------------------------ |
| a `(` that is never closed                       | `x^(n+1`         | `( was never closed`                 |
| a `[` that is never closed                       | `[1 2; 3 4`      | `[ was never closed`                 |
| a `)` or `]` with nothing to close               | `x + 1)`         | `stray )`                            |
| a `;` or `,` outside of its brackets             | `1 ; 2`          | `unexpected ;`                       |
| `/`, `^` or `_` with nothing on one side         | `/2`, `a/`, `x^` | `unexpected /`, or the formula ended |
| `sqrt`, `root` or `abs` with the wrong arguments | `root(3)`        | `root takes two arguments`           |
| `sqrt`, `root` or `abs` with no `(` after it     | `sqrt`           | `sqrt must be followed by (`         |

Unknown characters and unknown words are **not** errors (see 6.1).

### How it is shown

The page uses MathML, which browsers draw themselves, so it works offline and needs no extra library.

## 7. Headers

Headers choose how the notes are shown. They go at the **top** of the file, before the first note.

```
#view:tree
#sort:chronological
```

| Key    | Values                          | Default        |
| ------ | ------------------------------- | -------------- |
| `view` | `flat`, `tree`                  | `flat`         |
| `sort` | `alphabetical`, `chronological` | `alphabetical` |

- A key or value that is not in the table is an error.
- If a header is repeated, the last one wins.
- A `#view:tree` written after the first note is just text.
- A line like `#view: tree` (with a space) is not a header either.

<<<<<<< HEAD
style chooses what the page looks like:
- markdown (the default if not set), with tags as headings and notes as bullet points
- tree, with lines that connect each tag to what is inside it

If a setting is left out, the default is used instead. If the value isn't recognized, the default is used too, and the page shows an error.
=======
## 8. The views
>>>>>>> f4b0975a85291d3c22a441afe0ea7d3efe335617

- **Flat view:** each note is filed under its **first** tag. Notes with no tag go under `misc`, shown last.
- **Tree view:** each note sits at the end of its **whole** path, so `@a@b` is nested in `a`, then in `b`.
- **Alphabetical:** tags and notes sorted by name or text.
- **Chronological:** tags ordered by their first note, and notes in the order they were written.

## 9. Errors

Every error is reported with its line number, both in the terminal and in a box at the top of the page. An error never stops the compiler: the notes that could be read are still shown.

| Mistake                                               | Example           |
| ----------------------------------------------------- | ----------------- |
| a block that is never closed (reported on its opener) | `@wow{`           |
| a `}` with no open block                              | `}`               |
| a reserved name that is not last                      | `@python@code{x}` |
| tags after the `}` of a notes block                   | `@wow{hi}@b`      |
| an opener whose `{` is never closed on its line       | `@wow{hello`      |
| text after the `}` of a raw block that is not a tag   | `@python{x}foo`   |
| an unknown header key or value                        | `#view:bogus`     |
| a math formula that cannot be read (section 6)        | `@math{(x}`       |

A raw block that is never closed swallows the rest of the file, because everything after it looks like code.

## 10. A complete example

<<<<<<< HEAD
Charts and diagrams are made with Mermaid: write Mermaid source inside a @drawing block. The library is in the assets folder and is copied into the program when it is compiled, so diagrams work offline.
=======
```
#view:tree
#sort:chronological
>>>>>>> f4b0975a85291d3c22a441afe0ea7d3efe335617

Buy milk @shopping@walmart
something is written @category
**Important**: call the bank @todo

@study@haskell{
    Maybe is how you say "this can fail" @types
    @python{
        def safe_head(xs):
            return xs[0] if xs else None
    }@example
}

@drawing{
graph TD
  Idea-->Tag-->View
}@how-it-works
```

(The last tag is a mistake on purpose: `how-it-works` contains `-`, so `}@how-it-works` is not a valid chain, and the compiler reports it on that line.)

## 11. The grammar, formally

```
file         = { header } , { item } ;
header       = "#" , key , ":" , value , EOL ;
item         = blank | note | notes-block | raw-block ;

note         = [ text ] , [ chain ] , EOL ;        (* the chain is the last word *)
chain        = "@" , name , { "@" , name } ;
name         = ( letter | digit | "_" ) , { letter | digit | "_" } ;

notes-block  = one-line | multi-line ;
one-line     = chain , "{" , [ text ] , [ chain ] , "}" , EOL ;
multi-line   = chain , "{" , EOL , { item } , indent , "}" , EOL ;

raw-block    = { "@" , name } , "@" , reserved , "{" , raw-rest ;
raw-rest     = raw-text , "}" , [ chain ] , EOL                      (* one line *)
             | EOL , { raw-line } , same-indent , "}" , [ chain ] , EOL ;
reserved     = "python" | "math" | "drawing" ;
```

The body of an `@math` block:

```
math         = row ;
row          = { term } ;                (* stops at ")" "]" ";" "," or the end *)
term         = factor , { "/" , factor } ;
factor       = item , [ scripts ] ;
scripts      = "_" , script , [ "^" , script ]
             | "^" , script , [ "_" , script ] ;
script       = [ sign ] , item ;
sign         = "+" | "-" ;

item         = number | variable | name | text | operator
             | group | matrix | call | big-operator ;
group        = "(" , row , { "," , row } , ")" ;
call         = ( "sqrt" | "abs" ) , "(" , row , ")"
             | "root" , "(" , row , "," , row , ")"
             | function ;                 (* sin cos tan log ln: just a name *)
big-operator = bigname , [ "(" , [ row ] , [ ".." , [ row ] ] , ")" ] ;
matrix       = "[" , cells , { ";" , cells } , "]" ;
cells        = { [ sign ] , term } ;
bigname      = "sum" | "prod" | "int" | "lim" ;
```

## 12. Decisions not made yet

- Should `@Work` and `@work` be the same tag? (Today: no, they differ.)
- Should `-` be allowed in tag names? (Today: no.)
- Should an empty note be drawn as nothing instead of an empty paragraph?
- Should a raw body lose the opener's indentation (today) or the common indentation of its lines?
- Should the big operators (`sum`, `prod`, `int`, `lim`) keep the `name(a..b)` form, or use something else?
- Should math be allowed inline inside the text of a note, not only as an `@math` block?
- Should `sin(x)/x` put the whole call on top of the fraction, instead of only `(x)`?
- Should a word of three or more letters that is not known and not in quotes (like `sqr`) give a warning?
