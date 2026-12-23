{-# LANGUAGE OverloadedStrings #-}

module Render (renderMap, renderTree, renderPage, defaultStyle) where

import Lucid
import AST
import Math.Render (renderFormula)
import Python.Render (renderPython)
import Mermaid (mermaidScript)
import Tree (minIndex)
import Control.Monad (when)
import Data.List (sortOn)
import Data.Text (Text)

defaultStyle :: Html ()
defaultStyle = style_ (commonStyle <> markdownStyle <> treeStyle)

-- What both styles share: colors, fonts, code blocks, formulas and drawings.
commonStyle :: Text
commonStyle =
        ":root { color-scheme: dark; } \
        \body { font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif; font-size: 15px; line-height: 1.6; margin: 0; padding: 24px 40px 80px; background-color: #121314; color: #c8c8c8; } \
        \strong { color: #e6e6e6; } \
        \summary { list-style: none; cursor: pointer; font-weight: 600; line-height: 1.3; color: #e0e0e0; } \
        \summary::-webkit-details-marker { display: none; } \
        \summary::before { content: '▾'; font-weight: 400; color: #85888c; } \
        \details:not([open]) > summary::before { content: '▸'; } \
        \pre.code { background-color: #242526; border: 1px solid #303133; border-radius: 3px; padding: 14px 16px; margin: 14px 0; overflow-x: auto; font-family: Consolas, 'Courier New', monospace; font-size: 14px; line-height: 1.4; color: #d4d4d4; } \
        \.code .keyword { color: #c586c0; } \
        \.code .constant { color: #6cb2eb; } \
        \.code .function { color: #dcdcaa; } \
        \.code .class { color: #4ec9b0; } \
        \.code .string { color: #ce9178; } \
        \.code .comment { color: #7fa86d; } \
        \.code .number { color: #b5cea8; } \
        \pre.mermaid { margin: 14px 0; overflow-x: auto; } \
        \div.math { margin: 12px 0; padding: 6px 0; font-size: 20px; overflow-x: auto; overflow-y: hidden; } \
        \.errors { border: 1px solid #a1443f; border-left-width: 4px; background-color: #2a1819; color: #e8c4c1; padding: 12px 16px; margin: 0 0 24px; } \
        \.errors ul { margin: 6px 0 0; padding-left: 20px; } \
        \.wrong { color: #ff7b72; } \
        \div.math math { width: fit-content; margin: 0; } "

-- #style:markdown looks like a Markdown preview: tags are headings, smaller at
-- each level, notes are a bullet list, and everything starts on the left.
markdownStyle :: Text
markdownStyle =
        ".markdown summary { position: relative; font-size: 24px; margin: 32px 0 14px; padding-bottom: 7px; border-bottom: 1px solid #38393b; } \
        \.markdown details details > summary { font-size: 19px; margin: 24px 0 10px; padding-bottom: 0; border-bottom: none; } \
        \.markdown details details details > summary { font-size: 16px; margin: 20px 0 8px; } \
        \.markdown summary::before { position: absolute; left: -22px; opacity: 0; } \
        \.markdown summary:hover::before, .markdown summary:focus-visible::before, .markdown details:not([open]) > summary::before { opacity: 1; } \
        \.markdown p { display: list-item; list-style: disc; margin: 4px 0 4px 24px; } \
        \.markdown p::marker { color: #85888c; } "

-- #style:tree looks like a folder tree: lines connect each tag to what is inside it,
-- and the special blocks (code, formulas and drawings) are framed.
treeStyle :: Text
treeStyle =
        ".tree summary { color: #8fb8dc; } \
        \.tree summary::before { display: inline-block; width: 18px; } \
        \.tree p { margin: 0; } \
        \.tree pre.code, .tree pre.mermaid, .tree div.math { margin: 0; } \
        \.tree pre.code, .tree pre.mermaid svg, .tree div.math { box-sizing: border-box; padding: 12px 16px; background-color: #1a1b1d; border: 1px solid #5a5e63; border-radius: 0; } \
        \.tree pre.code, .tree div.math { width: fit-content; max-width: 100%; } \
        \.tree pre.mermaid svg { display: block; } \
        \.tree .node { padding: 5px 0; } \
        \.tree details > .node { position: relative; margin-left: 6px; padding-left: 26px; } \
        \.tree details > .node::before { content: ''; position: absolute; left: 0; top: 0; bottom: 0; border-left: 1px solid #4a4d50; } \
        \.tree details > .node:last-child::before { bottom: auto; height: 17px; } \
        \.tree details > .node::after { content: ''; position: absolute; left: 0; top: 17px; width: 20px; border-top: 1px solid #4a4d50; } \
        \.tree details > .node:has(> pre, > div.math)::after { width: 26px; }"

-- Wraps the body in a complete HTML document.
-- Mermaid is big, so it is only added when the page has a drawing.
-- The style is the value of the #style header. Anything but "tree" is markdown.
renderPage :: Bool -> String -> [Error] -> Html () -> Html ()
renderPage hasDrawing style errors body = doctypehtml_ $ do
    head_ $ do
        meta_ [charset_ "UTF-8"]
        title_ "Notes"
        defaultStyle
        when hasDrawing mermaidScript
    body_ [class_ styleClass] (renderErrors errors <> body)
  where
    styleClass :: Text
    styleClass = if style == "tree" then "tree" else "markdown"

-- The box at the top of the page. There is no box when there are no errors.
renderErrors :: [Error] -> Html ()
renderErrors [] = mempty
renderErrors errors = div_ [class_ "errors"] (strong_ (toHtml title) <> ul_ (mapM_ renderError errors))
  where
    title :: String
    title = if length errors == 1 then "1 error in this file" else show (length errors) ++ " errors in this file"

    renderError :: Error -> Html ()
    renderError (Error line message) = li_ (b_ (toHtml ("Line " ++ show line)) <> toHtml (": " ++ message))

renderStyled :: [StyledText] -> Html ()
renderStyled = mapM_ renderOne
  where
    renderOne (Italic s) = em_ (toHtml s)
    renderOne (Bold s)   = strong_ (toHtml s)
    renderOne (Plain s)  = toHtml s

-- Puts one child of a tag in its own box, so the tree style can draw a line to it
renderBox :: Html () -> Html ()
renderBox = div_ [class_ "node"]

renderContent :: Content -> Html ()
renderContent (Content _ styled) = p_ (renderStyled styled)
renderContent (Python _ text)    = pre_ [class_ "code"] (code_ (renderPython text))
renderContent (Math _ _ tree)      = div_ [class_ "math"] (renderFormula tree)
renderContent (Drawing _ text)   = pre_ [class_ "mermaid"] (toHtml text)

renderMap :: [(Tag, [Content])] -> Html ()
renderMap = mapM_ renderGroup
  where
    renderGroup :: (Tag, [Content]) -> Html ()
    renderGroup (Tag tag, contents) =
        details_ [open_ "open"] (summary_ (toHtml tag) <> mapM_ (renderBox . renderContent) contents)

-- Shows what is inside the root. A tag shows its own notes, then its nested tags.
-- If inFileOrder is True, the notes and the tags are mixed in the order they were written.
renderTree :: Bool -> DocTree -> Html ()
renderTree inFileOrder (TagNode _ notes tags)
    | inFileOrder = mapM_ (renderBox . snd) (sortOn fst (noteItems ++ tagItems))
    | otherwise   = mapM_ (renderBox . snd) (noteItems ++ tagItems)
  where
    noteItems = [(contentIndex note, renderContent note) | note <- notes]
    tagItems  = [(minIndex node, renderNode node) | node <- tags]

    renderNode :: DocTree -> Html ()
    renderNode node@(TagNode (Tag name) _ _) =
        details_ [open_ "open"] (summary_ (toHtml name) <> renderTree inFileOrder node)
