module Math.Token where

data Token 
    = Operator String   -- signs, and any character nothing else claims
    | Functions String          -- sqrt, root, abs, sin, cos, ...
    | Iterator String           -- sum, prod, int, lim
    | Name String               -- alpha, pi, ..., and inf
    | Text String               -- "quoted text"
    | Number String             -- 42, 3.14
    | Variable Char             -- x, y, z
    | Structure Char            -- ( ) [ ] ; , ^ _
    | OpenCall                  -- a ( that touches the letter or number before it, like in f(x)
    deriving (Show, Eq)

names, iterators, functions :: [String]
names     = ["alpha","beta","gamma","delta","epsilon","theta","lambda","mu","pi","sigma","phi","omega"
            ,"Gamma","Delta","Theta","Lambda","Pi","Sigma","Phi","Omega","inf"]
iterators = ["sum","prod","int","lim"]
functions = ["sqrt","root","abs","sin","cos","tan","log","ln"]

structures :: String
structures = "_^;,()[]"

operators :: [String]
operators = ["...", "..", "+-", "->", "=>", "<=", ">=", "!=", "~=", "+", "-", "*", "/", "=", "<", ">", "~"]
