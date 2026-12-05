module Math.Token where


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

