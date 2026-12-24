{-# LANGUAGE OverloadedStrings #-}

import System.Environment (getArgs)
import System.Process (callCommand)
import Control.Exception (evaluate, try, SomeException)
import Data.Char (toLower)
import System.Info (os)
import System.FilePath (replaceExtension, takeExtension)
import System.IO (withFile, hSetEncoding, hGetContents, IOMode(ReadMode), utf8, stdout)
import Lucid (renderToFile)
import AST
import Parser
import Organizer
import Tree
import Render

toHtmlFilename :: String -> String
toHtmlFilename filename = replaceExtension filename "html"

isDrawing :: Note -> Bool
isDrawing (Note (Drawing _ _) _) = True
isDrawing _ = False

-- Example Input : "notes.jml" (Error 3 "this block is never closed")
-- Example Output: "notes.jml:3: this block is never closed"
errorToString :: String -> Error -> String
errorToString filename (Error line message) = filename ++ ":" ++ show line ++ ": " ++ message

openInBrowser :: String -> IO ()
openInBrowser file = do
    result <- try (callCommand command) :: IO (Either SomeException ())
    case result of
        Right () -> return ()
        Left _   -> putStrLn ("Could not open a browser automatically. Open " ++ file ++ " yourself.")
  where
    command = case os of
        "mingw32" -> "start \"\" \"" ++ file ++ "\""
        "darwin"  -> "open \"" ++ file ++ "\""
        _         -> "xdg-open \"" ++ file ++ "\""

-- Reads the whole file, then closes it
readNotes :: String -> IO String
readNotes filename = withFile filename ReadMode $ \handle -> do
    hSetEncoding handle utf8
    text <- hGetContents handle
    _ <- evaluate (length text)
    return text


-- Reads the .jml file, writes the page and shows the errors
buildPage :: String -> IO ()
buildPage filename = do
    text <- readNotes filename
    let headerLines = getHeaders (splitLines text)
    let styleChoice = findStyleValue headerLines
    let orderChoice = findOrderValue headerLines
    let outputFile = toHtmlFilename filename

    let document = parseDocument text
    let notes = getNotes document
    let errors = getErrors document
    let hasDrawing = any isDrawing notes

    let tree = buildTree notes
    let sortedTree = if orderChoice == "name" then sortByName tree else sortAsWritten tree

    renderToFile outputFile (renderPage hasDrawing styleChoice errors (renderTree styleChoice sortedTree))
    mapM_ (putStrLn . errorToString filename) errors
    putStrLn ("Wrote " ++ outputFile)


main :: IO ()
main = do
    hSetEncoding stdout utf8
    args <- getArgs
    case args of
        [filename]
            -- the page replaces the .html file with the same name, so jml only reads .jml files
            | map toLower (takeExtension filename) /= ".jml" -> putStrLn (filename ++ " is not a .jml file")
            | otherwise -> do
                buildPage filename
                openInBrowser (toHtmlFilename filename)
        _ -> putStrLn "Usage: jml <path-to-.jml-file>"
