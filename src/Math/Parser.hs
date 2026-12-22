module Math.Parser where

import Math.Token (Token)
import qualified Math.Token as Token
import Math.AST (Tree)
import qualified Math.AST as Tree

{-
How the functions stack on top of each other, from the biggest piece to the smallest:

parserMath -> parserRow -> parserTerm -> parserFactor -> parserItem

parserItem goes back up to parserRow when it finds a "(", which is how nesting works.

Every function takes the tokens and gives back what it read plus the tokens it did not use.
Mistakes are not reported yet: a missing ")" is accepted, and a stray symbol is shown as typed.
-}


--------------  START OF ROW FUNCTIONS --------------

-- Reads a whole formula. A row can stop early on a stray symbol like ")",
-- so the symbol is shown as typed and the reading continues after it.
-- The accumulator starts empty.
-- Example input:  [Variable 'x', Operator "+", Number "1"]
-- Example output: Row [Var 'x', Operator "+", Num "1"]
parserMath :: [Token] -> [Tree] -> Tree
parserMath tokens acc = case parserRow tokens acc of
    (row, [])                                 -> row
    (Tree.Row items, Token.Structure s : rest) -> parserMath rest (items ++ [Tree.Operator [s]])
    (row, _)                                  -> row


-- Tells if a token ends the current row. The token is not part of the row.
-- Example input:  Structure ')'
-- Example output: True
isRowEnd :: Token -> Bool
isRowEnd (Token.Structure s) = s `elem` ")];,"
isRowEnd _ = False


-- Takes care of reading terms one after another until the row ends, and gives back the rest
-- Example input:  [Variable 'x', Operator "+", Number "1", Structure ')', Operator "/", Number "2"]
-- Example output: (Row [Var 'x', Operator "+", Num "1"], [Structure ')', Operator "/", Number "2"])
parserRow :: [Token] -> [Tree] -> (Tree, [Token])
parserRow [] acc = (Tree.Row acc, [])
parserRow tokens@(t:_) acc
    | isRowEnd t = (Tree.Row acc, tokens)
    | otherwise = case parserTerm tokens of
        (term, rest) -> parserRow rest (acc ++ [term])

--------------  END OF ROW FUNCTIONS --------------




--------------  START OF FRACTION FUNCTIONS --------------

-- Reads one factor, then every "/ factor" that follows it
-- Example input:  [Variable 'a', Operator "/", Variable 'b', Operator "+", Variable 'c']
-- Example output: (Fraction (Var 'a') (Var 'b'), [Operator "+", Variable 'c'])
parserTerm :: [Token] -> (Tree, [Token])
parserTerm tokens = case parserFactor tokens of
    (factor, rest) -> parserFraction rest factor


-- Takes what is on the left of a possible "/". Each fraction becomes the left side
-- of the next one, so a/b/c is read as (a/b)/c.
-- Example input:  [Operator "/", Variable 'b'] (Var 'a')
-- Example output: (Fraction (Var 'a') (Var 'b'), [])
parserFraction :: [Token] -> Tree -> (Tree, [Token])
parserFraction (Token.Operator "/" : ts) left = case parserFactor ts of
    (right, rest) -> parserFraction rest (Tree.Fraction (dropGroup left) (dropGroup right))
parserFraction tokens left = (left, tokens)


-- Removes the parentheses around a side of a fraction, because they are not shown
-- Example input:  Group (Row [Var 'x', Operator "+", Num "1"])
-- Example output: Row [Var 'x', Operator "+", Num "1"]
dropGroup :: Tree -> Tree
dropGroup (Tree.Group inside) = inside
dropGroup tree = tree

--------------  END OF FRACTION FUNCTIONS --------------



