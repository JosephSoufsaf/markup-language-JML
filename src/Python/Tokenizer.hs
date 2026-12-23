module Python.Tokenizer (tokenizer, tokenText) where

import Python.Token
import Data.Char (isAlpha, isAlphaNum, isDigit, isLower, isSpace, isUpper, toLower)
import Data.List (isPrefixOf)

{-
Unlike the math tokenizer, nothing is ever dropped: the spaces and the line breaks are Plain tokens.
If all the tokens are put back together, the result is exactly the original code.
-}


--------------  START OF LEXER FUNCTIONS --------------

-- Takes care of a string that starts with a quote. Three quotes can cover many lines,
-- but a string with one quote stops at the end of the line if it is never closed.
-- Example input:  "'it\\'s' + x"
-- Example output: ("'it\\'s'", " + x")
lexerText :: String -> (String, String)
lexerText text = (quote ++ body, rest)
    where
        quote        = findQuote text
        (body, rest) = readText quote (drop (length quote) text)


-- Example input:  "\"\"\"hello"  and  "'hello"
-- Example output: "\"\"\""       and  "'"
findQuote :: String -> String
findQuote text
    | "\"\"\"" `isPrefixOf` text = "\"\"\""
    | "'''" `isPrefixOf` text    = "'''"
    | otherwise                  = take 1 text


-- Reads until the closing quote, which is included. A character after a \ never closes the string.
-- Example input:  "'" "hello' + x"
-- Example output: ("hello'", " + x")
readText :: String -> String -> (String, String)
readText _ [] = ([], [])
readText quote text@(c:cs)
    | quote `isPrefixOf` text        = splitAt (length quote) text
    | c == '\n' && length quote == 1 = ([], text)
    | c == '\\'                      = addFront (take 2 text) (readText quote (drop 1 cs))
    | otherwise                      = addFront [c] (readText quote cs)
    where
        addFront front (body, rest) = (front ++ body, rest)


-- Takes care of numbers. The sign is only part of the number after an e, like in 1e-3.
-- Example input:  "1e-3 + x"
-- Example output: ("1e-3", " + x")
lexerNumber :: String -> (String, String)
lexerNumber text = case span isNumberChar text of
    (number, sign:rest@(d:_))
        | sign `elem` "+-" && isDigit d && hasExponent number ->
            let (exponent', left) = span isNumberChar rest
            in  (number ++ [sign] ++ exponent', left)
    result -> result
    where
        isNumberChar c     = isAlphaNum c || c == '_' || c == '.'
        hasExponent number = toLower (last number) == 'e' && not ("0x" `isPrefixOf` map toLower number)


-- Example input:  "@app.route('/')"
-- Example output: ("@app.route", "('/')")
lexerDecorator :: String -> (String, String)
lexerDecorator text = (take 1 text ++ name, rest)
    where
        (name, rest) = span (\c -> isWordChar c || c == '.') (drop 1 text)


isWordChar :: Char -> Bool
isWordChar c = isAlphaNum c || c == '_'


-- Tells if a number starts here. ".5" is a number, but the "." of "x.y" is not.
startsNumber :: String -> Bool
startsNumber ('.':d:_) = isDigit d
startsNumber (d:_)     = isDigit d
startsNumber []        = False

--------------  END OF LEXER FUNCTIONS --------------



--------------  START OF WORD FUNCTIONS --------------

-- Decides what a finished word is. It depends on what is written before and after it.
-- Example input:  "def" False "area" "(r):"
-- Example output: Function "area"
wordClassifier :: String -> Bool -> String -> String -> Token
wordClassifier previous isLineStart word rest
    | previous == "def"        = Function word
    | previous == "class"      = Class word
    | word `elem` keywords     = Keyword word
    | previous == "."          = nameClassifier word rest       -- in x.list or x.match, it is not the python word
    | word `elem` constants    = Constant word
    | word `elem` types        = Class word
    | word `elem` softKeywords && isLineStart && startsBlock rest = Keyword word
    | otherwise                = nameClassifier word rest


-- Example input:  "ValueError" "('no')"  and  "print" "(x)"  and  "x" " + 1"
-- Example output: Class "ValueError"     and  Function "print"  and  Plain "x"
nameClassifier :: String -> String -> Token
nameClassifier word rest
    | isClassName word           = Class word
    | "(" `isPrefixOf` rest      = Function word
    | otherwise                  = Plain word


-- A class name starts with a capital and is not all capitals, so MAX_SIZE is not one
isClassName :: String -> Bool
isClassName word = any isUpper (take 1 word) && any isLower word


-- The line of a match or a case ends with ":", and "match = 5" or "match(x)" are not one
-- Example input:  " command:\n    case 1:"
-- Example output: True
startsBlock :: String -> Bool
startsBlock rest = " " `isPrefixOf` rest && not ("=" `isPrefixOf` drop 1 line) && ':' `elem` line
    where
        line = takeWhile (/= '\n') rest

--------------  END OF WORD FUNCTIONS --------------



--------------  START OF TOKENIZER FUNCTIONS --------------

-- Example input:  "x = 1 # one"
-- Example output: [Plain "x", Plain " ", Plain "=", Plain " ", Number "1", Plain " ", Comment "# one"]
tokenizer :: String -> [Token]
tokenizer text = tokenizeFrom "" True text


-- Remembers the last thing that was not a space, and if we are still at the start of a line
tokenizeFrom :: String -> Bool -> String -> [Token]
tokenizeFrom _ _ [] = []
tokenizeFrom previous isLineStart text@(t:ts)
    | isSpace t = case span isSpace text of
        (spaces, rest) -> Plain spaces : tokenizeFrom previous (isLineStart || '\n' `elem` spaces) rest

    | t == '#' = case break (== '\n') text of
        (comment, rest) -> next (Comment comment) rest

    | t `elem` "\"'" = case lexerText text of
        (string, rest) -> next (Text string) rest

    | startsNumber text = case lexerNumber text of
        (number, rest) -> next (Number number) rest

    | t == '@' && isLineStart = case lexerDecorator text of
        (decorator, rest) -> next (Decorator decorator) rest

    | isAlpha t || t == '_' = case span isWordChar text of
        (word, rest)
            | map toLower word `elem` prefixes && any (`elem` "\"'") (take 1 rest) -> case lexerText rest of
                (string, left) -> next (Text (word ++ string)) left
            | otherwise -> next (wordClassifier previous isLineStart word rest) rest

    | otherwise = next (Plain [t]) ts
    where
        next token rest = token : tokenizeFrom (tokenText token) False rest


-- Example input:  Keyword "if"
-- Example output: "if"
tokenText :: Token -> String
tokenText (Keyword s)   = s
tokenText (Constant s)  = s
tokenText (Function s)  = s
tokenText (Class s)     = s
tokenText (Decorator s) = s
tokenText (Text s)      = s
tokenText (Comment s)   = s
tokenText (Number s)    = s
tokenText (Plain s)     = s

--------------  END OF TOKENIZER FUNCTIONS --------------
