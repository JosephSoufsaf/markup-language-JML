module Parser where
import AST
import Data.Bifunctor (second)
import Data.Char (isSpace, isAlpha, toLower)
import Data.List (isPrefixOf, intercalate, sortOn)
import qualified Data.Map as Map
import Data.Map (Map)
import Utils.Helper (isNameChar)
import Math.Tokenizer (tokenizer)
import Math.Parser (parserMath, findErrors)

{-
How the functions stack on top of each other:

parseDocument -> parseAll -> parseItems -> parseBlock -> parseRawBlock   (@python{ @math{ @drawing{)
                                                      -> parseItems      (a block inside a block)
                                                      -> parseLine       (a note)

parseBlock goes back up to parseItems when it finds a block, which is how nesting works.
The path is the list of tags of all the blocks we are inside of.

A mistake never stops the reading: it adds an Error, and what cannot be read is kept as the text of a note.
-}


-- A line of the file with its number, so the errors can say where they are
type Line = (Int, String)

-- What every block function gives back: the notes, the errors, and the lines it did not use
type Result = ([Note], [Error], [Line])


--------------  START OF LINE FUNCTIONS --------------

-- Example input:  "#style:tree\nBuy milk @shopping\nNo tag here"
-- Example output: ["#style:tree", "Buy milk @shopping", "No tag here"]
splitLines :: String -> [String]
splitLines str = map (filter (/= '\r')) (lines (dropMark str))
    where
        -- some Windows editors write this invisible character at the start of a file
        dropMark ('\65279':rest) = rest
        dropMark text            = text


isBlank :: String -> Bool
isBlank = all isSpace


-- Example Input: " shopping "
-- Example Output: "shopping"
trimEdges :: String -> String
trimEdges str = trimEnd (dropWhile isSpace str)


-- Example Input: " shopping "
-- Example Output: " shopping"
trimEnd :: String -> String
trimEnd str = reverse (dropWhile isSpace (reverse str))


-- Cuts a string in two at the LAST character that passes the test. That character is dropped.
-- Example input:  (== '}') "return {1}}@code"
-- Example output: Just ("return {1}", "@code")
splitAtLast :: (Char -> Bool) -> String -> Maybe (String, String)
splitAtLast fct str = case break fct (reverse str) of
    (_, [])              -> Nothing
    (after, _:before)    -> Just (reverse before, reverse after)

--------------  END OF LINE FUNCTIONS --------------



-------------- START OF HEADER FUNCTIONS --------------

isWord :: String -> Bool
isWord w = not (null w) && all isAlpha w


-- Example Input: "#style:tree"
-- Example output: True
-- This function verifies that the format of a header is valid
-- "#style:tree" is valid but so is "#chocolate:fountain" because only the format is valid
validateHeaderFormat :: String -> Bool
validateHeaderFormat ('#':rest) =
    case span isAlpha (trimEnd rest) of
        (firstHalf, ':':restOf) -> isWord firstHalf && isWord restOf
        _ -> False
validateHeaderFormat _ = False


-- Headers are only at the top of the file. After the first note, "#style:tree" is just text.
-- Example Input: [(1, "#style:tree"), (2, ""), (3, "Buy milk @shopping"), (4, "#style:page")]
-- Example Output: ([(1, "#style:tree"), (2, "")], [(3, "Buy milk @shopping"), (4, "#style:page")])
splitHeaders :: [Line] -> ([Line], [Line])
splitHeaders = span (\(_, line) -> isBlank line || validateHeaderFormat line)


-- Example Input: ["#style:tree", "Buy milk @shopping", "No tag here"]
-- Example Output: ["#style:tree"]
getHeaders :: [String] -> [String]
getHeaders list = map trimEnd (filter validateHeaderFormat (map snd (fst (splitHeaders (zip [1..] list)))))


-- Every setting with the values it can have. The first one is the default.
settings :: [(String, [String])]
settings = [ ("style", ["page", "tree"])
           , ("order", ["written", "name"]) ]


-- Example Input: [(1, "#style:bogus"), (2, "#order:name")]
-- Example Output: [Error 1 "bogus is not a value of style, use page or tree"]
headerErrors :: [Line] -> [Error]
headerErrors [] = []
headerErrors ((number, line):rest)
    | isBlank line = headerErrors rest
    | otherwise = case lookup key settings of
        Nothing -> Error number ("unknown setting " ++ key ++ ", use " ++ joinOr (map fst settings)) : headerErrors rest
        Just values
            | value `elem` values -> headerErrors rest
            | otherwise -> Error number (value ++ " is not a value of " ++ key ++ ", use " ++ joinOr values) : headerErrors rest
    where
        (key, value) = identifyHeaders (trimEnd line)
        joinOr = intercalate " or "


-- Example Input : "#style:tree"
-- Example Output: ("style", "tree")
identifyHeaders :: String -> (String, String)
identifyHeaders ('#':rest) = identifyHeaders rest
identifyHeaders header = second (drop 1) (break (== ':') header)


-- If a header is repeated, the last one wins
-- Example Input : "style" "page" ["#style:tree", "#order:name"]
-- Example Output: "tree"   (the default, "page", is returned if the key is missing)
findHeaderValue :: String -> String -> [String] -> String
findHeaderValue key def headers =
    case reverse [v | h <- headers, let (k, v) = identifyHeaders h, k == key] of
        (v:_) -> v
        []    -> def


-- Example Input : ["#style:tree"]
-- Example Output: "tree"
findStyleValue :: [String] -> String
findStyleValue = findHeaderValue "style" "page"


-- Example Input : ["#order:name"]
-- Example Output: "name"
findOrderValue :: [String] -> String
findOrderValue = findHeaderValue "order" "written"

-------------- END OF HEADER FUNCTIONS --------------



-------------- START OF TAG FUNCTIONS --------------

-- Example input:  "shopping@walmart"
-- Example output: ["shopping", "walmart"]
getTags :: String -> [String]
getTags s = case break (== '@') s of
    (tag, [])     -> [tag]
    (tag, _:rest) -> tag : getTags rest


-- Reads a chain of tags. Gives Nothing if any of the names is empty, starts with "-", or has a forbidden character.
-- Example input:  "@shopping@walmart"      and  "@well.known"  and  "bob@example"
-- Example output: Just [Tag "shopping", Tag "walmart"]  and  Nothing  and  Nothing
parseChain :: String -> Maybe [Tag]
parseChain ('@':rest)
    | all isName names = Just (map Tag names)
    where
        names = getTags rest
        isName name = not (null name) && take 1 name /= "-" && all isNameChar name
parseChain _ = Nothing


-- What comes after the "}" of a raw block: a chain, or nothing
-- Example input:  "@coding"  and  ""  and  "foo"
-- Example output: Just [Tag "coding"]  and  Just []  and  Nothing
parseTagsAfter :: String -> Maybe [Tag]
parseTagsAfter str
    | isBlank str = Just []
    | otherwise   = parseChain (trimEdges str)


-- @Work and @work are the same tag. The way it is written the first time is the one that is shown.
-- Example input:  [Note c1 [Tag "Work"], Note c2 [Tag "work"]]
-- Example output: [Note c1 [Tag "Work"], Note c2 [Tag "Work"]]
sameNames :: [Note] -> [Note]
sameNames notes = [Note content (map firstName tags) | Note content tags <- notes]
    where
        firstName (Tag name) = Tag (Map.findWithDefault name (lowerCase name) names)
        names = firstNames [name | Note _ tags <- notes, Tag name <- tags]


-- Remembers the first way each name is written
-- Example input:  ["Work", "work", "WORK"]
-- Example output: fromList [("work", "Work")]
firstNames :: [String] -> Map String String
firstNames list = Map.fromListWith (\_ first -> first) [(lowerCase name, name) | name <- list]


lowerCase :: String -> String
lowerCase = map toLower

-------------- END OF TAG FUNCTIONS --------------



-------------- START OF STYLE FUNCTIONS --------------

-- Cuts the text of a note into plain, bold and italic parts.
-- The accumulator holds the plain text read so far.
-- Example Input: "Hello **what** is 2 * 3" ""
-- Example output: [Plain "Hello ", Bold "what", Plain " is 2 * 3"]
parseStyle :: String -> String -> [StyledText]
parseStyle [] acc = plainText acc
parseStyle ('\\':c:rest) acc
    | isEscaped c = parseStyle rest (acc ++ [c])
parseStyle ('*':'*':rest) acc = case findClosing "**" rest [] of
    Just (body, after) -> plainText acc ++ [Bold body] ++ parseStyle after []
    Nothing            -> parseStyle rest (acc ++ "**")
parseStyle ('*':rest) acc = case findClosing "*" rest [] of
    Just (body, after) -> plainText acc ++ [Italic body] ++ parseStyle after []
    Nothing            -> parseStyle rest (acc ++ "*")
parseStyle (c:rest) acc = parseStyle rest (acc ++ [c])


plainText :: String -> [StyledText]
plainText []   = []
plainText text = [Plain text]


-- The characters that a backslash turns into normal text
isEscaped :: Char -> Bool
isEscaped c = c `elem` "@*\\"


-- Reads until the closing marker. Gives Nothing if there is no match, so the marker stays as text.
-- There must be no space right after the opening marker or right before the closing one.
-- Example Input: "**" "bold** and more" ""
-- Example output: Just ("bold", " and more")
findClosing :: String -> String -> String -> Maybe (String, String)
findClosing _ [] _ = Nothing
findClosing marker text@(c:cs) acc
    | null acc && isSpace c               = Nothing
    | marker == stars && canClose         = Just (acc, drop (length marker) text)
    | not (null stars)                    = findClosing marker (drop (length stars) text) (acc ++ stars)
    | c == '\\' && any isEscaped (take 1 cs) = findClosing marker (drop 1 cs) (acc ++ take 1 cs)
    | otherwise                           = findClosing marker cs (acc ++ [c])
    where
        stars    = takeWhile (== '*') (take 2 text)
        canClose = not (null acc) && not (isSpace (last acc))

-------------- END OF STYLE FUNCTIONS --------------



-------------- START OF NOTE FUNCTIONS --------------

-- The last word of a line is its tags, if it is a valid chain. Everything before it is the text.
-- Example Input: "Buy milk @shopping@walmart"  and  "bob@example.com"
-- Example Output: ("Buy milk", [Tag "shopping", Tag "walmart"])  and  ("bob@example.com", [])
splitTags :: String -> (String, [Tag])
splitTags line = case parseChain lastWord of
    Just tags -> (trimEdges before, tags)
    Nothing   -> (text, [])
    where
        text = trimEdges line
        (before, lastWord) = case splitAtLast isSpace text of
            Just parts -> parts
            Nothing    -> ("", text)


-- The index is 0 here, giveIndex sets the real one at the end.
-- Example Input: [Tag "study"] "Maybe can fail @haskell"
-- Example Output: Note (Content 0 [Plain "Maybe can fail"]) [Tag "study", Tag "haskell"]
parseLine :: [Tag] -> String -> Note
parseLine path line = case splitTags line of
    (text, tags) -> Note (Content 0 (parseStyle text [])) (path ++ tags)

-------------- END OF NOTE FUNCTIONS --------------



-------------- START OF BLOCK FUNCTIONS --------------

-- Cuts the line that opens a block into its tags and what comes after the "{"
-- Example Input: "@wow@chocolate{hello }"  and  "hello {x}"
-- Example Output: Just ([Tag "wow", Tag "chocolate"], "hello }")  and  Nothing
splitOpener :: String -> Maybe ([Tag], String)
splitOpener line = case break (== '{') (trimEdges line) of
    (chain, _:rest) -> case parseChain chain of
        Just tags -> Just (tags, rest)
        Nothing   -> Nothing
    _ -> Nothing


-- The names that open a raw block when they are the last tag before the "{"
isReserved :: Tag -> Bool
isReserved (Tag name) = lowerCase name `elem` ["python", "math", "drawing"]


-- True for a line that closes a block of notes. Nothing should follow the "}", closeBlock checks it.
-- Example input:  "}" or "  } "
-- Example output: True
isEndBrace :: String -> Bool
isEndBrace line = isPrefixOf "}" (trimEdges line)


-- Reads the lines one after another until a "}". The "}" is not part of the items, so it is given back
-- with the lines after it: whoever opened the block has to remove it.
-- Example Input: [Tag "wow"] [(2, "first idea"), (3, "second idea @amazing"), (4, "}"), (5, "outside")]
-- Example Output: ([ Note (Content 0 [Plain "first idea"]) [Tag "wow"]
--                  , Note (Content 0 [Plain "second idea"]) [Tag "wow", Tag "amazing"] ]
--                 , [], [(4, "}"), (5, "outside")])
parseItems :: [Tag] -> [Line] -> Result
parseItems _ [] = ([], [], [])
parseItems path list@((number, line):rest)
    | isBlank line    = parseItems path rest
    | isEndBrace line = ([], [], list)
    | otherwise = case parseBlock path (number, line) rest of
        (notes, errors, left) -> addTo notes errors (parseItems path left)


-- Puts notes and errors in front of a result
addTo :: [Note] -> [Error] -> Result -> Result
addTo notes errors (moreNotes, moreErrors, left) = (notes ++ moreNotes, errors ++ moreErrors, left)


-- Reads one item: a raw block, a block of notes, or a note
-- Example Input: [] (1, "@wow{hello @amazing}") []
-- Example Output: ([Note (Content 0 [Plain "hello"]) [Tag "wow", Tag "amazing"]], [], [])
parseBlock :: [Tag] -> Line -> [Line] -> Result
parseBlock path (number, line) rest = case splitOpener line of
    Nothing -> ([parseLine path line], [], rest)
    Just (tags, after)
        | any isReserved tags -> parseRawBlock path tags after (number, line) rest
        | isBlank after       -> closeBlock number (parseItems (path ++ tags) rest)
        | last after == '}'   -> ([parseLine (path ++ tags) (init after)], [], rest)
        | hasTagsAfter after  -> ([parseLine path line], [Error number tagsAfterMessage], rest)
        | otherwise           -> ([parseLine path line], [Error number openMessage], rest)
    where
        hasTagsAfter after = case splitAtLast (== '}') after of
            Just (_, end) -> parseTagsAfter end /= Nothing
            Nothing       -> False


-- Removes the "}" of a block of notes. The number is the line that opened the block.
closeBlock :: Int -> Result -> Result
closeBlock number (notes, errors, []) = (notes, errors ++ [Error number neverClosedMessage], [])
closeBlock _ (notes, errors, (number, line):rest)
    | trimEdges line == "}" = (notes, errors, rest)
    | otherwise             = (notes, errors ++ [Error number tagsAfterMessage], rest)


neverClosedMessage, openMessage, tagsAfterMessage, wrongTagMessage, strayMessage :: String
neverClosedMessage = "this block is never closed, it needs a } on its own line"
openMessage        = "the { is never closed on this line"
tagsAfterMessage   = "nothing can follow the } of a block of notes, write the tags before the {"
wrongTagMessage    = "what follows the } is not a valid tag, a tag only has letters, digits, _ and -"
strayMessage       = "this } does not close anything, if it is part of some code, indent the code inside its block"


-- Reads a whole file. parseItems only gives lines back when it met a "}" with no open block,
-- so it is an error and the reading continues after it.
parseAll :: [Line] -> ([Note], [Error])
parseAll list = case parseItems [] list of
    (notes, errors, []) -> (notes, errors)
    (notes, errors, (number, line):rest) -> case parseAll rest of
        (moreNotes, moreErrors) -> ( notes ++ strayNote line ++ moreNotes
                                   , errors ++ [Error number strayMessage] ++ moreErrors )
    where
        strayNote line
            | trimEdges line == "}" = []
            | otherwise             = [parseLine [] line]

-------------- END OF BLOCK FUNCTIONS --------------



-------------- START OF RAW BLOCK FUNCTIONS --------------

-- Reads a @python{, @math{ or @drawing{ block. If the block cannot be read, its line is kept as text.
-- Example Input: [] [Tag "work", Tag "python"] "x = 1}@coding" (1, "@work@python{x = 1}@coding") []
-- Example Output: ([Note (Python 0 "x = 1") [Tag "work", Tag "coding"]], [], [])
parseRawBlock :: [Tag] -> [Tag] -> String -> Line -> [Line] -> Result
parseRawBlock path tags after (number, line) rest
    | isBlank after = case end of
        [] -> makeResult bodyText [] [Error number neverClosedMessage] []
        ((endNumber, endLine):left) -> case parseTagsAfter (drop 1 (dropWhile isSpace endLine)) of
            Just tagsAfter -> makeResult bodyText tagsAfter [] left
            Nothing        -> makeResult bodyText [] [Error endNumber wrongTagMessage] left
    | otherwise = case splitAtLast (== '}') after of
        Nothing -> ([parseLine path line], [Error number openMessage], rest)
        Just (text, endText) -> case parseTagsAfter endText of
            Just tagsAfter -> makeResult text tagsAfter [] rest
            Nothing        -> ([parseLine path line], [Error number wrongTagMessage], rest)
    where
        indent      = takeWhile isSpace line
        (body, end) = break (isRawEnd indent . snd) rest
        bodyText    = cleanBody (map snd body)
        kind        = last (filter isReserved tags)
        tagsBefore  = filter (not . isReserved) tags
        makeResult text tagsAfter errors left =
            ( [Note (makeRaw kind text) (path ++ tagsBefore ++ tagsAfter)]
            , orderErrors number tags ++ mathErrors number (makeRaw kind text) ++ errors
            , left )


-- A reserved name must be the last tag before the "{"
-- Example Input: 1 [Tag "python", Tag "code"]
-- Example Output: [Error 1 "@python must be the last tag before the {"]
orderErrors :: Int -> [Tag] -> [Error]
orderErrors number tags = [Error number ("@" ++ name ++ " must be the last tag before the {") | Tag name <- filter isReserved (init tags)]


-- Example Input: 1 (Math 0 "(x" (the tree of (x))
-- Example Output: [Error 1 "in the formula: ( was never closed"]
mathErrors :: Int -> Content -> [Error]
mathErrors number (Math _ _ tree) = map (\message -> Error number ("in the formula: " ++ message)) (findErrors tree)
mathErrors _ _ = []


-- A raw block ends at the first "}" with the same indentation as the line that opened it
-- Example Input: "" "}@coding"  and  "" "    }"
-- Example Output: True  and  False
isRawEnd :: String -> String -> Bool
isRawEnd indent line = (indent ++ "}") `isPrefixOf` line


-- Removes the indentation that all the lines share, and the blank lines at the start and at the end
-- Example Input: ["", "    if x:", "", "        return x", ""]
-- Example Output: "if x:\n\n    return x"
cleanBody :: [String] -> String
cleanBody body = intercalate "\n" (map (drop (sharedIndent list)) list)
    where
        list = dropBlanksAtEnd (dropWhile isBlank body)
        dropBlanksAtEnd = reverse . dropWhile isBlank . reverse


-- Counts the spaces that all the lines start with. Blank lines do not count.
-- Example Input: ["    if x:", "", "        return x"]
-- Example Output: 4
sharedIndent :: [String] -> Int
sharedIndent list = case map (takeWhile isSpace) (filter (not . isBlank) list) of
    []             -> 0
    (first:others) -> length (foldr shared first others)
    where
        shared a b = map fst (takeWhile (uncurry (==)) (zip a b))


makeRaw :: Tag -> String -> Content
makeRaw (Tag name) text = case lowerCase name of
    "python" -> Python 0 text
    "math"   -> Math 0 text (parserMath (tokenizer text) [])
    _        -> Drawing 0 text

-------------- END OF RAW BLOCK FUNCTIONS --------------



-------------- START OF DOCUMENT FUNCTIONS --------------

-- Example Input: 2 (Note (Content 0 [Plain "Buy milk"]) [Tag "shopping"])
-- Example Output: Note (Content 2 [Plain "Buy milk"]) [Tag "shopping"]
giveIndex :: Int -> Note -> Note
giveIndex i (Note content tags) = Note (setIndex content) tags
    where
        setIndex (Content _ styled) = Content i styled
        setIndex (Python _ text)    = Python i text
        setIndex (Math _ text tree) = Math i text tree
        setIndex (Drawing _ text)   = Drawing i text


-- Example Input: the full text of a .jml file
-- Example Output: Document [Note ...] [Error ...], with the errors in the order of the file
parseDocument :: String -> Document
parseDocument text = Document (zipWith giveIndex [0..] (sameNames notes)) (sortOn errorLine (headerErrors headers ++ errors))
    where
        (headers, body) = splitHeaders (zip [1..] (splitLines text))
        (notes, errors) = parseAll body
        errorLine (Error number _) = number

-------------- END OF DOCUMENT FUNCTIONS --------------
