## Regression: `{.cursor.}` on a local in the body of a `for` was ignored. The
## iterinliner turned the pragma into a `cursor` declaration everywhere but in
## a body it copied for a `yield`, so the local was an owner: each of them was
## a `=dup` and a `=destroy`. The same local in a `while` copies nothing.

import std / [syncio]

type
  Traced = object
    id: int

proc `=destroy`(x: Traced) =
  if x.id != 0: echo "destroy ", x.id

proc `=wasMoved`(x: var Traced) =
  x.id = 0

proc `=dup`(x: Traced): Traced =
  echo "dup ", x.id
  result = Traced(id: x.id)

proc `=copy`(dest: var Traced; src: Traced) =
  echo "copy ", src.id
  dest.id = src.id

iterator twoYields(): int =
  yield 0
  yield 1

proc inWhile(s: seq[Traced]): int =
  result = 0
  var i = 0
  while i < s.len:
    let x {.cursor.} = s[i]
    result += x.id
    inc i

proc inFor(s: seq[Traced]): int =
  result = 0
  for i in 0 ..< s.len:
    let x {.cursor.} = s[i]
    result += x.id

proc inNestedFor(s: seq[Traced]): int =
  result = 0
  for i in 0 ..< s.len:
    if i == 1:
      let x {.cursor.} = s[i]
      for j in 0 ..< s.len:
        let y {.cursor.} = s[j]
        result += x.id * y.id

proc perYield(s: seq[Traced]): int =
  result = 0
  for i in twoYields():
    let x {.cursor.} = s[i]
    result += x.id

proc reassigned(s: seq[Traced]): int =
  result = 0
  for i in 0 ..< s.len:
    var x {.cursor.} = s[i]
    result += x.id
    x = s[0]
    result += x.id

proc storedFromCursor(s: seq[Traced]): int =
  ## What is stored from a cursor is still a copy of its own.
  result = 0
  var kept = default(Traced)
  for i in 0 ..< s.len:
    let x {.cursor.} = s[i]
    if i == 1: kept = x
    result += x.id
  result += kept.id

proc main =
  let s = @[Traced(id: 1), Traced(id: 2)]
  echo "while ", inWhile(s)
  echo "for ", inFor(s)
  echo "nested ", inNestedFor(s)
  echo "yields ", perYield(s)
  echo "reassigned ", reassigned(s)
  echo "kept ", storedFromCursor(s)
  echo "end"

main()
