module AST where

import qualified Math.AST as Math

data Note = Note Content [Tag]
    deriving (Show, Eq)

-- A piece of content is either ordinary styled text, or a special block
-- (@python{...}, @math{...}, @drawing{...}) whose body is kept as raw text.
-- A formula also has its tree, so it is only parsed once.
data Content = Content Int [StyledText]
    | Python Int String
    | Math Int String Math.Tree
    | Drawing Int String
    deriving (Show)

data Tag = Tag String
    deriving (Show, Eq, Ord) 

data Document = Document [Note] [Error]
    deriving (Show, Eq)

-- The line number in the file and the message
data Error = Error Int String
    deriving (Show, Eq)

-- A tag, its own notes, and the tags nested in it. Tree.hs explains how it is built.
data DocTree = TagNode Tag [Content] [DocTree]
    deriving (Show, Eq)

data StyledText = Italic String | Bold String | Plain String
    deriving (Show, Eq)

contentIndex :: Content -> Int
contentIndex (Content i _) = i
contentIndex (Python i _)  = i
contentIndex (Math i _ _)  = i
contentIndex (Drawing i _) = i

instance Eq Content where
    a == b = contentIndex a == contentIndex b

instance Ord Content where
    compare a b = compare (contentIndex a) (contentIndex b)

