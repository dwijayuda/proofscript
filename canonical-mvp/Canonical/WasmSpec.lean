import Canonical.Framing
import Canonical.Extract

namespace Canonical.WasmSpec

abbrev Word := BitVec 32

-- Big-step semantics for the emitted scalar instruction fragment.
-- Inputs are Wasm bit patterns. The rules model local.get, i32.const,
-- i32.add, i32.mul, i32.eq, i32.lt_u and result-i32 if/else.
-- This relation is independent of the executable interpreter Canonical.run.
inductive Executes (x y : Word) : List Instr → List Word → List Word → Prop where
  | done : Executes x y [] stack stack
  | localX : Executes x y tail (x :: stack) out → Executes x y (.x :: tail) stack out
  | localY : Executes x y tail (y :: stack) out → Executes x y (.y :: tail) stack out
  | constant : Executes x y tail (BitVec.ofNat 32 n :: stack) out →
      Executes x y (.lit n :: tail) stack out
  | add : Executes x y tail ((a+b) :: stack) out →
      Executes x y (.add :: tail) (b :: a :: stack) out
  | multiply : Executes x y tail ((a*b) :: stack) out →
      Executes x y (.mul :: tail) (b :: a :: stack) out
  | equal : Executes x y tail (BitVec.ofNat 32 (bit (a == b)) :: stack) out →
      Executes x y (.eq :: tail) (b :: a :: stack) out
  | lessUnsigned :
      Executes x y tail (BitVec.ofNat 32 (bit (a.toNat < b.toNat)) :: stack) out →
      Executes x y (.lt :: tail) (b :: a :: stack) out
  | ifTrue : (condition.toNat != 0) = true →
      Executes x y yes stack (result :: stack) →
      Executes x y tail (result :: stack) out →
      Executes x y (.branch yes no :: tail) (condition :: stack) out
  | ifFalse : (condition.toNat != 0) = false →
      Executes x y no stack (result :: stack) →
      Executes x y tail (result :: stack) out →
      Executes x y (.branch yes no :: tail) (condition :: stack) out

theorem execution_deterministic {x y : Word} {code : List Instr} {stack left right : List Word}
    (hl : Executes x y code stack left) (hr : Executes x y code stack right) : left = right := by
  induction hl generalizing right with
  | done => cases hr; rfl
  | localX h ih | localY h ih | constant h ih | add h ih | multiply h ih |
    equal h ih | lessUnsigned h ih =>
    cases hr
    exact ih (by assumption)
  | ifTrue hcondition hbody htail ib it =>
    cases hr with
    | ifTrue _ hbranch hrest =>
      have he := ib hbranch
      injection he with h
      subst h
      exact it hrest
    | ifFalse hf _ _ => simp [hcondition] at hf
  | ifFalse hcondition hbody htail ib it =>
    cases hr with
    | ifTrue ht _ _ => simp [hcondition] at ht
    | ifFalse _ hbranch hrest =>
      have he := ib hbranch
      injection he with h
      subst h
      exact it hrest

theorem compile_spec (e : Expr) (x y : Word) (tail : List Instr) (stack out : List Word)
    (h : Executes x y tail (rustEval x y e :: stack) out) :
    Executes x y (compile e ++ tail) stack out := by
  induction e generalizing tail stack out with
  | x => exact .localX h
  | y => exact .localY h
  | lit n | bool n => exact .constant h
  | add a b ia ib =>
    simp only [compile, List.append_assoc, List.singleton_append]
    exact ia _ _ _ (ib _ _ _ (.add h))
  | mul a b ia ib =>
    simp only [compile, List.append_assoc, List.singleton_append]
    exact ia _ _ _ (ib _ _ _ (.multiply h))
  | eq a b ia ib =>
    simp only [compile, List.append_assoc, List.singleton_append]
    exact ia _ _ _ (ib _ _ _ (.equal h))
  | lt a b ia ib =>
    simp only [compile, List.append_assoc, List.singleton_append]
    exact ia _ _ _ (ib _ _ _ (.lessUnsigned h))
  | ite c a b ic ia ib =>
    simp only [compile, List.append_assoc, List.singleton_append]
    apply ic
    cases hc : (rustEval x y c).toNat != 0 with
    | false =>
      have arm : Executes x y (compile b) stack (rustEval x y b :: stack) := by
        simpa using ib [] stack _ .done
      apply Executes.ifFalse hc arm
      simpa [rustEval, hc] using h
    | true =>
      have arm : Executes x y (compile a) stack (rustEval x y a :: stack) := by
        simpa using ia [] stack _ .done
      apply Executes.ifTrue hc arm
      simpa [rustEval, hc] using h

def ExecutesBytes (bytes : ByteArray) (x y result : Word) : Prop :=
  ∃ code, decodeModule (bytes.data.toList.map UInt8.toNat) = some code ∧
    Executes x y code [] [result]

theorem compiled_bytes_execute (e : Expr) (x y : Word) (he : validLiterals e)
    (hb : (functionBody e).length < modulus) (hp : (codePayload e).length < modulus) :
    ExecutesBytes (wasmBytes e) x y (rustEval x y e) := by
  refine ⟨compile e, decoded_bytes_roundtrip e he hb hp, ?_⟩
  simpa using compile_spec e x y [] [] [rustEval x y e] .done

theorem compiled_bytes_result (e : Expr) (x y result : Word) (he : validLiterals e)
    (hb : (functionBody e).length < modulus) (hp : (codePayload e).length < modulus)
    (execution : ExecutesBytes (wasmBytes e) x y result) :
    result.toNat = eval x.toNat y.toNat e := by
  obtain ⟨code, hdecode, hrun⟩ := execution
  obtain ⟨expected, hexpected, hspec⟩ := compiled_bytes_execute e x y he hb hp
  rw [hdecode] at hexpected
  cases hexpected
  have h := execution_deterministic hrun hspec
  injection h with hresult
  rw [hresult]
  exact Extract.wordModel_correct e ⟨x⟩ ⟨y⟩

theorem extracted_definition_executes (f : UInt32 → UInt32 → UInt32) (e : Expr)
    (certificate : f = Extract.wordModel e) (x y : UInt32) (he : validLiterals e)
    (hb : (functionBody e).length < modulus) (hp : (codePayload e).length < modulus) :
    ExecutesBytes (wasmBytes e) x.toBitVec y.toBitVec (f x y).toBitVec := by
  rw [certificate]
  exact compiled_bytes_execute e x.toBitVec y.toBitVec he hb hp

theorem extracted_definition_result (f : UInt32 → UInt32 → UInt32) (e : Expr)
    (certificate : f = Extract.wordModel e) (x y : UInt32) (result : Word)
    (he : validLiterals e)
    (hb : (functionBody e).length < modulus) (hp : (codePayload e).length < modulus)
    (execution : ExecutesBytes (wasmBytes e) x.toBitVec y.toBitVec result) :
    result.toNat = (f x y).toNat := by
  rw [compiled_bytes_result e _ _ result he hb hp execution]
  exact (Extract.definition_correct f e certificate x y).symm

end Canonical.WasmSpec
