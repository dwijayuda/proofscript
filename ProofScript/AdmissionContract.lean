import ProofScript.Theory.Core
namespace ProofScript.Admission
open ProofScript.Core

-- Explicit input domain, independent of extraction and no admission premises.
def Args : List Ty → Type
  | [] => Unit
  | t::ts => Val t × Args ts

def encode (ts : List Ty) : Args ts → Env ts :=
  match ts with
  | [] => fun _ => .nil
  | _::rest => fun p => .cons p.1 (encode rest p.2)

def decode : {ts : List Ty} → Env ts → Args ts
  | [], .nil => ()
  | _::_, .cons v rest => (v,decode rest)

theorem encode_decode (env : Env ts) : encode ts (decode env) = env := by
  induction env with
  | nil => rfl
  | cons v rest ih =>
    change Env.cons v (encode _ (decode rest)) = Env.cons v rest
    rw [ih]

theorem decode_encode (ts : List Ty) (p : Args ts) : decode (encode ts p) = p := by
  induction ts with
  | nil => cases p; rfl
  | cons t rest ih =>
    cases p with
    | mk a b =>
      change (a, decode (encode rest b)) = (a,b)
      rw [ih]

def defaultArgs : (ts : List Ty) → Args ts
  | [] => ()
  | .bool::ts => (false,defaultArgs ts)
  | .word::ts => (0,defaultArgs ts)
  | .unit::ts => ((),defaultArgs ts)

theorem args_inhabited (ts : List Ty) : Nonempty (Args ts) := ⟨defaultArgs ts⟩

theorem encoding_surjective (ts : List Ty) (env : Env ts) :
    ∃ p : Args ts, encode ts p = env := ⟨decode env,encode_decode env⟩

end ProofScript.Admission
