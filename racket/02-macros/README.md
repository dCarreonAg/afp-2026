# Racket 2 — Macros

## Key ideas

### What a macro is
A source-to-source transformation done **before compilation**. Racket programs are S-expressions, so transforming code is ordinary data processing — **metaprogramming**. Uses: shorthand, parameterisation, and above all **language extension** (new constructs like `while`).

### Why macros: functions are strict
A function evaluates all its arguments first, so `or2` can't be a function — `(or2 true (/ 3 0))` would crash. As a macro it becomes `(if true true (/ 3 0))` and the division is never evaluated.

> Macros control **when and whether** something gets evaluated. Functions can't.

### Pitfall 1: double evaluation
`(define-syntax-rule (or2 x y) (if x x y))` copies `x` twice. With side effects, they happen twice. This is *not* Haskell laziness: the code is copied, not the result shared.

**Fix:** bind once with `let` → `(let ((x1 x)) (if x1 x1 y))`.

### Pitfall 2: variable capture → hygiene
`(or2 false x1)` looks like it clashes with the macro's `x1`. Racket macros are **hygienic**: lexical scope holds in expansions, macro-introduced names are renamed internally. C macros are not hygienic.

### `syntax-rules`
- Several pattern → template clauses, like pattern matching in Haskell.
- `...` = zero or more repetitions.
- Macros can be **recursive**: `(or x y ...)` → `(or x (or y ...))`.
- **Literal keywords**: `(syntax-rules (do) ...)` — `doo` gives *bad syntax*.
- **Broken `while`**: a macro that expands into itself never terminates, because expansion happens at compile time and the condition is only checked at run time. Recursion must happen at run time (named `let loop`).

### Memoization with `define-memo`
Language extension in practice: a `define` that inserts a hash table of argument → result. Naive `fib 20` = 21891 calls; memoized = 21, then 0 on a repeated call.

### Procedural macros
Writing the transformation in plain Racket (`make-or` with quasi-quoting) runs into:
1. **Phases** — expansion and execution are separate. Use `define-for-syntax` and `(require (for-syntax ...))`.
2. **Syntax objects** — a macro receives S-expression + lexical scope + source location. Convert with `syntax->datum` / `datum->syntax`; write literals with `#'`.
3. **Lost hygiene** — fix by hand with `string->uninterned-symbol`.

### `syntax-case` and breaking hygiene on purpose
- `syntax-case` = patterns + arbitrary code → e.g. error checking with `raise-syntax-error`.
- Deliberate capture: the `for` macro exposes `it` via `datum->syntax` with the user's lexical context.

### Forms at a glance
| Form | Purpose |
|---|---|
| `define-syntax-rule` | One pattern, one template |
| `define-syntax` | Transformer: syntax → syntax |
| `syntax-rules` | Transformer from patterns + templates |
| `syntax-case` | Patterns + arbitrary code |
| `define-for-syntax` | Helper function used during expansion |

> **Don't use macros where functions will do.**

## Exercises — why the solutions look the way they do

See [`exercises.rkt`](exercises.rkt).

**Problem 1 — expanding `define-memo` by hand.** The point is that a macro is just template substitution.
- `(begin body ...)` because `fib`'s body has two expressions.
- The hash table lives *outside* the `lambda` → created once, shared by all calls (closure).
- Recursive calls hit the memoized `fib` → exponential becomes linear.
- `(list x)` as key comes from `(list args ...)` — works for any arity.
- Only `define-memo` is expanded; `expand` would also rewrite `let`/`cond`/`case`.
- ⚠️ The file is a module (`#lang racket`) and never defines `counter`, so it likely fails with *unbound identifier*. Add `(define counter 0)`.

**Problem 2 — `squaresum`.** Slide-7 `or2` in miniature.
- `let` ensures each argument is evaluated once.
- "Multiply, don't use `sqr`" forces the duplication problem to appear.
- `x*`/`y*` instead of `x`/`y`: pattern variables are substituted everywhere, including binding positions.
- A plain function would do the same — which is exactly the "don't use macros where functions will do" point.
- ⚠️ The exercise asks for `squaresum`; the file names it `sumsquares`.

## Questions for the seminar
- In practice, when is a procedural macro (`define-syntax` + `define-for-syntax`) worth it over `syntax-rules`?
