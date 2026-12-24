module Organizer where

import AST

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

--------------  END OF ACCESSOR FUNCTIONS --------------
