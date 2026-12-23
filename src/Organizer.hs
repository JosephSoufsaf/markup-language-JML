module Organizer where

import AST
import qualified Data.Map as Map
import Data.Map (Map)
import Data.Char (toLower)
import Data.List (sort, sortBy)
import Data.Ord (comparing)

--------------  START OF ACCESSOR FUNCTIONS --------------

-- Extracts the list of notes from a document.
-- Example Input : Document [Note (Content 0 [Plain "Buy milk"]) [Tag "shopping"]] []
-- Example Output: [Note (Content 0 [Plain "Buy milk"]) [Tag "shopping"]]
getNotes :: Document -> [Note]
getNotes (Document notes _) = notes


-- Extracts the list of errors from a document.
-- Example Input : Document [] [Error 3 "this block is never closed"]
-- Example Output: [Error 3 "this block is never closed"]
getErrors :: Document -> [Error]
getErrors (Document _ errors) = errors


-- Extracts the content part of a note, ignoring its tags.
-- Example Input : Note (Content 0 [Plain "Buy milk"]) [Tag "shopping"]
-- Example Output: Content 0 [Plain "Buy milk"]
getContent :: Note -> Content
getContent (Note content _) = content


-- Returns the FIRST tag of a note, or Nothing if the note has no tags.
-- Only the first tag is used to file a note, so a note tagged
-- "@shopping@walmart" is filed under "shopping" only.
-- Example Input : Note (Content 0 [Plain "Buy milk"]) [Tag "shopping", Tag "walmart"]
-- Example Output: Just (Tag "shopping")
-- Example Input : Note (Content 1 [Plain "No tag here"]) []
-- Example Output: Nothing
getTag :: Note -> Maybe Tag
getTag (Note _ [])    = Nothing
getTag (Note _ (t:_)) = Just t


-- Returns ALL the tags of a note, or Nothing if the note has none.
-- (Not used yet. Note that Parser.hs also defines a getTags with a
-- different type, so importing both modules together will be ambiguous.)
-- Example Input : Note (Content 0 [Plain "Buy milk"]) [Tag "shopping", Tag "walmart"]
-- Example Output: Just [Tag "shopping", Tag "walmart"]
getTags :: Note -> Maybe [Tag]
getTags (Note _ [])   = Nothing
getTags (Note _ tags) = Just tags

--------------  END OF ACCESSOR FUNCTIONS --------------



--------------  START OF GROUPING FUNCTIONS --------------

-- Turns each note into a (title, contents) pair.
-- The title is the note's first tag, or Tag "misc" if it has none.
-- The content is wrapped in a list so pairs can be merged with (++) later.
-- The result is a plain list: the same tag can appear several times,
-- and the notes stay in document order.
-- Example Input : [ Note (Content 0 [Plain "Buy milk"]) [Tag "shopping"]
--                 , Note (Content 1 [Plain "No tag here"]) []
--                 , Note (Content 2 [Plain "Get eggs"]) [Tag "shopping"] ]
-- Example Output: [ (Tag "shopping", [Content 0 [Plain "Buy milk"]])
--                 , (Tag "misc",     [Content 1 [Plain "No tag here"]])
--                 , (Tag "shopping", [Content 2 [Plain "Get eggs"]]) ]
notesToPairs :: [Note] -> [(Tag, [Content])]
notesToPairs [] = []
notesToPairs (note:notes) =
    case getTag note of
        Nothing  -> (Tag "misc", [getContent note]) : notesToPairs notes
        Just tag -> (tag, [getContent note]) : notesToPairs notes


-- Builds the dictionary: each tag becomes ONE key, and the contents of
-- all pairs sharing that tag are merged into one list with (++).
-- Careful: fromListWith applies the function as (new ++ old), so the
-- contents of each tag come out in REVERSE document order.
-- Example Input : [ (Tag "shopping", [c0]), (Tag "misc", [c1]), (Tag "shopping", [c2]) ]
-- Example Output: fromList [ (Tag "misc", [c1]), (Tag "shopping", [c2, c0]) ]
groupByFirstTag :: [(Tag, [Content])] -> Map Tag [Content]
groupByFirstTag = Map.fromListWith (++)


-- Restores document order inside each tag. This works because the Ord
-- instance of Content compares notes by their index.
-- Example Input : fromList [ (Tag "shopping", [c2, c0]) ]
-- Example Output: fromList [ (Tag "shopping", [c0, c2]) ]
sortContents :: Map Tag [Content] -> Map Tag [Content]
sortContents = Map.map sort


-- Moves the "misc" group to the end of a list of pairs, keeping the
-- relative order of everything else. It works on a LIST, not a Map,
-- because a Map is always ordered by key. Use it on (Map.toList m).
-- Example Input : [ (Tag "misc", [c1]), (Tag "shopping", [c0]) ]
-- Example Output: [ (Tag "shopping", [c0]), (Tag "misc", [c1]) ]
sortMiscLast :: [(Tag, [Content])] -> [(Tag, [Content])]
sortMiscLast pairs = filter (not . isMisc) pairs ++ filter isMisc pairs
  where
    -- True for the pair whose title is "misc"
    isMisc (Tag "misc", _) = True
    isMisc _               = False

--------------  END OF GROUPING FUNCTIONS --------------



--------------  START OF SORTING FUNCTIONS --------------

-- Plain text of a piece of content, used for alphabetical sorting.
-- Example Input : Content 0 [Plain "Buy ", Bold "milk"]
-- Example Output: "Buy milk"
contentText :: Content -> String
contentText (Content _ styled) = concatMap styledText styled
  where
    styledText (Italic s) = s
    styledText (Bold s)   = s
    styledText (Plain s)  = s
contentText (Python _ text)    = text
contentText (Math _ text _)      = text
contentText (Drawing _ text)   = text


-- Groups the (tag, [content]) pairs into one entry per tag, with the
-- contents of each tag in document order.
singleTagSorting :: [(Tag, [Content])] -> Map Tag [Content]
singleTagSorting = sortContents . groupByFirstTag


-- What the alphabetical sort compares. Capitals do not matter, so "Work" is after "apple".
-- Example Input : "Work"
-- Example Output: "work"
sortKey :: String -> String
sortKey = map toLower


-- Flat view, alphabetical: groups sorted by tag name, notes by their text.
sortFlatAlphabetical :: [(Tag, [Content])] -> [(Tag, [Content])]
sortFlatAlphabetical groups =
    sortBy (comparing (\(Tag name, _) -> sortKey name))
           [ (tag, sortBy (comparing (sortKey . contentText)) contents) | (tag, contents) <- groups ]


-- Flat view, chronological: groups ordered by their earliest note,
-- notes in the order they were written.
sortFlatChronological :: [(Tag, [Content])] -> [(Tag, [Content])]
sortFlatChronological groups =
    sortBy (comparing (\(_, contents) -> minimum (maxBound : map contentIndex contents)))
           [ (tag, sort contents) | (tag, contents) <- groups ]

--------------  END OF SORTING FUNCTIONS --------------
