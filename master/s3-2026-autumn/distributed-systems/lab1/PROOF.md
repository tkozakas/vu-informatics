# Lab 1: why the counter is correct

A hand proof of the properties of the model in [`spec/GCounter.tla`](spec/GCounter.tla) — the argument to give at the blackboard. Section 6 says how the model relates to the Elixir code and what is *not* proven.

## 1. The model

**State.** `counts[n][m]` — what node `n` believes about the number of increments node `m` has made. `total` — the true number of increments performed so far (a ghost variable: it exists only in the model, so that properties can mention the truth).

**Initially** all entries are `0` and `total = 0`.

**Actions** (one step of the system is exactly one of these):

| Action | May happen when | Effect | Code |
|---|---|---|---|
| `Increment(n)` | `total < MaxTotal` | `counts[n][n] := counts[n][n] + 1`, `total := total + 1` | `handle_call({:increment, _})` — bumps own slot only |
| `Gossip(from, to)` | `from ≠ to` | `counts[to][m] := max(counts[to][m], counts[from][m])` for every `m` | `handle_cast({:merge, _})` — `Map.merge` with `max` |

Derived: `Value(n) = Σ_m counts[n][m]` — what `Counter.value()` returns on node `n`.

**Fairness.** Every pair keeps gossiping: `WF(Gossip(from, to))` for all `from ≠ to`. In the code this is the 50 ms timer. No fairness is assumed for increments — clients may stop, and `MaxTotal` bounds them so TLC's state space is finite.

## 2. Assumptions (fault model)

