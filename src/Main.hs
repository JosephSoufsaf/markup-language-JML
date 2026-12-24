{-# LANGUAGE OverloadedStrings #-}

import System.Environment (getArgs)
import System.Process (callCommand)
import Control.Exception (evaluate, try, SomeException)
import System.Info (os)
import System.FilePath (replaceExtension)
import System.IO (withFile, hSetEncoding, hGetContents, IOMode(ReadMode), utf8, stdout)
import Lucid (renderToFile)
import AST
import Parser
import Organizer
import Tree
import Render
import qualified Data.Map as Map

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
    let viewChoice = findViewValue headerLines
    let sortChoice = findSortValue headerLines
    let styleChoice = findStyleValue headerLines
    let outputFile = toHtmlFilename filename

    let document = parseDocument text
    let notes = getNotes document
    let errors = getErrors document
    let hasDrawing = any isDrawing notes

    if viewChoice == "tree"
        then do
            let builtTree = buildTree notes
            let sortedTree = case sortChoice of
                                "chronological" -> sortTreeChronological builtTree
                                _               -> sortTreeAlphabetical builtTree
            let inFileOrder = styleChoice == "tree" && sortChoice == "chronological"
            renderToFile outputFile (renderPage hasDrawing styleChoice errors (renderTree inFileOrder sortedTree))
        else do
            let grouped = Map.toList (singleTagSorting (notesToPairs notes))
            let sorted = case sortChoice of
                            "chronological" -> sortFlatChronological grouped
                            _               -> sortFlatAlphabetical grouped
            renderToFile outputFile (renderPage hasDrawing styleChoice errors (renderMap (sortMiscLast sorted)))

    mapM_ (putStrLn . errorToString filename) errors
    putStrLn ("Wrote " ++ outputFile)


main :: IO ()
main = do
    hSetEncoding stdout utf8
    args <- getArgs
    case args of
        [filename] -> do
            buildPage filename
            openInBrowser (toHtmlFilename filename)
        _ -> putStrLn "Usage: jml <path-to-.jml-file>"
