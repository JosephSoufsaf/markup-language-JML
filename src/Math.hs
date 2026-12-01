module Math where 
import Data.Char (isDigit, isAplha)
import Utils.Helper


data Token = Operators String 
    | Functions String --functions that are written through symbols usually abs(x), root(3, x), sqrt(x), etc...
    | Iterators String -- Big operators: A sum, a multiplication, an integral, etc...
    | Text String -- Explicit text: "this is a sort of comment block"
    | Numbers String -- Numbers: 43, 23, 1, 0, 1000000
    | Name String -- greek letters: alpha, mu, pi, etc...
    | Symbol String -- infinity, etc... anything that is a symbol but a greek letter
    | Variable Char -- Variables such as x, y, z, etc ...
    | Unchanged String -- Anything that doesnt fit as one or the other tokens
    | Structure Char -- Token that permit to structure the syntax _, ^, ;, ",", etc...

-- @math{ x = (-b +- sqrt(b^2 - 4*a*c)) / (2*a) }

classifier :: String -> [Token] -> [Token]
classifier (x:xs)
    | isDigit x = numberClassifier (x:xs)


numberClassifier :: String -> String -> Token 
numberClassifier (x:xs) acc
    | isDigit x = numberClassifer xs acc:x 
numberClassifier (x:xs)
    | x == '.' = numberClassifier xs acc:x
numberClassifier [] acc = Numbers acc


charClassifier :: String -> String -> Token
charClassifier (x:xs) acc
    | 



