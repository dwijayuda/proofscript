# Backend strategy, compatibility and semantic hazards

Status: restricted Core-to-C11/ES2025/Wasm AST translations and canonical artifact evidence implemented. T0–T6 approved, T7 final review-head CI/approval pending. No general external parser or native execution theorem.

| Target | Intended output | Early value | Main hazards / gates |
|---|---|---|---|
| Lean | .lean source/model/proof companion | proof replay, source debugging | imports, native overrides, metaprograms, exact source/core correspondence |
| C | .c/.h (C11 subset proposal) | embedded/native, ABI, future bootstrap | integer promotions, UB, evaluation order, platform widths, compiler/linker assumptions |
| Rust | .rs, optional Cargo library | safe native integration | debug/release overflow, panic, ownership, ABI |
| JavaScript | .mjs (ES modules) | browser and Node | Number precision, ToInt32, coercion, shifts, host values |
| Python | .py | tooling and prototyping | arbitrary-precision ints, bool subtype, exceptions, dynamic input |
| C++ | .cpp/.hpp (C++17 subset proposal) | existing native projects | C++ promotions, UB, overloads, lifetime, exception ABI |
| PHP | .php (64-bit PHP 8.x proposal) | existing web/WordPress systems | integer size, overflow to float, coercion, namespaces |
| TypeScript | .ts/.d.ts | typed JS clients | type erasure; same runtime semantics as JS |
| WASM | .wasm + optional bindings | sandbox and deployment | imports, traps, memory, runtime assumptions |
| Java/Go/C#/others | later | ecosystem demand | separate semantics, runtime and maintenance costs |

Target language versions above are design candidates; pin and test exact compiler/runtime versions during implementation. A target name alone is not a compatibility claim. C++ can share lowering concepts with C but must be independently checked; TS inherits JS behavior but not automatic host type safety. Prioritize Lean + C + JS/Python as independent semantic families; Rust next or alongside C; PHP and C++ once pilot slice is stable.

## Scalar example
Hypothetical wrap_add(x,y) for admitted U32 inputs. Lean model: (x+y) mod 2^32. Illustrative output forms, not generated or tested:
- C: return (uint32_t)((uint64_t)x + (uint64_t)y); require uint32_t and uint64_t and documented ABI.
- Rust: x.wrapping_add(y).
- C++: static_cast<std::uint32_t>(static_cast<std::uint64_t>(x) + y).
- JS: (x + y) >>> 0 for validated unsigned 32-bit Numbers; sum remains exact below 2^33.
- Python: (x + y) & 0xffffffff for validated ints.
- PHP: ($x + $y) & 0xffffffff on a validated 64-bit integer host.
- Lean: model using Nat/Fin or checked relation to UInt32.

The max value plus one yields zero; ordinary JS/Python/PHP addition does not do this automatically. Full-range U32 multiplication can exceed 2^53-1 (JS Number exact integer limit) and signed 64-bit PHP max. Use Math.imul with unsigned normalization, safe limbs or explicit BigInt/other strategy only after proof and platform tests. Never use a float silently. Reject divide-by-zero and out-of-range shifts consistently or provide explicit defined operations. Different language evaluation orders and negative remainder rules make naive operator mapping unsafe.

## ABI, host boundaries and runtime
Native C exports have explicit layouts, ownership and error conventions; JS/PHP/Python wrappers validate range, types and missing/extra inputs, no truthiness. Specify field order, endianness, encoding, allocation ownership, exceptional behavior, and ABI version when data crosses a boundary. Prefer pure library modules; host code owns database, HTTP, display, OS and side effects. Interop contracts state what host may do and which assumptions it must satisfy. A safe Rust function signature does not guarantee C FFI safety. A PHP scalar type declaration may coerce depending on caller context. Use explicit validation or expose only a trusted internal API with clear preconditions.

Target runtime is optional for scalar pure profile, likely necessary for rich collections/strings/effects. No hidden runtime dependency; inventory and test any helpers and model them as part of translation. Avoid hand-editing generated code; use separate adapters. Check generated code using real compilers/interpreters and independent parsers or AST roundtrip; compile with strict warnings, sanitizers where relevant, debug/release and optimization variation. Tests do not certify semantics.


T5b: [ES2025 restricted semantic model](../ProofScript/Theory/ES2025.lean) implemented and verified at implementation head baec2ed. See [report](T5B-VERIFICATION.md) for exact binary64 integer bounds, >>>0, primitive/value bridges and actual runtime probes. No actual target code generation or source artifact guarantee. T5b subsequently approved; see latest T5c update below.


T5c: [Wasm1 scalar model](../ProofScript/Theory/Wasm1.lean) and [verification](T5C-VERIFICATION.md), implementation 9df99e7d. Word i32 bit pattern, Bool canonical i32 0/1, Unit zero results. Typed stack/local control, arithmetic and representation bridges, actual runtime probes; full binary/text/host fidelity remains unverified. T6 not authorized.


T6: [certified structural AST translations](../ProofScript/Theory/Certified.lean) verified for all approved Core constructors; see [T6 report](T6-VERIFICATION.md). Word, Bool, Unit and canonical inputs decoded to normalized source observations, all modeled runs covered. No verified target printer, binary encoder, real host wrapper or native toolchain theorem. T7 not authorized.


T7: actual canonical .c, .mjs and .wasm artifacts with exact manifest/source/closure binding and independent replay for six named functions. C/JS canonical modeled grammar derivation, explicitly conditional normative external parser correspondence; restricted Wasm binary grammar membership and all modeled source observations proved. See [T7 report](T7-VERIFICATION.md). T8 not authorized.


T8: public profile and assurance labels in SUPPORTED-PROFILE.md supersede aspirational earlier matrix. Closed named source registry, generic modeled AST correctness, conditional external parser, independent narrow Wasm byte interpreter and finite runtime evidence. No native or general parser theorem, no additional targets authorized.
