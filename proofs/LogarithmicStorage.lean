/-
  LogarithmicStorage: Formal Verification in Lean 4 — CORE ONLY, no Mathlib.

  Proving correctness and bounds for logarithmic value compression
  used in MegaDog and generalizable to any exponential-growth domain.

  SPDX-License-Identifier: MPL-2.0

  ## PROOF-POLICY §2 compliance (issue #83)

  This file has no `import Mathlib …` and the lakefile has no
  `require mathlib`. §2 forbids the Mathlib *dependency* ("a proof that needs
  a large external library to compile is a dependency, not a proof the estate
  owns"), while allowing *necessary axioms*: "An axiom's justification may
  cite a formalisation in Mathlib or elsewhere as the canonical statement of
  that axiom. The axiom must not enter the proof by importing that library."

  The real numbers and the exp/log/floor facts the proof needs are therefore
  declared below as `axiom`s under disposition (c) NECESSARY AXIOM of
  TRUSTED-BASE-REDUCTION-POLICY. Each axiom's comment cites its canonical
  Mathlib4 statement (mathlib4 @ v4.16.0, rev
  a6276f4c6097675b1cf5ebd49b1146b735f38c02 — the pin this file replaced).
  The theorems are still kernel-checked by Lean; `#print axioms` (see
  AxiomAudit.lean, run in CI) lists exactly this axiom set, so the status is
  PROVEN-WITH-AXIOMS (PROOF-POLICY §5), recorded in docs/PROOF-STATUS.adoc.
-/

/-! ## Axiomatised foundations (disposition (c); canonical statements in Mathlib4) -/

/-- The real numbers. Canonical: `Mathlib.Data.Real.Basic` (`Real`). -/
axiom Real : Type
notation "ℝ" => Real
notation "ℤ" => Int
notation "ℕ" => Nat

universe u
/-- Absolute value. Canonical: Mathlib `Abs` (`Algebra.Order.Absolute`). -/
class Abs (α : Type u) where
  abs : α → α
notation "|" a "|" => Abs.abs a

axiom rOfNat : Nat → Real
noncomputable instance (n : Nat) : OfNat Real n := ⟨rOfNat n⟩
noncomputable instance : NatCast Real := ⟨rOfNat⟩
axiom rIntCast : Int → Real
noncomputable instance : IntCast Real := ⟨rIntCast⟩

axiom rAdd : Real → Real → Real
noncomputable instance : Add Real := ⟨rAdd⟩
axiom rMul : Real → Real → Real
noncomputable instance : Mul Real := ⟨rMul⟩
axiom rDiv : Real → Real → Real
noncomputable instance : Div Real := ⟨rDiv⟩
axiom rNeg : Real → Real
noncomputable instance : Neg Real := ⟨rNeg⟩
noncomputable instance : Sub Real := ⟨fun a b => rAdd a (rNeg b)⟩
axiom rAbs : Real → Real
noncomputable instance : Abs Real := ⟨rAbs⟩
axiom rPow : Real → Nat → Real
noncomputable instance : Pow Real Nat := ⟨rPow⟩
axiom rLE : Real → Real → Prop
noncomputable instance : LE Real := ⟨rLE⟩
instance : LT Real := ⟨fun a b => rLE a b ∧ ¬ rLE b a⟩

/-! ### Order (canonical: Mathlib `Mathlib.Order.*` / `Algebra.Order.*`) -/

axiom le_refl (a : Real) : a ≤ a                          -- Mathlib `le_refl`
axiom le_trans : ∀ {a b c : Real}, a ≤ b → b ≤ c → a ≤ c  -- Mathlib `le_trans`
axiom le_antisymm : ∀ {a b : Real}, a ≤ b → b ≤ a → a = b
axiom le_total (a b : Real) : a ≤ b ∨ b ≤ a
axiom add_le_add : ∀ {a b c d : Real}, a ≤ b → c ≤ d → a + c ≤ b + d

theorem le_of_lt {a b : Real} (h : a < b) : a ≤ b := h.1
theorem le_of_eq {a b : Real} (h : a = b) : a ≤ b := h ▸ le_refl a
theorem lt_of_lt_of_le {a b c : Real} (h1 : a < b) (h2 : b ≤ c) : a < c :=
  ⟨le_trans h1.1 h2, fun hca => h1.2 (le_trans h2 hca)⟩
theorem lt_of_le_of_lt {a b c : Real} (h1 : a ≤ b) (h2 : b < c) : a < c :=
  ⟨le_trans h1 h2.1, fun hca => h2.2 (le_trans hca h1)⟩
theorem lt_trans {a b c : Real} (h1 : a < b) (h2 : b < c) : a < c :=
  lt_of_lt_of_le h1 h2.1
theorem ne_of_gt {a b : Real} (h : a > b) : a ≠ b :=
  fun heq => h.2 (heq ▸ le_refl b)

/-! ### Commutative ring (canonical: Mathlib `Algebra.Ring.*`) -/

axiom add_comm : ∀ a b : Real, a + b = b + a
axiom add_assoc : ∀ a b c : Real, a + b + c = a + (b + c)
axiom add_zero : ∀ a : Real, a + 0 = a
axiom zero_add : ∀ a : Real, 0 + a = a
axiom mul_comm : ∀ a b : Real, a * b = b * a
axiom mul_assoc : ∀ a b c : Real, a * b * c = a * (b * c)
axiom mul_one : ∀ a : Real, a * 1 = a
axiom one_mul : ∀ a : Real, 1 * a = a
axiom mul_zero : ∀ a : Real, a * 0 = 0
axiom zero_mul : ∀ a : Real, 0 * a = 0
axiom mul_add : ∀ a b c : Real, a * (b + c) = a * b + a * c
axiom add_mul : ∀ a b c : Real, (a + b) * c = a * c + b * c
axiom mul_sub : ∀ a b c : Real, a * (b - c) = a * b - a * c
axiom add_sub_cancel : ∀ a b : Real, a + b - b = a
axiom sub_add_cancel : ∀ a b : Real, a - b + b = a
axiom sub_sub_cancel : ∀ a b : Real, a - (a - b) = b
axiom sub_add : ∀ a b c : Real, a - b + c = a - (b - c)
axiom two_mul : ∀ a : Real, 2 * a = a + a

/-! ### Ordered-field consequences used by the proofs (canonical: Mathlib `Algebra.Order.*`) -/

axiom mul_pos : ∀ {a b : Real}, 0 < a → 0 < b → 0 < a * b
axiom add_pos : ∀ {a b : Real}, 0 < a → 0 < b → 0 < a + b
axiom sub_pos : ∀ {a b : Real}, a < b → 0 < b - a
axiom sub_nonpos : ∀ {a b : Real}, a ≤ b → a - b ≤ 0
axiom sub_nonneg : ∀ {a b : Real}, a ≤ b → 0 ≤ b - a
axiom le_add_of_nonneg_left : ∀ {a b : Real}, 0 ≤ a → b ≤ a + b
axiom le_add_of_nonneg_right : ∀ {a b : Real}, 0 ≤ b → a ≤ a + b
axiom sub_le_sub_left : ∀ {a b : Real} (c : Real), a ≤ b → c - b ≤ c - a
axiom add_lt_add : ∀ {a b c d : Real}, a < b → c ≤ d → a + c < b + d
axiom mul_le_mul_of_nonneg_left : ∀ {a b c : Real}, a ≤ b → 0 ≤ c → c * a ≤ c * b
axiom mul_le_mul_of_nonneg_right : ∀ {a b c : Real}, a ≤ b → 0 ≤ c → a * c ≤ b * c
axiom mul_le_mul : ∀ {a b c d : Real}, a ≤ b → c ≤ d → 0 ≤ c → 0 ≤ b → a * c ≤ b * d
axiom mul_lt_mul_of_pos_right : ∀ {a b c : Real}, a < b → 0 < c → a * c < b * c

/-! ### Division (canonical: Mathlib `Algebra.Field.*` / `Algebra.Order.Field.*`) -/

axiom add_div : ∀ a b c : Real, (a + b) / c = a / c + b / c
axiom sub_div : ∀ a b c : Real, (a - b) / c = a / c - b / c
axiom div_pow : ∀ (a b : Real) (n : Nat), (a / b) ^ n = a ^ n / b ^ n
axiom mul_div_cancel_left₀ : ∀ {a b : Real}, a ≠ 0 → a * b / a = b
axiom mul_div_cancel_right₀ : ∀ {a b : Real}, b ≠ 0 → a * b / b = a
axiom div_le_iff₀ : ∀ {a b c : Real}, 0 < c → (a / c ≤ b ↔ a ≤ b * c)
axiom div_lt_div_of_pos_right : ∀ {a b c : Real}, a < b → 0 < c → a / c < b / c
axiom div_le_div_of_nonneg_right : ∀ {a b c : Real}, a ≤ b → 0 ≤ c → a / c ≤ b / c
axiom div_pos : ∀ {a b : Real}, 0 < a → 0 < b → 0 < a / b
axiom div_nonneg : ∀ {a b : Real}, 0 ≤ a → 0 ≤ b → 0 ≤ a / b

/-! ### Absolute value (canonical: Mathlib `Algebra.Order.Absolute`) -/

axiom abs_of_nonpos : ∀ {a : Real}, a ≤ 0 → |a| = -a
axiom abs_of_nonneg : ∀ {a : Real}, 0 ≤ a → |a| = a
axiom neg_sub : ∀ a b : Real, -(a - b) = b - a

/-! ### Casts and floor (canonical: Mathlib `Data.Int.Cast.*`, `Data.Real.Floor`) -/

axiom Int.cast_add : ∀ (a b : Int), ((a + b : Int) : Real) = (a : Real) + (b : Real)
axiom Int.cast_ofNat : ∀ (n : Nat), ((n : Int) : Real) = (n : Real)
axiom Int.cast_le : ∀ {a b : Int}, ((a : Real) ≤ (b : Real)) ↔ a ≤ b
namespace Int
/-- Canonical: Mathlib `Int.floor` on `ℝ` (`Data.Real.Floor`). -/
axiom floor : Real → Int
end Int
notation "⌊" a "⌋" => Int.floor a
axiom Int.floor_le : ∀ (a : Real), ((Int.floor a : Int) : Real) ≤ a
axiom Int.sub_one_lt_floor : ∀ (a : Real), a - 1 < ((Int.floor a : Int) : Real)

/-! ### Powers (canonical: Mathlib `Algebra.GroupPower.*`) -/

axiom pow_le_pow_left₀ : ∀ {a b : Real}, 0 ≤ a → a ≤ b → ∀ n : Nat, a ^ n ≤ b ^ n

/-! ### exp and log (canonical: Mathlib `Analysis.SpecialFunctions.*`) -/

namespace Real
axiom exp : Real → Real                                    -- `Real.exp`
axiom log : Real → Real                                    -- `Real.log`
axiom exp_pos : ∀ x : Real, 0 < exp x                      -- `Real.exp_pos`
axiom exp_add : ∀ x y : Real, exp (x + y) = exp x * exp y  -- `Real.exp_add`
axiom exp_le_exp : ∀ {x y : Real}, exp x ≤ exp y ↔ x ≤ y  -- `Real.exp_le_exp`
axiom exp_log : ∀ {x : Real}, 0 < x → exp (log x) = x      -- `Real.exp_log`
axiom log_exp : ∀ x : Real, log (exp x) = x                -- `Real.log_exp`
axiom log_mul : ∀ {x y : Real}, x ≠ 0 → y ≠ 0 → log (x * y) = log x + log y -- `Real.log_mul`
axiom log_lt_log : ∀ {x y : Real}, 0 < x → x < y → log x < log y          -- `Real.log_lt_log`
axiom add_one_le_exp : ∀ x : Real, x + 1 ≤ exp x           -- `Real.add_one_le_exp`
axiom one_sub_le_exp_neg : ∀ x : Real, 1 - x ≤ exp (-x)    -- `Real.one_sub_le_exp_neg`
axiom exp_nat_mul : ∀ (x : Real) (n : Nat), exp ((n : Real) * x) = (exp x) ^ n -- `Real.exp_nat_mul`
end Real

/-! ### Closed numeric facts (canonical: `norm_num` over Mathlib `ℝ`)

The original Mathlib build discharged these with `norm_num`/`linarith`; here
they are stated directly, citing the Mathlib computation they record. -/

axiom num_precision_pos : (0 : ℝ) < 1000000
axiom num_two_pos : (0 : ℝ) < 2
axiom num_one_nonneg : (0 : ℝ) ≤ 1
axiom num_zero_lt_18 : (0 : ℝ) < 18
axiom num_one_lt_18 : (1 : ℝ) < 18
axiom num_8_3_nonneg : (0 : ℝ) ≤ (8 : ℝ) / 3
axiom num_693147_nonneg : (0 : ℝ) ≤ 693147 / 1000000
axiom num_8pow18_div_3pow18_gt : 18 * 1000000 < (8 : ℝ) ^ 18 / (3 : ℝ) ^ 18
/-- `Real.sum_le_exp_of_nonneg` at x = 1, n = 4, computed by `norm_num`:
1 + 1 + 1/2 + 1/6 = 8/3 ≤ exp 1. -/
axiom num_exp_one_ge_8_3 : (8 : ℝ) / 3 ≤ Real.exp 1
/-- `Real.exp_bound` at x = 693147/1000000, n = 8, computed by `norm_num`. -/
axiom num_exp_693147_le_two : Real.exp (693147 / 1000000 : ℝ) ≤ 2

namespace LogarithmicStorage

/-- Precision factor for fixed-point representation -/
noncomputable def PRECISION : ℝ := 1000000

/-- LogValue represents a value stored as ln(x) * PRECISION -/
structure LogValue where
  raw : ℤ
  deriving Repr, DecidableEq

/-- Convert actual value to log representation -/
noncomputable def toLog (x : ℝ) (_h : x > 0) : LogValue :=
  ⟨Int.floor (Real.log x * PRECISION)⟩

/-- Convert log representation back to actual value -/
noncomputable def fromLog (lv : LogValue) : ℝ :=
  Real.exp (lv.raw / PRECISION)

/-- Addition in log space is multiplication: ln(a) + ln(b) = ln(a * b) -/
theorem log_add_is_multiply (a b : ℝ) (ha : a > 0) (hb : b > 0) :
    Real.log a + Real.log b = Real.log (a * b) :=
  (Real.log_mul (ne_of_gt ha) (ne_of_gt hb)).symm

/-- Multiply two values (add in log space) - EXACT -/
def mul (a b : LogValue) : LogValue :=
  ⟨a.raw + b.raw⟩

/-- Divide two values (subtract in log space) - EXACT -/
def div (a b : LogValue) : LogValue :=
  ⟨a.raw - b.raw⟩

/-- Power operation (multiply in log space) - EXACT -/
def pow (base : LogValue) (e : ℤ) : LogValue :=
  ⟨base.raw * e⟩

/-- Root operation (divide in log space) - EXACT -/
def root (base : LogValue) (n : ℕ) (_hn : n > 0) : LogValue :=
  ⟨base.raw / n⟩

/-- Add two values (requires approximation).
    ln(a + b) ≈ max(ln(a), ln(b)) + ln(2) when a ≈ b
    ln(a + b) ≈ max(ln(a), ln(b)) when one dominates -/
def add (a b : LogValue) : LogValue :=
  let diff := (a.raw - b.raw).natAbs
  if diff > 10 * 1000000 then
    ⟨max a.raw b.raw⟩
  else
    ⟨max a.raw b.raw + 693147⟩

/-- Multiplication in log space is exact via exp_add -/
theorem mul_exact (a b : LogValue) :
    fromLog (mul a b) = fromLog a * fromLog b := by
  show Real.exp (((a.raw + b.raw : ℤ) : ℝ) / PRECISION) =
       Real.exp ((a.raw : ℝ) / PRECISION) * Real.exp ((b.raw : ℝ) / PRECISION)
  rw [Int.cast_add, add_div, ← Real.exp_add]

/-!
## Helper lemmas for roundtrip error bound

The roundtrip proof relies on two key bounds:
1. `fromLog (toLog x) ≤ x` (floor rounds down)
2. `x * exp(-1/P) ≤ fromLog (toLog x)` (floor rounds down by at most 1)

Combined with `1 - exp(-t) ≤ t` (axiom `Real.one_sub_le_exp_neg`), these give
a relative error bound of `1/PRECISION`.
-/

/-- Upper bound: converting to LogValue and back never exceeds the original.
    Follows from `⌊y⌋ ≤ y` and monotonicity of exp. -/
theorem fromLog_toLog_le (x : ℝ) (hx : x > 0) :
    fromLog (toLog x hx) ≤ x := by
  show Real.exp (((Int.floor (Real.log x * PRECISION) : ℤ) : ℝ) / PRECISION) ≤ x
  have hP : (0 : ℝ) < PRECISION := num_precision_pos
  have h1 : ((Int.floor (Real.log x * PRECISION) : ℤ) : ℝ) ≤ Real.log x * PRECISION :=
    Int.floor_le _
  have h2 : ((Int.floor (Real.log x * PRECISION) : ℤ) : ℝ) / PRECISION ≤ Real.log x := by
    rw [div_le_iff₀ hP]
    exact h1
  calc Real.exp (((Int.floor (Real.log x * PRECISION) : ℤ) : ℝ) / PRECISION)
      ≤ Real.exp (Real.log x) := Real.exp_le_exp.mpr h2
    _ = x := Real.exp_log hx

/-- Lower bound: the roundtrip value is at least `x * exp(-1/P)`.
    Follows from `⌊y⌋ > y - 1` (axiom `Int.sub_one_lt_floor`). -/
theorem fromLog_toLog_lower (x : ℝ) (hx : x > 0) :
    x * Real.exp (-(1 / PRECISION)) ≤ fromLog (toLog x hx) := by
  show x * Real.exp (-(1 / PRECISION)) ≤
      Real.exp (((Int.floor (Real.log x * PRECISION) : ℤ) : ℝ) / PRECISION)
  calc x * Real.exp (-(1 / PRECISION))
      = Real.exp (Real.log x) * Real.exp (-(1 / PRECISION)) := by rw [Real.exp_log hx]
    _ = Real.exp (Real.log x + -(1 / PRECISION)) := by rw [Real.exp_add]
    _ ≤ Real.exp (((Int.floor (Real.log x * PRECISION) : ℤ) : ℝ) / PRECISION) := by
        rw [Real.exp_le_exp]
        have hsub : Real.log x * PRECISION - 1 < ((Int.floor (Real.log x * PRECISION) : ℤ) : ℝ) :=
          Int.sub_one_lt_floor _
        have hdiv : (Real.log x * PRECISION - 1) / PRECISION <
            ((Int.floor (Real.log x * PRECISION) : ℤ) : ℝ) / PRECISION :=
          div_lt_div_of_pos_right hsub num_precision_pos
        have key : (Real.log x * PRECISION - 1) / PRECISION = Real.log x - 1 / PRECISION := by
          have hPne : PRECISION ≠ 0 := ne_of_gt num_precision_pos
          rw [sub_div, mul_div_cancel_right₀ hPne]
        rw [key] at hdiv
        exact le_of_lt hdiv

/-- Roundtrip error is bounded by 1/PRECISION.
    For any positive real x, converting to LogValue and back introduces
    at most 1/PRECISION relative error. -/
theorem roundtrip_error_bounded (x : ℝ) (hx : x > 0) :
    |fromLog (toLog x hx) - x| / x ≤ 1 / PRECISION := by
  have h_le : fromLog (toLog x hx) ≤ x := fromLog_toLog_le x hx
  have h_sub_nonpos : fromLog (toLog x hx) - x ≤ 0 := sub_nonpos h_le
  rw [abs_of_nonpos h_sub_nonpos, neg_sub]
  have h_lower : x * Real.exp (-(1 / PRECISION)) ≤ fromLog (toLog x hx) :=
    fromLog_toLog_lower x hx
  have h1 : x - fromLog (toLog x hx) ≤ x * (1 - Real.exp (-(1 / PRECISION))) := by
    calc x - fromLog (toLog x hx) ≤ x - x * Real.exp (-(1 / PRECISION)) :=
          sub_le_sub_left x h_lower
      _ = x * (1 - Real.exp (-(1 / PRECISION))) := by rw [mul_sub, mul_one]
  have h_exp_bound : 1 - (1 / PRECISION) ≤ Real.exp (-(1 / PRECISION)) :=
    Real.one_sub_le_exp_neg _
  have h2 : 1 - Real.exp (-(1 / PRECISION)) ≤ 1 / PRECISION :=
    le_trans (sub_le_sub_left 1 h_exp_bound) (le_of_eq (sub_sub_cancel 1 (1 / PRECISION)))
  have h3 : x * (1 - Real.exp (-(1 / PRECISION))) ≤ x * (1 / PRECISION) :=
    mul_le_mul_of_nonneg_left h2 (le_of_lt hx)
  have h4 : x - fromLog (toLog x hx) ≤ x * (1 / PRECISION) := le_trans h1 h3
  calc (x - fromLog (toLog x hx)) / x
      ≤ (x * (1 / PRECISION)) / x :=
        div_le_div_of_nonneg_right h4 (le_of_lt hx)
    _ = 1 / PRECISION := mul_div_cancel_left₀ (ne_of_gt hx)

/-!
## Storage savings proof

We show that for n > exp(18), logarithmic storage uses fewer bits than
direct storage. The proof chain:
1. exp(1) ≥ 8/3 (axiom `num_exp_one_ge_8_3`, from the 4-term Taylor series)
2. exp(18) = exp(1)^18 ≥ (8/3)^18 > 18 × 10^6  (axiom `num_8pow18_div_3pow18_gt`)
3. For t ≥ 18: exp(t) ≥ exp(18)·exp(t-18) ≥ exp(18)·(1+(t-18)) > t × 10^6
4. Therefore n > log(n) × P, so log(log(n)×P) < log(n).
-/

/-- exp(18) = exp(1)^18 by the homomorphism property of exp. -/
theorem exp_18_eq : Real.exp 18 = (Real.exp 1) ^ 18 := by
  rw [← mul_one (18 : ℝ)]
  exact Real.exp_nat_mul 1 18

/-- exp(18) > 18 × 10^6, combining the Taylor lower bound with the recorded
    numeric fact `(8/3)^18 > 18 × 10^6`. -/
theorem exp_18_gt : Real.exp 18 > 18 * PRECISION := by
  rw [exp_18_eq]
  show 18 * 1000000 < (Real.exp 1) ^ 18
  have h3 : ((8 : ℝ) / 3) ^ 18 ≤ (Real.exp 1) ^ 18 :=
    pow_le_pow_left₀ num_8_3_nonneg num_exp_one_ge_8_3 18
  have heq : ((8 : ℝ) / 3) ^ 18 = (8 : ℝ) ^ 18 / (3 : ℝ) ^ 18 := div_pow _ _ _
  rw [heq] at h3
  exact lt_of_lt_of_le num_8pow18_div_3pow18_gt h3

/-- For t ≥ 18, exp(t) > t × PRECISION.
    Write t = 18 + s where s ≥ 0. Then:
    exp(t) = exp(18)·exp(s) ≥ exp(18)·(1+s) = exp(18) + exp(18)·s
           > 18·P + P·s = (18+s)·P = t·P. -/
theorem exp_gt_mul_precision (t : ℝ) (ht : t ≥ 18) :
    Real.exp t > t * PRECISION := by
  have hs : 0 ≤ t - 18 := sub_nonneg ht
  have h_exp_s : 1 + (t - 18) ≤ Real.exp (t - 18) := by
    have h := Real.add_one_le_exp (t - 18)
    rwa [add_comm] at h
  have h18 := exp_18_gt
  have h18_ge_P : Real.exp 18 > PRECISION := by
    have hlt : (1 : ℝ) * PRECISION < 18 * PRECISION :=
      mul_lt_mul_of_pos_right num_one_lt_18 num_precision_pos
    rw [one_mul] at hlt
    exact lt_trans hlt h18
  have hexp : Real.exp t = Real.exp 18 * Real.exp (t - 18) := by
    rw [← Real.exp_add]
    congr 1
    rw [add_comm]
    exact (sub_add_cancel t 18).symm
  rw [hexp]
  have h2 : t * PRECISION < Real.exp 18 * (1 + (t - 18)) := by
    calc t * PRECISION = ((t - 18) + 18) * PRECISION := by rw [sub_add_cancel]
      _ = (t - 18) * PRECISION + 18 * PRECISION := by rw [add_mul]
      _ = 18 * PRECISION + (t - 18) * PRECISION := by rw [add_comm]
      _ < Real.exp 18 + Real.exp 18 * (t - 18) :=
          add_lt_add h18 (by
            rw [mul_comm (t - 18) PRECISION]
            exact mul_le_mul_of_nonneg_right (le_of_lt h18_ge_P) hs)
      _ = Real.exp 18 * (1 + (t - 18)) := by rw [mul_add, mul_one]
  have h1 : Real.exp 18 * (1 + (t - 18)) ≤ Real.exp 18 * Real.exp (t - 18) :=
    mul_le_mul_of_nonneg_left h_exp_s (le_of_lt (Real.exp_pos 18))
  exact lt_of_lt_of_le h2 h1

/-- Storage savings at scale: for large n, logarithmic storage uses
    asymptotically fewer bits than direct storage.
    log₂(ln(n) * P) < log₂(n) for n > e^18. -/
noncomputable def STORAGE_SAVINGS_THRESHOLD : ℝ := Real.exp 18

theorem storage_savings (n : ℕ) (_hn : n > 1)
    (hn_large : (n : ℝ) > STORAGE_SAVINGS_THRESHOLD) :
    ∃ (savings : ℝ), savings > 0 ∧
    Real.log (Real.log n * PRECISION) < Real.log n - savings := by
  have hP : (0 : ℝ) < PRECISION := num_precision_pos
  have hn_pos : (n : ℝ) > 0 := lt_trans (Real.exp_pos 18) hn_large
  have h_log_n : Real.log n > 18 := by
    have h := Real.log_lt_log (Real.exp_pos 18) hn_large
    rwa [Real.log_exp] at h
  have h_log_pos : Real.log n > 0 := lt_trans num_zero_lt_18 h_log_n
  have h_prod_pos : Real.log n * PRECISION > 0 := mul_pos h_log_pos hP
  have h_n_gt : (n : ℝ) > Real.log n * PRECISION := by
    have h1 := exp_gt_mul_precision (Real.log n) (le_of_lt h_log_n)
    rwa [Real.exp_log hn_pos] at h1
  have h_key : Real.log (Real.log n * PRECISION) < Real.log n :=
    Real.log_lt_log h_prod_pos h_n_gt
  have hd : 0 < Real.log n - Real.log (Real.log n * PRECISION) := sub_pos h_key
  refine ⟨(Real.log n - Real.log (Real.log n * PRECISION)) / 2, div_pos hd num_two_pos, ?_⟩
  -- goal: L < m - (m - L)/2, where L = log (log n * P), m = log n
  -- m - (m - L)/2 = (m + L)/2, and L < (m + L)/2 because L < m
  have h_eq : Real.log n - (Real.log n - Real.log (Real.log n * PRECISION)) / 2 =
      (Real.log n + Real.log (Real.log n * PRECISION)) / 2 := by
    have h2m : (2 * Real.log n) / 2 = Real.log n := mul_div_cancel_left₀ (ne_of_gt num_two_pos)
    calc Real.log n - (Real.log n - Real.log (Real.log n * PRECISION)) / 2
        = (2 * Real.log n) / 2 - (Real.log n - Real.log (Real.log n * PRECISION)) / 2 := by rw [h2m]
      _ = ((2 * Real.log n) - (Real.log n - Real.log (Real.log n * PRECISION))) / 2 := by rw [← sub_div]
      _ = ((Real.log n + Real.log n) - (Real.log n - Real.log (Real.log n * PRECISION))) / 2 := by
          rw [two_mul]
      _ = ((Real.log n + Real.log n) - Real.log n + Real.log (Real.log n * PRECISION)) / 2 := by
          rw [← sub_add]
      _ = (Real.log n + Real.log (Real.log n * PRECISION)) / 2 := by rw [add_sub_cancel]
  have hL : Real.log (Real.log n * PRECISION) <
      (Real.log n + Real.log (Real.log n * PRECISION)) / 2 := by
    have h2L : 2 * Real.log (Real.log n * PRECISION) <
        Real.log n + Real.log (Real.log n * PRECISION) := by
      rw [two_mul]
      exact add_lt_add h_key (le_refl _)
    have hdiv := div_lt_div_of_pos_right h2L num_two_pos
    rwa [mul_div_cancel_left₀ (ne_of_gt num_two_pos)] at hdiv
  rw [h_eq]
  exact hL

/-!
## Addition approximation error bound

The `add` function approximates `ln(a + b)` using either:
- `max(ln(a), ln(b))` when one value dominates (diff > 10P), or
- `max(ln(a), ln(b)) + 693147` when values are similar (693147 ≈ ln(2)×P).

We prove the result is always within a factor of 2 of the true sum.
-/

/-- exp(max(a,b)/P) ≤ exp(a/P) + exp(b/P), since the max equals one of the
    terms and the other term is positive. -/
theorem exp_max_le_sum (a b : ℤ) :
    Real.exp ((↑(max a b) : ℝ) / PRECISION) ≤
    Real.exp ((a : ℝ) / PRECISION) + Real.exp ((b : ℝ) / PRECISION) := by
  by_cases hab : a ≤ b
  · have hmax : max a b = b := by
      show (if a ≤ b then b else a) = b
      rw [if_pos hab]
    rw [hmax]
    exact le_add_of_nonneg_left (le_of_lt (Real.exp_pos ((a : ℝ) / PRECISION)))
  · have hmax : max a b = a := by
      show (if a ≤ b then b else a) = a
      rw [if_neg hab]
    rw [hmax]
    exact le_add_of_nonneg_right (le_of_lt (Real.exp_pos ((b : ℝ) / PRECISION)))

/-- exp(max(a,b)/P) ≥ (exp(a/P) + exp(b/P))/2, since the max is at least
    as large as each term, hence at least the average. -/
theorem exp_max_ge_half_sum (a b : ℤ) :
    Real.exp ((↑(max a b) : ℝ) / PRECISION) ≥
    (Real.exp ((a : ℝ) / PRECISION) + Real.exp ((b : ℝ) / PRECISION)) / 2 := by
  by_cases hab : a ≤ b
  · have hmax : max a b = b := by
      show (if a ≤ b then b else a) = b
      rw [if_pos hab]
    rw [hmax]
    have h1 : Real.exp ((a : ℝ) / PRECISION) ≤ Real.exp ((b : ℝ) / PRECISION) := by
      rw [Real.exp_le_exp]
      exact div_le_div_of_nonneg_right (Int.cast_le.mpr hab) (le_of_lt num_precision_pos)
    show (Real.exp ((a : ℝ) / PRECISION) + Real.exp ((b : ℝ) / PRECISION)) / 2 ≤
        Real.exp ((b : ℝ) / PRECISION)
    rw [div_le_iff₀ num_two_pos, mul_comm, two_mul]
    exact add_le_add h1 (le_refl _)
  · have hba : b ≤ a := by omega
    have hmax : max a b = a := by
      show (if a ≤ b then b else a) = a
      rw [if_neg hab]
    rw [hmax]
    have h1 : Real.exp ((b : ℝ) / PRECISION) ≤ Real.exp ((a : ℝ) / PRECISION) := by
      rw [Real.exp_le_exp]
      exact div_le_div_of_nonneg_right (Int.cast_le.mpr hba) (le_of_lt num_precision_pos)
    show (Real.exp ((a : ℝ) / PRECISION) + Real.exp ((b : ℝ) / PRECISION)) / 2 ≤
        Real.exp ((a : ℝ) / PRECISION)
    rw [div_le_iff₀ num_two_pos, mul_comm, two_mul]
    exact add_le_add (le_refl _) h1

/-- Add approximation error is bounded by factor of 2.
    computed ≤ 2 * actual ∧ computed ≥ actual / 2. -/
theorem add_error_bounded (a b : LogValue) :
    let result := add a b
    let actual := fromLog a + fromLog b
    let computed := fromLog result
    computed ≤ 2 * actual ∧ computed ≥ actual / 2 := by
  show fromLog (if (a.raw - b.raw).natAbs > 10 * 1000000
      then (⟨max a.raw b.raw⟩ : LogValue)
      else ⟨max a.raw b.raw + 693147⟩) ≤ 2 * (fromLog a + fromLog b) ∧
       fromLog (if (a.raw - b.raw).natAbs > 10 * 1000000
      then (⟨max a.raw b.raw⟩ : LogValue)
      else ⟨max a.raw b.raw + 693147⟩) ≥ (fromLog a + fromLog b) / 2
  split
  · -- Case 1: diff > 10*P, result = ⟨max a.raw b.raw⟩
    have hshow : fromLog (⟨max a.raw b.raw⟩ : LogValue) =
        Real.exp ((↑(max a.raw b.raw) : ℝ) / PRECISION) := rfl
    constructor
    · rw [hshow]
      have h := exp_max_le_sum a.raw b.raw
      have hsum : 0 ≤ Real.exp ((a.raw : ℝ) / PRECISION) + Real.exp ((b.raw : ℝ) / PRECISION) :=
        le_of_lt (add_pos (Real.exp_pos _) (Real.exp_pos _))
      exact le_trans h (le_trans (le_add_of_nonneg_left hsum)
        (le_of_eq (two_mul _).symm))
    · rw [hshow]
      exact exp_max_ge_half_sum a.raw b.raw
  · -- Case 2: diff ≤ 10*P, result = ⟨max a.raw b.raw + 693147⟩
    have hshow : fromLog (⟨max a.raw b.raw + 693147⟩ : LogValue) =
        Real.exp (((max a.raw b.raw + 693147 : ℤ) : ℝ) / PRECISION) := rfl
    have hP_eq : (693147 : ℝ) / PRECISION = 693147 / 1000000 := rfl
    have h_split : ((max a.raw b.raw + 693147 : ℤ) : ℝ) / PRECISION =
        ((max a.raw b.raw : ℤ) : ℝ) / PRECISION + 693147 / PRECISION := by
      have hcast : ((693147 : ℤ) : ℝ) = (693147 : ℝ) := Int.cast_ofNat 693147
      rw [Int.cast_add, add_div, hcast]
    have hsum : 0 ≤ Real.exp ((a.raw : ℝ) / PRECISION) + Real.exp ((b.raw : ℝ) / PRECISION) :=
      le_of_lt (add_pos (Real.exp_pos _) (Real.exp_pos _))
    constructor
    · rw [hshow, h_split, Real.exp_add]
      have h1 := exp_max_le_sum a.raw b.raw
      have h2 : Real.exp (693147 / PRECISION) ≤ 2 := by rw [hP_eq]; exact num_exp_693147_le_two
      have hprod : Real.exp ((↑(max a.raw b.raw) : ℝ) / PRECISION) * Real.exp (693147 / PRECISION) ≤
          (Real.exp ((a.raw : ℝ) / PRECISION) + Real.exp ((b.raw : ℝ) / PRECISION)) * 2 :=
        mul_le_mul h1 h2 (le_of_lt (Real.exp_pos _)) hsum
      exact le_trans hprod (le_of_eq (mul_comm _ _))
    · rw [hshow, h_split, Real.exp_add]
      have h1 := exp_max_ge_half_sum a.raw b.raw
      have h3 : (1 : ℝ) ≤ Real.exp (693147 / PRECISION) := by
        rw [hP_eq]
        have h := Real.add_one_le_exp (693147 / 1000000 : ℝ)
        rw [add_comm] at h
        exact le_trans (le_add_of_nonneg_right num_693147_nonneg) h
      have hsum2 : 0 ≤ (Real.exp ((a.raw : ℝ) / PRECISION) + Real.exp ((b.raw : ℝ) / PRECISION)) / 2 :=
        div_nonneg hsum (le_of_lt num_two_pos)
      have hprod : ((Real.exp ((a.raw : ℝ) / PRECISION) + Real.exp ((b.raw : ℝ) / PRECISION)) / 2) * 1 ≤
          Real.exp ((↑(max a.raw b.raw) : ℝ) / PRECISION) * Real.exp (693147 / PRECISION) :=
        mul_le_mul h1 h3 num_one_nonneg (le_of_lt (Real.exp_pos _))
      rwa [mul_one] at hprod

/-- Gas cost savings ratio for batched operations -/
def gas_savings_ratio : ℕ := 500000 / 8000

end LogarithmicStorage
