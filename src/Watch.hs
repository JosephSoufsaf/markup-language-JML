{-# LANGUAGE OverloadedStrings #-}

module Watch (watchFile) where

import Lucid
import Control.Concurrent (threadDelay)
import Control.Exception (IOException, finally, try)
import Data.Text (Text, pack)
import System.Directory (getModificationTime, removeFile)
import System.FilePath (replaceExtension)


{-
How the page knows it has to refresh:

1- Every time the file is saved, jml writes the page again, then a tiny file next to it: notes.watch.js
2- That file only contains the version of the page (the time the .jml file was saved)
3- The open page reads it twice per second, and reloads itself when the version is not its own

When jml is stopped, notes.watch.js is deleted and the page is written one last time without the script.
-}


--------------  START OF WATCH FUNCTIONS --------------

-- Builds the page, opens it, then builds it again every time the file is saved, until Ctrl+C.
-- build is the function that writes the page. The Html it takes is added at the end of the page.
watchFile :: String -> (Html () -> IO ()) -> IO () -> IO ()
watchFile filename build openPage = start `finally` stop
  where
    start = do
        version <- fileVersion filename
        buildVersion filename build version
        openPage
        putStrLn ("Watching " ++ filename ++ ", press Ctrl+C to stop")
        watchLoop filename build version

    stop = do
        ignoreErrors (removeFile (toWatchFilename filename))
        ignoreErrors (build mempty)


-- Looks at the file again and again. It only builds when the version has changed.
watchLoop :: String -> (Html () -> IO ()) -> String -> IO ()
watchLoop filename build oldVersion = do
    threadDelay 300000
    version <- fileVersion filename
    if version == oldVersion || version == ""
        then watchLoop filename build oldVersion
        else do
            threadDelay 50000      -- gives the editor the time to finish writing
            result <- try (buildVersion filename build version) :: IO (Either IOException ())
            case result of
                Right () -> return ()
                Left _   -> putStrLn ("Could not read " ++ filename ++ ", save it again.")
            watchLoop filename build version


-- The page is written before the version, so it is always ready when the browser reloads it
buildVersion :: String -> (Html () -> IO ()) -> String -> IO ()
buildVersion filename build version = do
    build (watchScript version)
    writeFile (toWatchFilename filename) ("jmlVersion(\"" ++ version ++ "\");")

--------------  END OF WATCH FUNCTIONS --------------



--------------  START OF HELPER FUNCTIONS --------------

-- Example Input : "notes.jml"
-- Example Output: "notes.watch.js"
toWatchFilename :: String -> String
toWatchFilename filename = replaceExtension filename "watch.js"


-- The time the file was saved, or "" if the file is not there. Some editors delete it for a moment when saving.
-- Example Input : "notes.jml"
-- Example Output: "2026-12-22 07:29:41.52 UTC"
fileVersion :: String -> IO String
fileVersion filename = do
    result <- try (fmap show (getModificationTime filename)) :: IO (Either IOException String)
    case result of
        Right version -> return version
        Left _        -> return ""


ignoreErrors :: IO () -> IO ()
ignoreErrors action = do
    result <- try action :: IO (Either IOException ())
    case result of
        Right () -> return ()
        Left _   -> return ()

--------------  END OF HELPER FUNCTIONS --------------



--------------  START OF SCRIPT FUNCTIONS --------------

-- The script inside the page. Before reloading, it remembers which sections are closed.
watchScript :: String -> Html ()
watchScript version = script_ ("const version = \"" <> pack version <> "\";" <> scriptText)


scriptText :: Text
scriptText =
    "const key = 'closed ' + location.pathname; \
    \const path = d => d ? path(d.parentElement.closest('details')) + '@' + d.firstElementChild.textContent : ''; \
    \const closed = JSON.parse(sessionStorage.getItem(key) || '[]'); \
    \document.querySelectorAll('details').forEach(d => { if (closed.includes(path(d))) d.open = false; }); \
    \function jmlVersion(newVersion) { \
    \  if (newVersion === version) return; \
    \  sessionStorage.setItem(key, JSON.stringify([...document.querySelectorAll('details:not([open])')].map(path))); \
    \  location.reload(); \
    \} \
    \setInterval(() => { \
    \  const script = document.createElement('script'); \
    \  script.src = location.pathname.replace(/\\.html$/, '.watch.js') + '?' + Date.now(); \
    \  script.onload = script.onerror = () => script.remove(); \
    \  document.body.append(script); \
    \}, 500);"

--------------  END OF SCRIPT FUNCTIONS --------------
