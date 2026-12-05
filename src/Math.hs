module Math where 
import Data.Char (isDigit, isAlpha)
import Utils.Helper
import Data.List (isPrefixOf, isInfixOf)


data Token = Operators String 
    | Function String --functions that are written through symbols usually abs(x), root(3, x), sqrt(x), etc...
    | Name String -- alpha, pi, gamme, omega, etc...
    | Iterator String -- Big operators: A sum, a multiplication, an integral, etc...
    | Unchanged String -- Anything that doesnt fit as one or the other tokens
    | Symbol String -- infinity, etc... anything that is a symbol but a greek letter
    | Text String -- Explicit text: "this is a sort of comment block"
    | Number String -- Numbers: 43, 23, 1, 0, 1000000
    | Variable Char -- Variables such as x, y, z, etc ...
    | Structure Char -- Token that permit to structure the syntax _, ^, ;, ",", etc...
    deriving (Show, Eq)

names, symbols, iterators, functions :: [String]
names     = ["alpha","beta","gamma","delta","theta","lambda","mu","pi","sigma","omega"]
symbols   = ["inf","partial","nabla"]
iterators = ["sum","prod","int","lim"]
functions = ["sqrt","root","abs","norm","frac","sin","cos","tan","log","ln"]

structures :: String
structures = "_^;,()[]"

operators :: [String]
operators = ["...", "..", "+-", "->", "=>", "<=", ">=", "!=", "~=", "+", "-", "*", "/", "=", "<", ">", "~"]

lexerNum :: String -> String -> Bool -> (Token, String)
lexerNum rest@(x:y:xs) acc hasSeenDot 
    | isDigit x = lexerNum (y:xs) (acc ++ [x]) hasSeenDot 
    | x == '.' && isDigit y && (not hasSeenDot)  = lexerNum (xs) (acc ++ [x] ++ [y]) True
    | otherwise = (Number acc, rest)
lexerNum [] acc _ = (Number acc, [])
lexerNum char@[x] acc _ 
    | isDigit x = (Number (acc ++ [x]), [])
    | otherwise = (Number acc, char)

wordReader :: String -> String -> (String, String)
wordReader rest@(r:rs) acc
    | isAlpha r = wordReader (rs) (acc ++ [r])
    | otherwise = (acc, rest)
wordReader [] acc = (acc, [])


wordClassifier :: String -> [Token]
wordClassifier word
    | word `elem` names = [Name word]
    | word `elem` symbols = [Symbol word]
    | word `elem` iterators = [Iterator word]
    | word `elem` functions = [Function word]
    | otherwise = map Variable word 

lexerWord :: String -> ([Token], String)
lexerWord text =
    let (word, rest) = wordReader text []
        tokens = wordClassifier word
    in  (tokens, rest)




-- "this is something I have to make" = pi -> ("this is something I have to make", " = pi")
lexerText :: String -> String -> (Token, String)
lexerText (r:rs) acc
    | r == '"' = (Text acc, rs)
    | otherwise = lexerText (rs) (acc ++ [r])
lexerText [] acc = (Text acc, "")

     
lexerOperator :: String -> [String] -> (Token, String)
lexerOperator (c:cs) [] = (Unchanged [c], cs)
lexerOperator [] [] = (Unchanged "", [])
lexerOperator text (op:ops)
    | op `isPrefixOf` text = (Operators op, drop (length op) text)
    | otherwise            = lexerOperator text ops



tokenizer :: String -> [Token]
tokenizer [] = []
tokenizer text@(t:ts)
    | t == ' '              = tokenizer ts
    | t == '"'              = case lexerText ts [] of
                                (token, rest) -> token : tokenizer rest
    | isDigit t             = case lexerNum text [] False of
                                (token, rest) -> token : tokenizer rest
    | isAlpha t             = case lexerWord text of
                                (tokens, rest) -> tokens ++ tokenizer rest
    | t `elem` structures   = Structure t : tokenizer ts
    | otherwise             = case lexerOperator text operators of
                                (token, rest) -> token : tokenizer rest
