{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE TemplateHaskell #-}

module Mermaid (mermaidScript) where

import Lucid
import Data.ByteString (ByteString)
import Data.FileEmbed (embedFile)
import Data.Text (Text)
import Data.Text.Encoding (decodeUtf8)


-- The whole Mermaid library. It is copied into the program when it is COMPILED,
-- so jml.exe does not need the assets folder or the internet when it runs.
mermaidSource :: ByteString
mermaidSource = $(embedFile "assets/mermaid.min.js")


-- Writes the library directly in the page, then starts it
mermaidScript :: Html ()
mermaidScript = do
    script_ (decodeUtf8 mermaidSource)
    script_ ("mermaid.initialize({ startOnLoad: true, theme: 'dark' });" :: Text)
