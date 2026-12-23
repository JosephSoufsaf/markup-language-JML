{-# LANGUAGE OverloadedStrings #-}

module Python.Render (renderPython) where

import Lucid
import Data.Text (Text)
import Python.Token
import Python.Tokenizer (tokenizer, tokenText)


-- Takes the text of a @python block all the way to HTML: tokenizer, then render.
-- The colors are in Render.hs, with the rest of the CSS.
-- Example input:  "return 1"
-- Example output: <span class="keyword">return</span> <span class="number">1</span>
renderPython :: String -> Html ()
renderPython text = mapM_ renderToken (tokenizer text)


renderToken :: Token -> Html ()
renderToken token = case tokenClass token of
    Nothing   -> toHtml (tokenText token)
    Just name -> span_ [class_ name] (toHtml (tokenText token))


-- The CSS class of a token. Plain text has none, so it keeps the color of the block.
tokenClass :: Token -> Maybe Text
tokenClass (Keyword _)   = Just "keyword"
tokenClass (Constant _)  = Just "constant"
tokenClass (Function _)  = Just "function"
tokenClass (Class _)     = Just "class"
tokenClass (Decorator _) = Just "function"
tokenClass (Text _)      = Just "string"
tokenClass (Comment _)   = Just "comment"
tokenClass (Number _)    = Just "number"
tokenClass (Plain _)     = Nothing
