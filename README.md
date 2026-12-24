# Goal and philosophy

The purpose of this language is to optimize the workflow of learning, not document writing. Users capture ideas first and organize them later. The source file remains chronological, while the compiler generates multiple organized views from metadata such as tags and relationships.

# Note (fundamental unit of the language)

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
- Reads optional settings written at the top of the file to decide which style and order to use.
- Reports every mistake with its line number, without stopping: the notes that can be read are still shown.
- Organizes the notes into one tree, nested by tag.
- Sorts the tags, either by the order they were first used in or by name.
- Renders the tree directly to HTML with Haskell, no intermediate file or second language involved.
- The main program opens the rendered HTML file in the browser.

Text -> Parser -> Organizer/Tree -> Render -> HTML page

Math and Python blocks have their own tokenizer and render, in the Math and Python folders.

# How to build it

You need two tools: GHC (the Haskell compiler) and cabal (which builds the project). GHCup installs both. Follow the instructions for your system on https://www.haskell.org/ghcup/, then open a new terminal and check that they work:

```
ghc --version
cabal --version
```

The project was built with GHC 9.10.3 on Windows and GHC 9.4 on Linux. It needs cabal 3.4 or newer. It has not been tried on a Mac yet.

**1. Get the code**

```
git clone https://github.com/JosephSoufsaf/markup-language-JML.git
cd markup-language-JML
```

**2. Install it**

Run these commands

```
cabal update
cabal install exe:jml --overwrite-policy=always
```

This builds jml and copies it into cabal's own folder for programs. The first time needs the internet and can take several minutes. After that, jml works offline.

**3. Use it from any folder**

```
jml notes.jml
```

If your terminal does not find jml, cabal's folder is not in your PATH yet. The end of the install command shows where jml was copied: add that folder to your PATH, then open a new terminal.

To update jml later, run git pull, then the same install command again.

# How to use it

Write a plain text file with one note per line. Add a tag to a note by writing @ followed by the tag name, right after the note's text. A note can have more than one tag by writing more @tags right after each other, with no space between them. A note with no @ at all is untagged.

```
Buy milk @shopping@walmart
Finish the report @todo@work
Just a thought with no tag
```

Save the file with a .jml extension, for example notes.jml. jml only reads files with this extension, so it can never write its page over another file by mistake.

Then give the file to jml:

```
jml notes.jml
```

This reads notes.jml, organizes the notes, writes the result to notes.html (next to your file), and opens it in your default browser automatically. Each tag section is collapsible, click it to expand or hide its contents. The page is a single file that works offline.

If you did not install it, the same command is "cabal run jml -- notes.jml", from the project folder. An installer is planned but not built yet.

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

Notes can also have **bold** and _italic_ text. The full syntax is in documentation/grammar.md.

# Settings at the top of a file

A file can start with lines that begin with #, each one setting an option in the form #key:value. These lines come before any notes and are not treated as notes themselves.

```
#style:tree
#order:name
Buy milk @shopping@walmart
Finish the report @todo@work
```

style chooses what the page looks like:

- page (the default if not set), with tags as headings and notes as bullet points
- tree, with lines that connect each tag to what is inside it

order chooses the order tags appear in:

- written (the default if not set), meaning the order the tags were first used in the file
- name, from A to Z

If a setting is left out, the default is used instead. If the value isn't recognized, the default is used too, and the page shows an error.

# How organization works

Tags are nested inside each other based on the order you wrote them. The first tag on a note is treated as the outer, more general one, and each tag after it is nested one level deeper, inside the one before it. For example, a note written as @shopping@walmart puts it under shopping, and inside that, under walmart. If two notes share the same tag at the same level, they get combined into one branch instead of showing up twice. A tag can have both its own notes and further tags nested under it at the same time. Notes and special blocks with no tag at all stay where they were written, between the tags. The order tags are written in matters, @shopping@walmart and @walmart@shopping are treated as two different, unrelated branches.

With #order:written, a tag's position is decided by whichever note under it, at any depth, was written earliest. With #order:name, tags are sorted from A to Z. Notes always stay in the order they were written.

# Drawing (Sort of but not really)

Charts and diagrams are made with Mermaid: write Mermaid source inside a @drawing block. The library is in the assets folder and is copied into the program when it is compiled, so diagrams work offline.
