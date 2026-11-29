-- SPDX-License-Identifier: MPL-2.0
import Lake
open Lake DSL

package megadogProofs where
  leanOptions := #[
    ⟨`autoImplicit, false⟩
  ]

@[default_target]
lean_lib LogarithmicStorage where
  srcDir := "."

-- No `require mathlib`: PROOF-POLICY §2 forbids the Mathlib dependency in the
-- estate. The analysis facts the proof needs are declared as disposition-(c)
-- axioms in LogarithmicStorage.lean, each citing its Mathlib4 canonical
-- statement (see the header there). Issue #83.
