module Tree (buildTree, sortTreeAlphabetical, sortTreeChronological, minIndex) where

import AST
import Organizer (contentText, sortKey)
import Data.List (sortBy)
import Data.Ord (comparing)
import qualified Data.Map as Map

{-
A TagNode has its own notes and its nested tags, in two separate lists:

TagNode tag notes tags

The whole file is one tree. Its root has an empty name, and its own notes are the ones with no tag.
A tag is never twice in the same list, so @a@b and @a@c always share the same "a".
-}


--------------  START OF BUILD FUNCTIONS --------------

-- Example input:  [ Note (Content 0 [Plain "Buy milk"]) [Tag "shopping", Tag "walmart"]
--                 , Note (Content 1 [Plain "Buy bread"]) [Tag "shopping"]
--                 , Note (Content 2 [Plain "No tag"]) [] ]
-- Example output: TagNode (Tag "") [Content 2 [Plain "No tag"]]
--                     [ TagNode (Tag "shopping") [Content 1 [Plain "Buy bread"]]
--                           [ TagNode (Tag "walmart") [Content 0 [Plain "Buy milk"]] [] ] ]
buildTree :: [Note] -> DocTree
buildTree = buildNode (Tag "")


-- The notes with no tag left belong to this node. The others are grouped by their first tag,
-- and each group becomes a nested node, without that first tag.
buildNode :: Tag -> [Note] -> DocTree
buildNode tag notes = TagNode tag ownNotes [buildNode name group | (name, group) <- groupByFirstTag notes]
  where
    ownNotes = [content | Note content [] <- notes]


-- Example input:  [Note c0 [Tag "a", Tag "b"], Note c1 [Tag "z"], Note c2 [Tag "a"], Note c3 []]
-- Example output: [(Tag "a", [Note c0 [Tag "b"], Note c2 []]), (Tag "z", [Note c1 []])]
-- The list is reversed because fromListWith puts each new note in front of the others.
groupByFirstTag :: [Note] -> [(Tag, [Note])]
groupByFirstTag notes =
    Map.toList (Map.fromListWith (++) (reverse [(tag, [Note content rest]) | Note content (tag:rest) <- notes]))

--------------  END OF BUILD FUNCTIONS --------------



--------------  START OF SORT FUNCTIONS --------------

-- Sorts the notes and the nested tags of every node by their text, capitals do not matter
-- Example input:  TagNode (Tag "") [] [TagNode (Tag "zoo") [] [], TagNode (Tag "Animals") [] []]
-- Example output: TagNode (Tag "") [] [TagNode (Tag "Animals") [] [], TagNode (Tag "zoo") [] []]
sortTreeAlphabetical :: DocTree -> DocTree
sortTreeAlphabetical (TagNode tag notes tags) =
    TagNode tag (sortBy (comparing (sortKey . contentText)) notes)
                (sortBy (comparing nodeName) (map sortTreeAlphabetical tags))
  where
    nodeName (TagNode (Tag name) _ _) = sortKey name


-- Sorts the notes and the nested tags of every node by their place in the file
-- Example input:  TagNode (Tag "") [] [TagNode (Tag "a") [Content 1 []] [], TagNode (Tag "z") [Content 0 []] []]
-- Example output: TagNode (Tag "") [] [TagNode (Tag "z") [Content 0 []] [], TagNode (Tag "a") [Content 1 []] []]
sortTreeChronological :: DocTree -> DocTree
sortTreeChronological (TagNode tag notes tags) =
    TagNode tag (sortBy (comparing contentIndex) notes)
                (sortBy (comparing minIndex) (map sortTreeChronological tags))


-- The place in the file of the first note of a tag, or of any tag nested in it
-- Example input:  TagNode (Tag "shopping") [Content 2 [Plain "b"]] [TagNode (Tag "walmart") [Content 0 [Plain "a"]] []]
-- Example output: 0
minIndex :: DocTree -> Int
minIndex (TagNode _ notes tags) = minimum (maxBound : map contentIndex notes ++ map minIndex tags)

--------------  END OF SORT FUNCTIONS --------------
