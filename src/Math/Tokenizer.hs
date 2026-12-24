module Math.Tokenizer where

import Math.Token
import Data.Char (isDigit, isAlpha, isSpace)
import Data.List (isPrefixOf)


-- Takes care of transforming numbers into Number tokens
-- Example input:  "3.14 + x"
-- Example output: (Number "3.14", " + x")
lexerNum :: String -> String -> Bool -> (Token, String)
lexerNum rest@(x:y:xs) acc hasSeenDot
    | isDigit x = lexerNum (y:xs) (acc ++ [x]) hasSeenDot
    | x == '.' && isDigit y && (not hasSeenDot) = lexerNum xs (acc ++ [x] ++ [y]) True
    | otherwise = (Number acc, rest)
lexerNum [] acc _ = (Number acc, [])
lexerNum char@[x] acc _
    | isDigit x = (Number (acc ++ [x]), [])
    | otherwise = (Number acc, char)


-- Takes care of accumulating enough characters to actually form a word. Works in unison with wordClassifier
-- Example input:  "sin(x)"
-- Example output: ("sin", "(x)")
wordReader :: String -> String -> (String, String)
wordReader rest@(r:rs) acc
    | isAlpha r = wordReader rs (acc ++ [r])
    | otherwise = (acc, rest)
wordReader [] acc = (acc, [])


-- Takes care of transforming a finished word into tokens: a Name, an Iterator or a Functions
-- if it is a known word, and one Variable per letter if it is not
-- Example input:  "xy"
-- Example output: [Variable 'x', Variable 'y']
wordClassifier :: String -> [Token]
wordClassifier word
    | word `elem` names     = [Name word]
    | word `elem` iterators = [Iterator word]
    | word `elem` functions = [Functions word]
    | otherwise             = map Variable word


-- Uses wordReader and wordClassifier to transform a word into tokens and gives back the rest like all lexers
lexerWord :: String -> ([Token], String)
lexerWord text =
    let (word, rest) = wordReader text []
        tokens = wordClassifier word
    in  (tokens, rest)


-- Takes care of transforming quoted text into a Text token. The opening quote has already been dropped.
-- Example input:  "area\" = pi"
-- Example output: (Text "area", " = pi")
lexerText :: String -> String -> (Token, String)
lexerText (r:rs) acc
    | r == '"'  = (Text acc, rs)
    | otherwise = lexerText rs (acc ++ [r])
lexerText [] acc = (Text acc, "")


-- Takes care of transforming the front of a string into an Operators token.
-- If no known operator matches, the first character is taken as an Operators token as it is,
-- so unknown characters like @ or $ are shown as typed.
-- Example input:  "->0)"  and  "@x"
-- Example output: (Operators "->", "0)")  and  (Operators "@", "x")
lexerOperator :: String -> [String] -> (Token, String)
lexerOperator (c:cs) [] = (Operator [c], cs)
lexerOperator [] []     = (Operator "", [])
lexerOperator text (op:ops)
    | op `isPrefixOf` text = (Operator op, drop (length op) text)
    | otherwise = lexerOperator text ops


-- Takes care of a "(" that touches what is before it. f(x) is a call, but f (x) is two things side by side.
-- After sqrt, sum and the others that always need a "(", it stays a normal "(".
-- Example input:  (Variable 'f') "(x)"           and  (Variable 'f') " (x)"
-- Example output: [OpenCall, Variable 'x', Structure ')']  and  [Structure '(', Variable 'x', Structure ')']
afterToken :: Token -> String -> [Token]
afterToken token ('(':rest)
    | canCall token = OpenCall : tokenizer rest
    where
        canCall (Variable _)     = True
        canCall (Name _)         = True
        canCall (Number _)       = True
        canCall (Functions name) = name `notElem` ["sqrt", "root", "abs"]
        canCall _                = False
afterToken _ rest = tokenizer rest


-- Calls all the lexers to tokenize the whole text instead of a single part
-- Example input:  "x^2 + 1"
-- Example output: [Variable 'x', Structure '^', Number "2", Operators "+", Number "1"]
tokenizer :: String -> [Token]
tokenizer [] = []
tokenizer text@(t:ts)
    | isSpace t = tokenizer ts
    
    | t == '"' = case lexerText ts [] of
        (token, rest) -> token : tokenizer rest
        
    | isDigit t = case lexerNum text [] False of
        (token, rest) -> token : afterToken token rest

    | isAlpha t = case lexerWord text of
        (tokens, rest) -> tokens ++ afterToken (last tokens) rest

    | t `elem` structures = Structure t : tokenizer ts
    
    | otherwise = case lexerOperator text operators of
        (token, rest) -> token : tokenizer rest
