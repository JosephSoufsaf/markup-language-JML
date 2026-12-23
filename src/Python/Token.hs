module Python.Token where

data Token
    = Keyword String      -- if, def, return, ...
    | Constant String     -- True, False, None, self, cls
    | Function String     -- the name after def, or any name followed by (
    | Class String        -- the name after class, types like int, and names like ValueError
    | Decorator String    -- @property
    | Text String         -- "a string", with its quotes and its prefix
    | Comment String      -- # a comment
    | Number String       -- 42, 3.14, 0xFF, 1_000, 1e-3
    | Plain String        -- everything else: other names, operators, spaces and line breaks
    deriving (Show, Eq)

keywords, softKeywords, constants, types, prefixes :: [String]
keywords     = ["and","as","assert","async","await","break","class","continue","def","del","elif","else"
               ,"except","finally","for","from","global","if","import","in","is","lambda","nonlocal","not"
               ,"or","pass","raise","return","try","while","with","yield"]
softKeywords = ["match","case"]          -- only keywords at the start of a line, otherwise normal names
constants    = ["True","False","None","self","cls"]
types        = ["int","float","complex","bool","str","bytes","list","tuple","dict","set","frozenset","object"]
prefixes     = ["r","b","f","u","br","rb","fr","rf"]     -- what can be written right before a quote
