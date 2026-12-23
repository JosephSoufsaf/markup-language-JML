module Math.AST where

data Tree
    = Num String                               -- 42, 3.14
    | Var Char                                 -- x, y
    | Name String                              -- pi, alpha, inf, and function names like sin (shown upright)
    | TextNode String                          -- "area of circle"
    | Operator String                          -- +, =, <=, and unknown symbols like @
    | Row [Tree]                               -- items side by side
    | Group Tree                               -- the contents of ( )
    | Fraction Tree Tree                       -- top, bottom
    | Power Tree Tree                          -- base, exponent
    | Subscript Tree Tree                      -- base, subscript
    | SubSuper Tree Tree Tree                  -- base, subscript, exponent
    | Root (Maybe Tree) Tree                   -- index (Nothing for sqrt), contents
    | Abs Tree                                 -- contents
    | BigOp String (Maybe Tree) (Maybe Tree)   -- symbol, lower limit, upper limit
    | Matrix [[Tree]]                          -- rows of cells
    | Error String String                      -- message, and what is shown in red in the formula
    deriving (Show, Eq)
