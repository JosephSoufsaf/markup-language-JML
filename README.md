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

```
Buy milk @shopping@walmart
Finish the report @todo@work
Just a thought with no tag
```

Save the file with a .jml extension, for example notes.jml. The extension is just a naming convention, the parser doesn't check it.

Compile the project. This produces an executable named jml (jml.exe on Windows). Run it from the same folder, giving it your file:

```
jml.exe notes.jml
```

This reads notes.jml, organizes the notes, writes the result to notes.html (next to your file), and opens it in your default browser automatically. Each tag section is collapsible, click it to expand or hide its contents. The page is a single file that works offline.

While you are writing, use watch mode. The page updates by itself every time you save, until you press Ctrl+C:

```
jml.exe --watch notes.jml
```

During development, the same commands are "cabal run jml -- notes.jml" and "cabal run jml -- --watch notes.jml".

Running it by name from any folder currently requires adding it to your PATH environment variable yourself. An installer that does this automatically is planned but not built yet.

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

A file can start with lines that begin with #, each one setting an option in the form #key:value. These lines come before any notes and are not treated as notes themselves.

```
#view:tree
#sort:chronological
Buy milk @shopping@walmart
Finish the report @todo@work
```

view chooses which organization to use for the whole file:
- flat (the default if not set)
- tree

sort chooses the order notes and groups appear in:
- alphabetical (the default if not set)
- chronological, meaning the order the notes were originally written in the file

style chooses what the page looks like:
- markdown (the default if not set), with tags as headings and notes as bullet points
- tree, with lines that connect each tag to what is inside it

If a setting is left out, the default is used instead. If the value isn't recognized, the default is used too, and the page shows an error.

# How organization works

Flat view: every tag becomes its own group. If a note has more than one tag, only the first one is used to decide where it goes. Notes with no tag at all go into a group called "misc", always shown last regardless of sort order.

Tree view: tags are nested inside each other based on the order you wrote them. The first tag on a note is treated as the outer, more general one, and each tag after it is nested one level deeper, inside the one before it. For example, a note written as @shopping@walmart puts it under shopping, and inside that, under walmart. If two notes share the same tag at the same level, they get combined into one branch instead of showing up twice. A tag can have both its own notes and further tags nested under it at the same time. Notes with no tag at all sit at the very top level, not nested under anything (this will be subject to change due to the fact that it's a horrible design choice). The order tags are written in matters, @shopping@walmart and @walmart@shopping are treated as two different, unrelated branches.

Alphabetical sorting orders tags and notes by their text, in both views.

Chronological sorting orders tags and notes by when they were first written in the file. In the tree view, a tag's position is decided by whichever note under it, at any depth, was written earliest.

# Drawing (Sort of but not really)

Charts and diagrams are made with Mermaid: write Mermaid source inside a @drawing block. The library is in the assets folder and is copied into the program when it is compiled, so diagrams work offline.

