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
A mistake becomes an Error inside the tree, so the rest of the formula can still be read and shown.
findErrors collects their messages.
-}


--------------  START OF ROW FUNCTIONS --------------

-- Reads a whole formula. A row can stop early on a stray symbol like ")",
-- so the symbol becomes an Error and the reading continues after it. A comma is fine: 1, 2, 3 is a list.
-- The accumulator starts empty.
-- Example input:  [Variable 'x', Operator "+", Number "1"]
-- Example output: Row [Var 'x', Operator "+", Num "1"]
parserMath :: [Token] -> [Tree] -> Tree
parserMath tokens acc = case parserRow tokens acc of
    (row, [])                                 -> row
    (Tree.Row items, Token.Structure ',' : rest) -> parserMath rest (items ++ [Tree.Operator ","])
    (Tree.Row items, Token.Structure s : rest) -> parserMath rest (items ++ [strayError s])
    (row, _)                                  -> row


-- Example input:  ')'  and  ';'
-- Example output: Error "stray )" ")"  and  Error "unexpected ;" ";"
strayError :: Char -> Tree
strayError s
    | s `elem` ")]" = Tree.Error ("stray " ++ [s]) [s]
    | otherwise     = Tree.Error ("unexpected " ++ [s]) [s]


-- Something that should be there but is not. It is shown as a red "?".
missingError :: String -> Tree
missingError message = Tree.Error message "?"


-- Collects the messages of all the errors of a formula
-- Example input:  Row [Var 'x', Error "stray )" ")"]
-- Example output: ["stray )"]
findErrors :: Tree -> [String]
findErrors (Tree.Error message _)         = [message]
findErrors (Tree.Row items)               = concatMap findErrors items
findErrors (Tree.Group inside)            = findErrors inside
findErrors (Tree.Fraction top bottom)     = findErrors top ++ findErrors bottom
findErrors (Tree.Power base super)        = findErrors base ++ findErrors super
findErrors (Tree.Subscript base sub)      = findErrors base ++ findErrors sub
findErrors (Tree.SubSuper base sub super) = findErrors base ++ findErrors sub ++ findErrors super
findErrors (Tree.Root index inside)       = concatMap findErrors index ++ findErrors inside
findErrors (Tree.Abs inside)              = findErrors inside
findErrors (Tree.BigOp _ lower upper)     = concatMap findErrors lower ++ concatMap findErrors upper
findErrors (Tree.Matrix rows)             = concatMap (concatMap findErrors) rows
findErrors _                              = []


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
-- of the next one, so a/b/c is read as (a/b)/c. The right side can start with a sign, like in x/-2.
-- Example input:  [Operator "/", Variable 'b'] (Var 'a')
-- Example output: (Fraction (Var 'a') (Var 'b'), [])
parserFraction :: [Token] -> Tree -> (Tree, [Token])
parserFraction (Token.Operator "/" : ts) left = case parserSide ts of
    (right, rest) -> parserFraction rest (Tree.Fraction (dropGroup left) (dropGroup right))
parserFraction tokens left = (left, tokens)


-- Reads what is under a "/": one factor, with an optional sign in front
-- Example input:  [Operator "-", Number "2", Operator "+"]
-- Example output: (Row [Operator "-", Num "2"], [Operator "+"])
parserSide :: [Token] -> (Tree, [Token])
parserSide (Token.Operator o : ts)
    | isSign o = case parserFactor ts of
        (factor, rest) -> (Tree.Row [Tree.Operator o, factor], rest)
parserSide tokens = parserFactor tokens


-- Removes the parentheses around a side of a fraction or around a power, because they are not shown
-- Example input:  Group (Row [Var 'x', Operator "+", Num "1"])
-- Example output: Row [Var 'x', Operator "+", Num "1"]
dropGroup :: Tree -> Tree
dropGroup (Tree.Group inside) = inside
dropGroup tree = tree

--------------  END OF FRACTION FUNCTIONS --------------



--------------  START OF SCRIPT FUNCTIONS --------------

-- Reads one item with its "^" and "_" attached. If it is the name of a call, its "( )" is part of it too.
-- Example input:  [Variable 'x', Structure '^', Number "2", Operator "+"]
-- Example output: (Power (Var 'x') (Num "2"), [Operator "+"])
-- Example input:  [Functions "sin", OpenCall, Variable 'x', Structure ')', Operator "/"]
-- Example output: (Row [Name "sin", Group (Row [Var 'x'])], [Operator "/"])
parserFactor :: [Token] -> (Tree, [Token])
parserFactor tokens = case parserItem tokens of
    (base, afterBase) -> case parserScripts base afterBase of
        (name, rest)
            | startsCall base rest -> case parserItem rest of
                (group, afterGroup) -> case parserScripts group afterGroup of
                    (argument, left) -> (Tree.Row [name, argument], left)
            | otherwise -> (name, rest)