- Messages may be **lost, duplicated, or reordered**. This needs no extra actions in the model: a lost gossip is a `Gossip` step that never happens (the next round resends the full map); a duplicated or reordered gossip is harmless because max-merge is idempotent and commutative — replaying `Gossip(from, to)` with older `counts[from]` values only takes maxima against smaller numbers, changing nothing.
- Each `counts[n][n]` is written by node `n` **only** (single-writer discipline — visible in the code: `handle_call` updates `Node.self()`'s key, `handle_cast` only takes maxima).
- Gossip carries the sender's full map atomically (one `cast` = one merge).
- No Byzantine behaviour: nodes do not lie, messages are not corrupted.
- Processes do **not** crash in the model — see section 6 for what a real restart does.

## 3. What is proven

> **Theorem (safety).** In every state of every execution:
>
> - **S1 `NoOverCount`** — for all nodes `n, m`: `counts[n][m] ≤ counts[m][m]`.
>   *Nobody knows more about m's increments than m itself.*
> - **S2 `NoOverValue`** — for every node `n`: `Value(n) ≤ total`.
>   *A replica can show a stale total, never an inflated one.*

> **Theorem (liveness).** Under the fairness assumption:
>
> - **L1 `Convergence`** — eventually, permanently, all nodes hold the same map (hence the same value): `<>[] ∀ n, m: counts[n] = counts[m]`.
>   *Eventual consistency, stated formally.*

## 4. The safety proof

By induction over the length of the execution. S1 alone is not strong enough to push through the induction together with the type bounds, so we prove a stronger **inductive invariant**:

> **`IInv`** — all of:
> - **(T)** types: every `counts[n][m]` and `total` lie in `0..MaxTotal`;
> - **(N)** = S1: `counts[n][m] ≤ counts[m][m]` for all `n, m`;
> - **(G)** the ghost is honest: `total = Σ_m counts[m][m]` (the diagonal sums to the true total).

(G) is what makes (T) provable: without it, nothing connects an entry's growth to the `total < MaxTotal` guard. This is the standard trick: strengthen until inductive.

### Lemma 1 (base): `Init ⇒ IInv`

All entries and `total` are 0. (T): `0 ∈ 0..MaxTotal`. (N): `0 ≤ 0`. (G): `0 = Σ 0`. ∎

### Lemma 2 (step): `IInv ∧ Next ⇒ IInv′`

Assume `IInv` before the step; primed values are after.

**Case `Increment(n)`.** Only `counts[n][n]` and `total` change, both by `+1`.

- (G′): the diagonal sum grows by exactly 1, and so does `total`. ∎
- (N′): for `m ≠ n` nothing changed. For `m = n`: the right side `counts[n][n]` grew, the left sides `counts[p][n]` (p ≠ n) did not — the inequality only got slacker. For `p = n`: both sides are the same entry. ∎
- (T′): entries are ≥ 0 by (T). Upper bound: `counts[n][n] ≤ Σ_m counts[m][m] = total` (its own summand in (G), all summands ≥ 0), and the guard gives `total < MaxTotal`, so `counts′[n][n] = counts[n][n] + 1 ≤ total + 1 ≤ MaxTotal`. Every other entry `counts[p][m] ≤ counts[m][m] ≤ total ≤ MaxTotal` by (N), (G). ∎

**Case `Gossip(from, to)`.** Only row `counts[to]` changes: `counts′[to][m] = max(counts[to][m], counts[from][m])`.

- First, **the diagonal never moves**: if `to = m`, then `counts′[m][m] = max(counts[m][m], counts[from][m]) = counts[m][m]`, because `counts[from][m] ≤ counts[m][m]` by (N). So every `counts′[m][m] = counts[m][m]`.
- (G′): diagonal unchanged, `total` unchanged. ∎
- (N′): for any `p, m`: if `p ≠ to`, `counts′[p][m] = counts[p][m] ≤ counts[m][m] = counts′[m][m]` by (N). If `p = to`: `counts′[to][m] = max(counts[to][m], counts[from][m])` — both arguments are `≤ counts[m][m]` by (N), so the max is too. ∎
- (T′): a max of two values in `0..MaxTotal` is in `0..MaxTotal`. ∎

### Lemma 3: `IInv ⇒ S1 ∧ S2`

S1 is (N) verbatim. S2: `Value(n) = Σ_m counts[n][m] ≤ Σ_m counts[m][m] = total`, using (N) summand by summand, then (G). ∎

By Lemmas 1–3 and induction, every reachable state satisfies S1 and S2. ∎

## 5. The liveness proof

Observe first that **every entry is monotone**: `Increment` adds, `Gossip` takes maxima — no action ever decreases any `counts[n][m]`. And by (T) every entry is bounded by `MaxTotal`.

1. **Increments stop.** `total` is nondecreasing and bounded by `MaxTotal`, so it changes at most `MaxTotal` times. After the last change, no `Increment` ever occurs again — from some point on, only `Gossip` steps happen. Fix that suffix of the execution.
2. **The diagonal freezes.** In the suffix, `Gossip` preserves every `counts[m][m]` (shown in Lemma 2, using (N)). So each diagonal entry has some final value `D[m] = counts[m][m]`, and by (N), `D[m]` is the largest belief about `m` anywhere in the system.
3. **Every row climbs to the diagonal.** Fix any `n ≠ m`. `Gossip(m, n)` is permanently enabled (its only guard is `m ≠ n`), so weak fairness makes it occur in the suffix. That step sets `counts[n][m] := max(counts[n][m], counts[m][m]) = D[m]`. By monotonicity and the bound (N), the entry then stays `D[m]` forever.
4. **Convergence.** After each pair has gossiped once within the suffix, `counts[n][m] = D[m]` for all `n, m` — every node holds the same map `D`. Further gossip merges equal maps and changes nothing, and increments never resume. Hence eventually-always all replicas are equal. ∎

The shape to remember: **monotone + bounded + fair propagation ⇒ convergence.** No step of this argument needs message ordering, delivery guarantees, or clocks — that is the entire point of the CRDT design.

## 6. Mechanical checks

Both run by TLC (`java -jar tla2tools.jar -workers auto -deadlock [-config <cfg>] GCounter.tla`):

1. **Reachable states** (`GCounter.cfg`, 3 nodes, `MaxTotal = 3`): all 414 reachable states satisfy `TypeOK`, `NoOverCount`, `NoOverValue`, and every behaviour satisfies `Convergence`. The properties are not vacuous: divergent states are reachable (e.g. right after `Increment(n)`, node `n`'s map differs from the others'; only a small fraction of the 414 states have all rows equal).
2. **Inductiveness** (`GCounterInductive.cfg`, 2 nodes, `MaxTotal = 2`): TLC starts from *every* state satisfying `IInv` — 15 states, reachable or not — and checks that one `Next` step cannot leave `IInv`. This is Lemma 2 checked by machine for the finite instance. (Cross-check that TLC saw the right set: diagonals with `c₁₁ + c₂₂ ≤ 2` give 6 combinations, and the off-diagonal entries range over `0..c₁₁` × `0..c₂₂`, giving 1+2+2+4+3+3 = 15.)

The hand proof never uses the number of nodes or the value of `MaxTotal`, so it holds for any cluster size and unboundedly many increments; TLC confirms the finite instances.

## 7. What is not proven

- **Crash–restart is outside the model.** In the real system a crashed `Counter.Server` restarts with an empty map. During the window between the restart and the first incoming gossip, S1 is violated in the real system (`counts[n][n] = 0` while peers remember more) — harmlessly for reads, since the *value* shown is still ≤ total. Worse, an **increment performed inside that window can be lost**: the restarted node writes `own slot := 1`, and the next merge takes `max(1, old 5) = 5`, swallowing the new increment. The supervisor-restart test only checks that old state is recovered, not that increments during the window survive. Fixing this needs persistence or restart epochs — fault tolerance is the subject of Lab 3.
- **Atomic full-map gossip.** The model merges the sender's whole map in one step, matching one `cast` = one `handle_cast`. It does not model a node reading its map while a merge is queued — safe in reality because a GenServer serializes its mailbox, but that serialization is assumed, not derived.
- **Refinement.** The link between the model and the Elixir code is the correspondence table in section 1 and the test suite, not a formal refinement proof.
- **Timing.** Nothing is claimed about *how fast* convergence happens (in practice one 50 ms round per hop of the gossip mesh); fairness only guarantees *that* it happens.
