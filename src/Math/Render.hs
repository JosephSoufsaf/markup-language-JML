{-# LANGUAGE OverloadedStrings #-}

module Math.Render (renderFormula) where

import Lucid
import Lucid.Base (makeElement)
import Data.Text (Text, pack)
import Math.AST (Tree)
import qualified Math.AST as Tree
import Math.Token (functions)
import Math.Tokenizer (tokenizer)
import Math.Parser (parserMath)


--------------  START OF FORMULA FUNCTIONS --------------

-- Takes the text of an @math block all the way to HTML: tokenizer, then parser, then render.
-- This is the only function the rest of the project needs.
-- Example input:  "x + 1"
-- Example output: <math display="block"><mrow><mi>x</mi><mo>+</mo><mn>1</mn></mrow></math>
renderFormula :: String -> Html ()
renderFormula text = term "math" [term "display" "block"] (renderMath (parserMath (tokenizer text) []))


-- Turns a tree into MathML. Every case gives back exactly ONE element,
-- because tags like mfrac and msup count their children.
-- Example input:  Fraction (Var 'a') (Num "2")
-- Example output: <mfrac><mi>a</mi><mn>2</mn></mfrac>
renderMath :: Tree -> Html ()
renderMath (Tree.Num n)                   = tag "mn" (toHtml n)
renderMath (Tree.Var v)                   = tag "mi" (toHtml [v])
renderMath (Tree.Name n)
    | n `elem` functions                  = renderFunction n
    | otherwise                           = renderUpright (nameSymbol n)
renderMath (Tree.TextNode t)              = tag "mtext" (toHtml t)
renderMath (Tree.Operator o)              = renderOperator (operatorSymbol o)
renderMath (Tree.Row items)               = tag "mrow" (mapM_ renderMath items)
renderMath (Tree.Group inside)            = renderBetween "(" ")" (renderMath inside)
renderMath (Tree.Abs inside)              = renderBetween "|" "|" (renderMath inside)
renderMath (Tree.Fraction top bottom)     = tag "mfrac" (renderMath top <> renderMath bottom)
renderMath (Tree.Power base super)        = tag "msup" (renderMath base <> renderMath super)
renderMath (Tree.Subscript base sub)      = tag "msub" (renderMath base <> renderMath sub)
renderMath (Tree.SubSuper base sub super) = tag "msubsup" (renderMath base <> renderMath sub <> renderMath super)
renderMath (Tree.Root Nothing inside)     = tag "msqrt" (renderMath inside)
renderMath (Tree.Root (Just index) inside) = tag "mroot" (renderMath inside <> renderMath index)   -- MathML wants the index last
renderMath (Tree.BigOp name lower upper)  = renderBigOp (renderOperator (iteratorSymbol name)) lower upper
renderMath (Tree.Matrix rows)             = renderBetween "[" "]" (tag "mtable" (mapM_ renderMatrixRow rows))
renderMath (Tree.Error message shown)     = term "mtext" [class_ "wrong", title_ (pack message)] (toHtml shown)

--------------  END OF FORMULA FUNCTIONS --------------



--------------  START OF HELPER FUNCTIONS --------------

-- Lucid has no MathML tags, so this makes one from its name
tag :: Text -> Html () -> Html ()
tag = makeElement


renderOperator :: String -> Html ()
renderOperator o = tag "mo" (toHtml o)


-- A single letter in mi is italic unless we say otherwise, so pi needs "normal" to be upright
renderUpright :: String -> Html ()
renderUpright name = term "mi" [term "mathvariant" "normal"] (toHtml name)


-- The small space on each side keeps "sin x" from being shown as "sinx"
renderFunction :: String -> Html ()
renderFunction name = term "mo" [term "lspace" "0.17em", term "rspace" "0.17em"] (toHtml name)


-- Puts brackets that grow with what is inside
-- Example input:  "(" ")" (the html of x)
-- Example output: <mrow><mo>(</mo><mi>x</mi><mo>)</mo></mrow>
renderBetween :: String -> String -> Html () -> Html ()
renderBetween open close inside = tag "mrow" (renderOperator open <> inside <> renderOperator close)


-- The tag depends on which limits are there
renderBigOp :: Html () -> Maybe Tree -> Maybe Tree -> Html ()
renderBigOp symbol Nothing Nothing           = symbol
renderBigOp symbol (Just lower) Nothing      = tag "munder" (symbol <> renderMath lower)
renderBigOp symbol Nothing (Just upper)      = tag "mover" (symbol <> renderMath upper)
renderBigOp symbol (Just lower) (Just upper) = tag "munderover" (symbol <> renderMath lower <> renderMath upper)


-- Example input:  [Num "1", Num "2"]
-- Example output: <mtr><mtd><mn>1</mn></mtd><mtd><mn>2</mn></mtd></mtr>
renderMatrixRow :: [Tree] -> Html ()
renderMatrixRow cells = tag "mtr" (mapM_ renderCell cells)
  where
    renderCell :: Tree -> Html ()
    renderCell cell = tag "mtd" (renderMath cell)

--------------  END OF HELPER FUNCTIONS --------------



--------------  START OF SYMBOL FUNCTIONS --------------

-- What is typed on the left, what is shown on the right. Anything else is shown as typed.
-- Example input:  "<="
-- Example output: "≤"
operatorSymbol :: String -> String
operatorSymbol "*"   = "·"
operatorSymbol "-"   = "−"
operatorSymbol "+-"  = "±"
operatorSymbol "->"  = "→"
operatorSymbol "=>"  = "⇒"
operatorSymbol "!="  = "≠"
operatorSymbol "<="  = "≤"
operatorSymbol ">="  = "≥"
operatorSymbol "~="  = "≈"
operatorSymbol "..." = "…"
operatorSymbol o     = o


iteratorSymbol :: String -> String
iteratorSymbol "sum"  = "∑"
iteratorSymbol "prod" = "∏"
iteratorSymbol "int"  = "∫"
iteratorSymbol name   = name


-- Example input:  "alpha"
-- Example output: "α"
nameSymbol :: String -> String
nameSymbol "alpha"   = "α"
nameSymbol "beta"    = "β"
nameSymbol "gamma"   = "γ"
nameSymbol "delta"   = "δ"
nameSymbol "epsilon" = "ε"
nameSymbol "theta"   = "θ"
nameSymbol "lambda"  = "λ"
nameSymbol "mu"      = "μ"
nameSymbol "pi"      = "π"
nameSymbol "sigma"   = "σ"
nameSymbol "phi"     = "φ"
nameSymbol "omega"   = "ω"
nameSymbol "Gamma"   = "Γ"
nameSymbol "Delta"   = "Δ"
nameSymbol "Theta"   = "Θ"
nameSymbol "Lambda"  = "Λ"
nameSymbol "Pi"      = "Π"
nameSymbol "Sigma"   = "Σ"
nameSymbol "Phi"     = "Φ"
nameSymbol "Omega"   = "Ω"
nameSymbol "inf"     = "∞"
nameSymbol name      = name

--------------  END OF SYMBOL FUNCTIONS --------------
