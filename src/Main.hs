{-# LANGUAGE OverloadedStrings #-}

import System.Environment (getArgs)
import System.Process (callCommand)
import Control.Exception (try, SomeException)
import System.Info (os)
import System.FilePath (replaceExtension)
import System.IO (openFile, hSetEncoding, hGetContents, IOMode(ReadMode), utf8)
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

main :: IO ()
main = do
    args <- getArgs
    case args of
        [filename] -> do
            handle <- openFile filename ReadMode
            hSetEncoding handle utf8
            text <- hGetContents handle
            let allLines = splitLines text
            let headerLines = getHeaders allLines
            let viewChoice = findViewValue headerLines
            let sortChoice = findSortValue headerLines
            let outputFile = toHtmlFilename filename

            let notes = getNotes (parseDocument text)
            let hasDrawing = any isDrawing notes

            if viewChoice == "tree"
                then do
                    let builtTree = buildTree notes
                    let sortedTree = case sortChoice of
                                        "chronological" -> sortTreeChronological builtTree
                                        _               -> sortTreeAlphabetical builtTree
                    renderToFile outputFile (renderPage hasDrawing (renderTree sortedTree))
                else do
                    let grouped = Map.toList (singleTagSorting (notesToPairs notes))
                    let sorted = case sortChoice of
                                    "chronological" -> sortFlatChronological grouped
                                    _               -> sortFlatAlphabetical grouped
                    renderToFile outputFile (renderPage hasDrawing (renderMap (sortMiscLast sorted)))

            putStrLn ("Wrote " ++ outputFile)
            openInBrowser outputFile
        _ -> putStrLn "Usage: jml <path-to-.jml-file>"
