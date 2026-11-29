-- SPDX-License-Identifier: MPL-2.0
-- Axiom audit for the LogarithmicStorage proofs (issue #83).
-- Run by .github/workflows/lean-build.yml after `lake build`; the output is the
-- receipt evidence recorded in docs/PROOF-STATUS.adoc (PROOF-POLICY §8.4:
-- every counted witness lists its axioms via #print axioms).
import LogarithmicStorage

#print axioms LogarithmicStorage.mul_exact
#print axioms LogarithmicStorage.roundtrip_error_bounded
#print axioms LogarithmicStorage.storage_savings
#print axioms LogarithmicStorage.add_error_bounded
