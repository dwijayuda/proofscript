import ProofScript.ArtifactPipeline
open ProofScript.Core
open ProofScript.Artifact
open ProofScript.ArtifactPipeline

-- The guard is deliberately evaluated without constructing any target AST.
def linear : Nat → Term [] .word
  | 0 => .word 0
  | n+1 => .add (linear n) (.word 1)

def tower : Nat → Term [] .word
  | 0 => .word 1
  | n+1 => .bind (tower n) (.add (.var .here) (.var .here))

def branchTower : Nat → Term [] .word
  | 0 => .word 0
  | n+1 => .add (.branch (.boolean true) (.word 1) (.word 2)) (branchTower n)

def main : IO Unit := do
  unless preflight (linear 100) do throw (IO.userError "linear 100 should fit")
  unless !(preflight (linear 300)) do throw (IO.userError "linear 300 should refuse")
  unless !(preflight (tower 50)) do throw (IO.userError "let tower should refuse before emission")
  unless !(preflight (branchTower 50)) do throw (IO.userError "branch tower should refuse before emission")
  for e in [linear 100, tower 4, branchTower 4] do
    unless preflight e do throw (IO.userError "accepted guard fixture refused")
    for (target, _) in targets do
      let bytes := artifact target e
      unless bytes.length <= 65536 && checkBytes target e bytes do
        throw (IO.userError "accepted resource fixture invalid")
      IO.println s!"I1C_RESOURCE_ACCEPT {targetName target} {repr (cost e [])} {bytes.length}"
  IO.println "I1C_RESOURCE_PASS linear 100; refused linear 300, let tower 50, branch tower 50 before any expansion"