-- Tells if the "(" that comes next belongs to the name before it.
-- A letter needs to touch the "(", but sin (x) is always a call.
-- Example input:  (Var 'f') [OpenCall, Variable 'x']  and  (Var 'f') [Structure '(', Variable 'x']
-- Example output: True                                and  False
startsCall :: Tree -> [Token] -> Bool
startsCall (Tree.Var _) (Token.OpenCall : _)        = True
startsCall (Tree.Name _) (Token.OpenCall : _)       = True
startsCall (Tree.Name name) (Token.Structure '(':_) = name `elem` Token.functions
startsCall _ _                                      = False


-- Attaches the "^" and "_" that come after a base, in any order
-- Example input:  (Var 'x') [Structure '_', Variable 'i', Structure '^', Number "2"]
-- Example output: (SubSuper (Var 'x') (Var 'i') (Num "2"), [])
parserScripts :: Tree -> [Token] -> (Tree, [Token])
parserScripts base (Token.Structure '^' : ts) = case parserScript ts of
    (super, Token.Structure '_' : us) -> case parserScript us of
        (sub, rest) -> (Tree.SubSuper base sub super, rest)
    (super, rest) -> (Tree.Power base super, rest)
parserScripts base (Token.Structure '_' : ts) = case parserScript ts of
    (sub, Token.Structure '^' : us) -> case parserScript us of
        (super, rest) -> (Tree.SubSuper base sub super, rest)
    (sub, rest) -> (Tree.Subscript base sub, rest)
parserScripts base rest = (base, rest)


-- Reads what comes after a "^" or a "_": one item, with an optional sign in front.
-- The parentheses of x^(n+1) are not shown.
-- Example input:  [Operator "-", Variable 'x']
-- Example output: (Row [Operator "-", Var 'x'], [])
parserScript :: [Token] -> (Tree, [Token])
parserScript (Token.Operator o : ts)
    | isSign o = case parserScriptItem ts of
        (item, rest) -> (Tree.Row [Tree.Operator o, item], rest)
parserScript tokens = case parserScriptItem tokens of
    (item, rest) -> (dropGroup item, rest)


-- In e^sin(x) the whole call goes up, but in x^n(x+1) only the n does
parserScriptItem :: [Token] -> (Tree, [Token])
parserScriptItem tokens@(Token.Functions _ : _) = case parserItem tokens of
    (name, rest)
        | startsCall name rest -> case parserItem rest of
            (group, left) -> (Tree.Row [name, group], left)
    result -> result
parserScriptItem tokens = parserItem tokens


isSign :: String -> Bool
isSign o = o `elem` ["+", "-"]

--------------  END OF SCRIPT FUNCTIONS --------------



--------------  START OF ITEM FUNCTIONS --------------

-- Reads the smallest piece of a formula
-- Example input:  [Structure '(', Variable 'x', Structure ')', Number "2"]
-- Example output: (Group (Row [Var 'x']), [Number "2"])
parserItem :: [Token] -> (Tree, [Token])
parserItem [] = (missingError "the formula ended too early", [])
parserItem (Token.Variable v:ts) = (Tree.Var v, ts)
parserItem (Token.Number n:ts) = (Tree.Num n, ts)
parserItem (Token.Name n:ts) = (Tree.Name n, ts)
parserItem (Token.Text t:ts) = (Tree.TextNode t, ts)
parserItem (Token.Operator "/":ts) = (Tree.Error "unexpected /" "/", ts)     -- a "/" with nothing before it
parserItem (Token.Operator o:ts) = (Tree.Operator o, ts)
parserItem (Token.Functions f:ts) = parserFunction f ts
parserItem (Token.Iterator i:ts) = parserIterator i ts
parserItem (Token.OpenCall:ts) = parserItem (Token.Structure '(' : ts)
parserItem (Token.Structure '(':ts) = case parserGroup ts [] of
    (items, rest) -> (Tree.Group (Tree.Row items), rest)
parserItem (Token.Structure '[':ts) = parserMatrix ts []
parserItem tokens@(t@(Token.Structure s):ts)
    | isRowEnd t = (missingError ("something is missing before " ++ [s]), tokens)     -- the ")" belongs to someone else
    | otherwise  = (strayError s, ts)                                                 -- a "^" or "_" with nothing before it


-- Reads the inside of ( ) and removes the ")". The "(" has already been dropped.
-- Commas are kept as operators so they can be shown, or used by splitItems.
-- Example input:  [Number "1", Structure ',', Number "2", Structure ')', Variable 'x']
-- Example output: ([Num "1", Operator ",", Num "2"], [Variable 'x'])
parserGroup :: [Token] -> [Tree] -> ([Tree], [Token])
parserGroup tokens acc = case parserRow tokens acc of
    (Tree.Row items, Token.Structure ')' : rest) -> (items, rest)
    (Tree.Row items, Token.Structure ',' : rest) -> parserGroup rest (items ++ [Tree.Operator ","])
    (Tree.Row items, Token.Structure ';' : rest) -> parserGroup rest (items ++ [strayError ';'])
    (tree, rest)                                 -> ([tree, missingError "( was never closed"], rest)


