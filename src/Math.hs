module Math where 
import Data.Char (isDigit, isAplha)
import Utils.Helper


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
structures = "_^;,(){}[]"

-- multi-character operators must come before their prefixes
operators :: [String]
operators = ["+-","->","<=",">=","!=","+","-","*","/","=","<",">","~"]

lexerNum :: String -> String -> Bool -> (Token, String)
lexerNum rest@(x:y:xs) accumulator hasSeenDot 
    | isDigit x = lexerNum (y:xs) (accumulator ++ [x]) hasSeenDot 
    | x == '.' && isDigit y && (not hasSeenDot)  = lexerNum (xs) (accumulator ++ [x] ++ [y]) True
    | otherwise = (Number accumulator, rest)
lexerNum [] accumulator _ = (Number accumulator, [])
lexerNum char@[x] accumulator _ 
    | isDigit x = (Number (accumulator ++ [x]), [])
    | otherwise = (Number accumulator, char)


{-

whole string untouched = sin(x) - cos(x) + abs(y)
string after it goes through wordReader = (sin, "(x) - cos(x) + abs(y)")

before it goes through wordClassifer = (sin, "(x) - cos(x) + abs(y)")
string after it goes through wordClassifer = (Function sin, "(x) - cos(x) + abs(y)")

 -}
wordReader :: String -> String -> (String, String)
wordReader rest@(x:xs) accumulator
    | isAlpha x = wordReader (xs) (accumulator ++ [x])
    | otherwise = (accumulator, rest)
wordReader [] accumulator = (accumulator, [])


wordClassifier :: String -> [Token]
wordClassifier word
    | word `elem` names = [Name word]
    | word `elem` symbols = [Symbol word]
    | word `elem` iterators = [Iterator word]
    | word `elem` functions = [Function word]
    | otherwise = map Variable word 




