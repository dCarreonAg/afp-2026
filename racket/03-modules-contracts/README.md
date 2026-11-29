# Racket 3 — Modules and Contracts

## Modules

A module is a whole file (file name = module name) or part of one (submodule). Modules export and import bindings — values, functions, macros — **selectively**, with optional **renaming**.

### Export — `provide`
| Form | Meaning |
|---|---|
| `(all-defined-out)` | Everything defined here |
| `(except-out spec id …)` | `spec` minus some names |
| `(rename-out (old new) …)` | Export under another name |
| `(prefix-out p spec)` | Prefix every exported name |
| `(all-from-out mod)` | Re-export an imported module |

### Import — `require`
How you name the module:
- `racket/list` → Racket library
- `'name` → module declared alongside (e.g. a submodule from its parent)
- `"foo.rkt"` → a file

| Form | Meaning |
|---|---|
| `(only-in spec id …)` | Only these names |
| `(except-in spec id …)` | All but these |
| `(rename-in spec (old new) …)` | Rename on import |
| `(prefix-in p spec)` | Prefix every name |
| `(for-syntax spec)` | Import for the **syntax phase** (see Racket 2) |

Renaming/prefixing only changes the interface — inside the module, names are unchanged. `require` at the REPL can't reload an edited file; use `enter!`.

### Submodules
- `(module name lang def …)` — parent can require child, not vice versa. Not loaded with the parent; required explicitly via `'name` or `(submod "file.rkt" name)`.
- `(module* name lang …)` — **inverted**: child can require parent. With `#f` as language it sees all parent bindings.
- `(module+ name …)` — shortcut for `module*` with `#f`; can be split across the file.
- Submodules load **lazily**, only when required.
- `main` runs automatically when the file is executed as a program (like Python's `if __name__ == "__main__":`).
- Common idiom (not in the slides): `(module+ test ...)` with `rackunit`, run by `raco test`.

### `include`
Pastes a file's text in, like C's `#include` — no interface, no namespace. Contrast with modules.

## Contracts

Pre- and postconditions on **provided** functions, written in `provide` with `contract-out`, checked **at run time**.

- **Precondition** — caller's responsibility.
- **Postcondition** — module's responsibility (given the precondition held).
- Violations assign **blame** to the party that broke the contract.

```racket
(provide (contract-out (fact (-> natural-number/c natural-number/c))))
```

A contract is a **predicate** (`string?`, custom `lambda`) or a **value** (equality). Bigger ones are built with **combinators** — higher-order functions on contracts.

| Contract | Meaning |
|---|---|
| `natural-number/c` | Integer ≥ 0 |
| `any/c` / `none/c` | Accept anything / nothing |
| `(=/c n)`, `(>=/c n)` … | Numeric comparison |
| `(-> arg … result)` | Function |
| `(->* (mand …) (opt …) result)` | Optional args; `#:rest` for rest args |
| `(->i …)` | Dependent: result contract can name arguments |
| `and/c`, `or/c`, `not/c` | Logic |
| `(listof c)` | Proper list of `c` |

### Dependent contracts — `->i`
Full specification of `abs`:
```racket
(->i ((x real?))
     (r (x) (and/c real? (>=/c 0) (or/c (=/c x) (=/c (- 0 x))))))
```

### Stack example
List-based stack (`push` = `cons`, `pop` = `rest`, `top` = `first`).
- Preconditions: `top` and `pop` require `(not/c empty-stack?)`.
- `make-stack` guarantees an empty result.
- Full postcondition for `push` with `->i`: result is non-empty, its top is `e`, popping gives back `s` — an algebraic specification as a contract.

**`eq?` vs `equal?`** in that postcondition:
- `eq?` = identity, O(1). `(rest (cons e s))` *is* `s`, so it holds and also proves nothing was copied.
- `equal?` = structural, O(n) on every push — conflicts with "keep contracts cheap".
- But `eq?` pins down the **representation**, not just behaviour: a correct implementation that rebuilds the stack would fail.

### Concluding remarks
- Run-time cost → keep contracts cheap.
- Module boundaries are the place for contracts; calls **within** a module aren't checked (e.g. `fact`'s recursive calls).
  - ⚠️ The slide says "*inter*-module calls will not check contracts" — probably meant *intra*-module.

## Languages
Macros can extend Racket but not restrict it or change its syntax. Racket supports both for building new languages — that's what `#lang` selects.

## Discussion points
1. **Contracts vs Haskell types** — compile-time and free vs run-time and costly, but contracts express things plain types can't (naturals, non-empty, dependencies).
2. **Why module boundaries** — that's where responsibility (blame) changes hands.
3. **Abstraction leak** — `(define stack? list?)` makes every list a stack; contracts check values, they don't hide representation. A `struct` with unexported accessors would.
4. **`eq?` vs `equal?`** — see above.
5. **Link to Racket 2** — `for-syntax` and phases; the `define-memo` file failing as a module.
