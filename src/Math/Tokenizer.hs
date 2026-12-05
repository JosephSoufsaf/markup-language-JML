module Math.Tokenizer where
import Token 
import Data.Char (isDigit, isAlpha)
import Data.List (isPrefixOf, isInfixOf)


-- Takes care of transforming numbers in Tokens
lexerNum :: String -> String -> Bool -> (Token, String)
lexerNum rest@(x:y:xs) acc hasSeenDot 
    | isDigit x = lexerNum (y:xs) (acc ++ [x]) hasSeenDot 
    | x == '.' && isDigit y && (not hasSeenDot)  = lexerNum (xs) (acc ++ [x] ++ [y]) True
    | otherwise = (Number acc, rest)
lexerNum [] acc _ = (Number acc, [])
lexerNum char@[x] acc _ 
    | isDigit x = (Number (acc ++ [x]), [])
    | otherwise = (Number acc, char)



-- Takes care of accumulating enough characters to actually form a word. Works in unision with wordClassifier
wordReader :: String -> String -> (String, String)
wordReader rest@(r:rs) acc
    | isAlpha r = wordReader (rs) (acc ++ [r])
    | otherwise = (acc, rest)
wordReader [] acc = (acc, [])


-- Takes care of transforming words from names, symbols, iterators, functions into tokens or variable if none 
wordClassifier :: String -> [Token]
wordClassifier word
    | word `elem` names = [Name word]
    | word `elem` symbols = [Symbol word]
    | word `elem` iterators = [Iterator word]
    | word `elem` functions = [Function word]
    | otherwise = map Variable word 

-- Uses wordClassifier and wordReader to transform words in tokens and give the rest like all lexers
lexerWord :: String -> ([Token], String)
lexerWord text =
    let (word, rest) = wordReader text []
        tokens = wordClassifier word
    in  (tokens, rest)


-- Takes care of transforming a string into a Text token with the rest after as all lexers do
lexerText :: String -> String -> (Token, String)
lexerText (r:rs) acc
    | r == '"' = (Text acc, rs)
    | otherwise = lexerText (rs) (acc ++ [r])
lexerText [] acc = (Text acc, "")


-- Takes care of transformting a string into a Operator token or into an Unchanged token if it is not an operator.
lexerOperator :: String -> [String] -> (Token, String)
lexerOperator (c:cs) [] = (Unchanged [c], cs)
lexerOperator [] [] = (Unchanged "", [])
lexerOperator text (op:ops)
    | op `isPrefixOf` text = (Operators op, drop (length op) text)
    | otherwise = lexerOperator text ops


-- Calls all the lexers to Tokenize the whole of the text instead of a single part
tokenizer :: String -> [Token]
tokenizer [] = []
tokenizer text@(t:ts)
    | t == ' '  = tokenizer ts
    | t == '"'  = case lexerText ts [] of
        (token, rest) -> token : tokenizer rest
    | isDigit t = case lexerNum text [] False of
        (token, rest) -> token : tokenizer rest
    | isAlpha t = case lexerWord text of
        (tokens, rest) -> tokens ++ tokenizer rest
    | t `elem` structures = Structure t : tokenizer ts
    | otherwise = case lexerOperator text operators of
        (token, rest) -> token : tokenizer rest



