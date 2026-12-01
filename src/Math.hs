module Math where 
import Data.Char (isDigit, isAplha)
import Utils.Helper


data Token = Operators String 
    | Functions String --functions that are written through symbols usually abs(x), root(3, x), sqrt(x), etc...
    | Name String -- alpha, pi, gamme, omega, etc...
    | Iterator String -- Big operators: A sum, a multiplication, an integral, etc...
    | Unchanged String -- Anything that doesnt fit as one or the other tokens
    | Symbol String -- infinity, etc... anything that is a symbol but a greek letter
    | Text String -- Explicit text: "this is a sort of comment block"
    | Number String -- Numbers: 43, 23, 1, 0, 1000000
    | Variable Char -- Variables such as x, y, z, etc ...
    | Structure Char -- Token that permit to structure the syntax _, ^, ;, ",", etc...

-- @math{ x = (-b +- sqrt(b^2 - 4*a*c)) / (2*a) }

classifier :: String -> [Token] -> [Token]
classifier (x:xs)
    | isDigit x = numberClassifier (x:xs) []
    | isAlpha x = charClassifier (x:xs) []

-- determines if Number token
numberClassifier :: String -> String -> Token 
numberClassifier (x:xs) acc
    | isDigit x = numberClassifer xs acc:x 
    | x == '.' = numberClassifier xs acc:x
    | otherwise = Number acc
numberClassifier [] acc = Number acc



-- determine if Name, Symbol, Iterator or Unchanged Token
charClassifier :: String -> String -> Token
charClassifier (x:xs) acc
    | isAlpha x = charClassifier xs acc:x
charClassifier (x:xs) acc
    | elem acc names = Name acc
    | elem acc symbols = Symbol acc
    | elem acc iterators = Iterator acc
    | otherwise = Unchanged acc