-- Cuts a list of items in two at the first operator with that name
-- Example input:  "," [Num "3", Operator ",", Var 'x']
-- Example output: ([Num "3"], [Var 'x'])
splitItems :: String -> [Tree] -> ([Tree], [Tree])
splitItems name items = case break (== Tree.Operator name) items of
    (before, after) -> (before, drop 1 after)


-- sqrt and abs need a "(" and one argument, root needs a "(" and two.
-- The others (sin, cos, ...) are only a name.
-- Example input:  "sqrt" [Structure '(', Variable 'x', Structure ')']
-- Example output: (Root Nothing (Row [Var 'x']), [])
parserFunction :: String -> [Token] -> (Tree, [Token])
parserFunction name (Token.Structure '(' : ts)
    | name == "sqrt" && count == 1 = (Tree.Root Nothing (Tree.Row items), rest)
    | name == "abs" && count == 1  = (Tree.Abs (Tree.Row items), rest)
    | name == "root" && count == 2 = (Tree.Root (Just (Tree.Row index)) (Tree.Row contents), rest)
    | name == "root"               = (wrongCount "root takes two arguments", rest)
    | needsArguments name          = (wrongCount (name ++ " takes one argument"), rest)
    where
        (items, rest)      = parserGroup ts []
        (index, contents)  = splitItems "," items
        count              = countArguments items
        wrongCount message = Tree.Row [Tree.Error message name, Tree.Group (Tree.Row items)]
parserFunction name tokens
    | needsArguments name = (Tree.Error (name ++ " must be followed by (") name, tokens)
    | otherwise           = (Tree.Name name, tokens)


needsArguments :: String -> Bool
needsArguments name = name `elem` ["sqrt", "abs", "root"]


-- Counts the arguments between the commas. An empty one makes the count 0, because it is always a mistake.
-- Example input:  [Num "3", Operator ",", Var 'x']
-- Example output: 2
countArguments :: [Tree] -> Int
countArguments items
    | null before                       = 0
    | Tree.Operator "," `notElem` items = 1
    | countArguments after == 0         = 0
    | otherwise                         = 1 + countArguments after
    where
        (before, after) = splitItems "," items


-- Reads the limits of sum, prod, int and lim if there is a "(" right after the name
-- Example input:  "int" [Structure '(', Number "0", Operator "..", Number "1", Structure ')', Variable 'x']
-- Example output: (BigOp "int" (Just (Row [Num "0"])) (Just (Row [Num "1"])), [Variable 'x'])
parserIterator :: String -> [Token] -> (Tree, [Token])
parserIterator name (Token.Structure '(' : ts) = case parserGroup ts [] of
    (items, rest) -> case splitItems ".." items of
        (lower, upper) -> (Tree.BigOp name (toLimit lower) (toLimit upper), rest)
parserIterator name tokens = (Tree.BigOp name Nothing Nothing, tokens)


-- A limit with nothing in it is Nothing
-- Example input:  []
-- Example output: Nothing
toLimit :: [Tree] -> Maybe Tree
toLimit [] = Nothing
toLimit items = Just (Tree.Row items)

--------------  END OF ITEM FUNCTIONS --------------



--------------  START OF MATRIX FUNCTIONS --------------

-- Reads the lines of a matrix and removes the "]". The "[" has already been dropped.
-- Example input:  [Number "1", Number "2", Structure ';', Number "3", Number "4", Structure ']']
-- Example output: (Matrix [[Num "1", Num "2"], [Num "3", Num "4"]], [])
parserMatrix :: [Token] -> [[Tree]] -> (Tree, [Token])
parserMatrix tokens acc = case parserCells tokens [] of
    (cells, Token.Structure ';' : rest) -> parserMatrix rest (acc ++ [cells])
    (cells, Token.Structure ']' : rest) -> (Tree.Matrix (acc ++ [cells]), rest)
    (cells, rest)                       -> (Tree.Matrix (acc ++ [cells ++ [missingError "[ was never closed"]]), rest)


-- Reads the cells of one line. Works like parserRow, but keeps the cells apart.
-- Example input:  [Number "1", Operator "-", Number "2", Structure ']']
-- Example output: ([Num "1", Row [Operator "-", Num "2"]], [Structure ']'])
parserCells :: [Token] -> [Tree] -> ([Tree], [Token])
parserCells [] acc = (acc, [])
parserCells (Token.Structure ',':ts) acc = parserCells ts (acc ++ [strayError ','])
parserCells tokens@(t:_) acc
    | isRowEnd t = (acc, tokens)
    | otherwise = case parserCell tokens of
        (cell, rest) -> parserCells rest (acc ++ [cell])


-- One cell is one term, with an optional sign in front
-- Example input:  [Operator "-", Number "2", Structure ']']
-- Example output: (Row [Operator "-", Num "2"], [Structure ']'])
parserCell :: [Token] -> (Tree, [Token])
parserCell (Token.Operator o : ts)
    | isSign o = case parserTerm ts of
        (term, rest) -> (Tree.Row [Tree.Operator o, term], rest)
parserCell tokens = parserTerm tokens

--------------  END OF MATRIX FUNCTIONS --------------
