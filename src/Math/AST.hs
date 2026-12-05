module Math.AST where

data Tree
    = Num String                               -- 42, 3.14
    | Var Char                                 -- x, y
    | Name String                              -- pi, alpha, inf (shown upright)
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
    | Function String                          -- sin, cos, log (shown upright)
    | Matrix [[Tree]]                          -- rows of cells
    deriving (Show, Eq)
