# Lab 3: why there is never more than one leader per term

A hand proof of `ElectionSafety` for the model in [`spec/RaftTickets.tla`](spec/RaftTickets.tla). This is the argument to give at the blackboard. Section 7 says which properties are only model checked, and what is not proven.

**The key idea.** A node casts at most one vote per term. A leader needs a majority of votes. Any two majorities share a node. So two leaders of the same term would need one node to vote twice. That cannot happen.

## 1. The model

**State** (names as in `Tickets.Server`):

- `term[n]`, `votedFor[n]`, `log[n]`: saved to disk, so they survive `Restart`.
- `role[n]`, `votes[n]`, `commit[n]`, `acked[l][n]`: lost on `Restart`.
- `votesCast`: a ghost. The set of every vote ever cast, as `[term, voter, candidate]`. It is never reset. It exists only so that properties can talk about the past, like `total` in Lab 1.
- `chosen`: a second ghost, the entries ever committed. Only `LeaderCompleteness` uses it.

**Actions.** One step of the system is exactly one of these. A step that does not happen is a lost or delayed message. A node that takes no steps is a crashed or cut-off node.

| Action | May happen when | Effect | Code |
|---|---|---|---|
| `Timeout(n)` | `n` is not leader, `term[n] < MaxTerm` | `term[n] + 1`, `role = candidate`, `votedFor = n`, `votes = {n}`, ghost: add `[term, n, n]` to `votesCast` | `start_election/1` |
| `Vote(c, v)` | `c` is a candidate, `term[c] >= term[v]` | `v` adopts a higher `term[c]` (`votedFor = none`, follower, `votes = {}`). If `votedFor[v]` is `none` or `c`, and `<<lastTerm, Len>>` of `c` is at least that of `v`: `votedFor[v] = c`, `votes[c]` gains `v`, ghost: add `[term[c], v, c]` | `observe_term/2`, `handle_message({:ask_vote, ...})`, `grant_vote?/4`, `handle_message({:vote, ...})` |
| `BecomeLeader(c)` | `c` is a candidate with a quorum in `votes[c]` | `role = leader`, append a no-op in `term[c]`, `acked` cleared | `become_leader/1` |
| `Sell(l)` | `l` is leader, sales in `log[l] < Capacity` | append `[term[l], sale]` | `append_sale/2` |
| `Replicate(l, f)` | `l` is leader | if `term[l] < term[f]`: `l` adopts `term[f]` and steps down. Else `f` adopts `term[l]`, becomes follower, copies the whole log, `commit[f]` is the max, and `acked[l][f]` is the log length | `broadcast_append/1`, `handle_message({:append, ...})`, `handle_message({:appended, ...})`, `observe_term/2` |
| `Commit(l)` | `l` is leader, entry `i` has term `term[l]`, a quorum has at least `i` entries | `commit[l] = i`, ghost: add entries to `chosen` | `advance_commit/1` |
| `Restart(n)` | always | `role = follower`, `votes = {}`, `commit = 0`, `acked` cleared. `term`, `votedFor`, `log` kept | `init/1` loading `Tickets.Storage` |

`Quorum(S)` means `2 * |S| > |Nodes|`.

**Fairness.** None. The model has no liveness claim (section 6).

## 2. Assumptions (fault model)

- Messages may be **lost** or **delayed**. A lost message is a step that never happens. Nothing else is needed for safety.
- A node handles one message at a time and writes `term`, `votedFor` and `log` to disk before it replies or votes (`save/1` comes before `send_to`). So one step is atomic and the saved part survives a crash.
- A node may crash and restart at any time (`Restart`). It never forgets its term, its vote or its log. This is what Lab 1 and Lab 2 did not have.
- The set of nodes is fixed. No Byzantine behaviour.
- Messages from an old term are rejected by the term check. The model does not replay an old message later. For this proof only vote messages matter. The code counts a `{:vote, term, voter}` only if `term` equals the candidate's current term, and it counts into a `MapSet`, so a duplicate changes nothing.

## 3. What is proven

> **Theorem (`ElectionSafety`).** In every reachable state, for all nodes `a, b`: if `a` and `b` are both leaders and `term[a] = term[b]`, then `a = b`.

## 4. The proof

By induction over the length of the execution. `ElectionSafety` alone is not inductive. We prove a stronger **inductive invariant** `IInv` (in the spec, with the same names).

> **`IInv`** is all of:
> - **(V1) `OneVotePerTerm`**: if two votes in `votesCast` have the same term and the same voter, they have the same candidate.
> - **(V2) `VotesNotInFuture`**: every vote `x` in `votesCast` has `x.term <= term[x.voter]`.
> - **(V3) `VotedForMatches`**:
>   - (a) if a vote `x` has `x.term = term[x.voter]`, then `votedFor[x.voter] = x.candidate`.
>   - (b) if `votedFor[n] = c`, not `none`, then `[term[n], n, c]` is in `votesCast`.
> - **(C) `CountedVotesCast`**: for every node `c` and every `v` in `votes[c]`, `[term[c], v, c]` is in `votesCast`.
> - **(L) `LeaderHasQuorum`**: every leader `c` has `Quorum(votes[c])`.

(V1) is the key one: one vote per node per term. (V2) and (V3) are the supports that make (V1) survive a step: they say the current record and `votedFor` agree, and that the future is empty. (C) ties what a candidate counts to the ghost. (L) says a leader really had a majority.

### Lemma 1 (base): `Init ⇒ IInv`

`votesCast = {}` and `votes[n] = {}` for all `n`. (V1), (V2), (V3a), (C) range over nothing. (V3b): `votedFor[n] = none`. (L): nobody is a leader. ∎

### Two small facts used below

- **Fact G (growth).** No action removes a vote from `votesCast`. So a vote that was in `votesCast` stays there.
- **Fact A (adopt a term).** Suppose a step makes node `x` adopt a term `t' > term[x]` and sets `votedFor[x] = none`, `role[x] = follower`, `votes[x] = {}`, and changes nothing else about the five election variables. Then `IInv` is kept. Proof: by (V2), every vote by `x` has a term at most `term[x] < t'`. So (V2) still holds (the right side only grew). (V3a): no vote by `x` has term `t'`, so there is nothing to match. (V3b): `votedFor[x]` is `none`. (C): `votes[x]` is empty. (L): `x` is not a leader. Other nodes are untouched. ∎

### Lemma 2 (step): `IInv ∧ Next ⇒ IInv′`

Assume `IInv` before the step. Primed values are after.

**`Sell(l)`, `Commit(l)`.** They change only `log`, `commit`, `chosen`. `IInv` does not mention them. ∎

**`Restart(n)`.** `term`, `votedFor`, `votesCast` do not change. `role[n]` becomes follower and `votes[n]` becomes `{}`. So (C) and (L) hold for `n` trivially, and nothing else moved. ∎

**`BecomeLeader(c)`.** Only `role[c]` changes, to leader. (L′) for `c` is the guard `Quorum(votes[c])`. Everything else is as before. ∎

**`Timeout(n)`.** Let `t = term[n] + 1`. The only new vote is `r = [t, n, n]`.

- (V2′): `r.term = t = term′[n]`. Older votes by `n` have a term at most `term[n] < t`, by (V2).
- (V1′): by the same fact, `r` is the only vote by `n` in term `t`. So it clashes with nothing.
- (V3a′): `r` is the only vote by `n` in term `t`, and `votedFor′[n] = n`. (V3b′): `r` is in `votesCast′`. For the other nodes nothing changed (Fact G).
- (C′): `votes′[n] = {n}` and `[t, n, n]` is `r`. (L′): `n` is a candidate. ∎

**`Vote(c, v)`.** `c` is not changed, except that `votes[c]` may gain `v`.

*Case `term[c] > term[v]`.* `v` adopts `term[c]`, so by Fact A the effect on `v` is safe. If the vote is granted, there is one more step to check: the new vote `r = [term[c], v, c]`, `votedFor′[v] = c`, `votes′[c] = votes[c] ∪ {v}`. By (V2), `v` had no vote in term `term[c]`, so (V1′) holds and `r` is alone: (V3a′) and (V3b′) hold. (V2′): `r.term = term′[v]`. (C′) for `c`: the new element of `votes′[c]` is exactly `r`, and `term[c]` did not change. (L′) for `c`: `votes[c]` only grew, so a quorum stays a quorum.

*Case `term[c] = term[v]`, vote granted.* Let `t` be that term. The guard says `votedFor[v]` is `none` or `c`.
- If `votedFor[v] = none`: by (V3a) there is no vote by `v` in term `t` (it would force `votedFor[v]` to be a node). So `r = [t, v, c]` is alone. (V1′), (V3a′), (V3b′), (V2′) as above.
- If `votedFor[v] = c`: by (V3b), `r` is already in `votesCast`. Nothing is added. `votedFor` does not change.

(C′) and (L′) for `c` as in the first case. `v` does not change role or term.

*Vote not granted.* If `term[c] > term[v]`, `v` only adopts the term: Fact A. Otherwise nothing changes. ∎

**`Replicate(l, f)`.** No vote is cast. The changes to the election variables are:
- If `term[l] < term[f]`: `l` adopts `term[f]`, steps down, `votedFor[l] = none`, `votes[l] = {}`. That is Fact A for `l`.
- Else: `f` becomes follower with `votes[f] = {}`, and adopts `term[l]`. If `term[l] > term[f]` it also sets `votedFor[f] = none`: that is Fact A for `f`. If the terms are equal, `term[f]` and `votedFor[f]` do not change and `f` only becomes a follower with no votes: (V1) to (V3) are about unchanged variables, (C) and (L) hold for `f` because `votes[f]` is empty and `f` is not a leader. ∎

All actions are covered, so `IInv ∧ Next ⇒ IInv′`.

### Lemma 3: `IInv ⇒ ElectionSafety`

Let `a`, `b` be leaders with `term[a] = term[b] = t`. By (L), `votes[a]` and `votes[b]` are quorums: `2·|votes[a]| > N` and `2·|votes[b]| > N`. So `|votes[a]| + |votes[b]| > N`, and they share a node `v` (**two majorities share a node**). By (C), `[t, v, a]` and `[t, v, b]` are both in `votesCast`. By (V1), `a = b`. ∎

By Lemmas 1 to 3 and induction, every reachable state satisfies `ElectionSafety`. ∎

The proof does not use the number of nodes (only that quorums are majorities), nor `MaxTerm`, nor `Capacity`, nor the logs. It never uses the "log at least as up to date" part of the vote rule: that rule matters for `LeaderCompleteness`, not for this property.

## 5. Why this is the same shape as Lab 2

Lab 2 needed an OK from all nodes, so there was a single winner because everyone agreed. Lab 3 needs a majority, so a node can be silent and an election can still finish. What keeps the winner unique is the same kind of argument as Lab 2's clocks: a shared rule (one vote per term, here) plus overlap (any two majorities). The term is the logical clock: on every message `term = max(mine, theirs)` (`observe_term/2`).

## 6. Why there is no liveness claim

Lab 1 had a liveness theorem (`Convergence`). Lab 3 has none, on purpose.

- **FLP.** No protocol can guarantee agreement in an asynchronous system if even one node may crash. A leader election can always be disturbed in a bad enough schedule: two candidates keep splitting the votes, every new term starts before the last one finishes.
- Raft is **always safe** and **live only with timing**. The model has no clock, so it cannot say "a message arrives in time". The code uses random election timeouts (150 to 300 ms) to make split votes unlikely, and the 50 ms heartbeat to keep a leader in office. This helps in practice and proves nothing.
- With the model's `Timeout`, any node may start a new term at any time, so a bad schedule exists where no leader lives long enough to commit. Fairness cannot remove it. So the spec states only safety properties.

In practice, 2 of 3 nodes keep selling, and a minority stops until it can reach a majority. That is the CP side of CAP.

## 7. What is proven, and what is only model checked

| Property | Status |
|---|---|
| `ElectionSafety` | **Proven by hand** (section 4) and TLC-checked on reachable states and as an inductive invariant (section 8) |
| `NoOversell` | Model checked only |
| `StateMachineSafety` | Model checked only |
| `LogMatching` | Model checked only |
| `LeaderCompleteness` | Model checked only |
| `TypeOK` | Model checked only |
| Liveness | Not claimed (section 6) |

`NoOversell` is an easy corollary of `StateMachineSafety` and the guard of `Sell`, but we did not write that proof. The same goes for the others.

## 8. Mechanical checks

All commands are run in `lab3/spec`, with `tla2tools.jar` (TLC 2.19) in the same folder. Machine: Apple silicon laptop, `-workers auto`.

```
java -cp tla2tools.jar tlc2.TLC -workers auto -deadlock -config <cfg> RaftTickets.tla
```

1. **Reachable states, 3 nodes** (`RaftTickets.cfg`: `Capacity = 2`, `MaxTerm = 2`, symmetry on). TLC checks `TypeOK`, `ElectionSafety`, `NoOversell`, `StateMachineSafety`, `LogMatching`, `LeaderCompleteness` and `IInv` in every state. **Result: no error. 2,641,326 states generated, 535,083 distinct, about 4 s.** (`-deadlock` is given because a state with no enabled action is not an error.)
2. **Deeper run** (`RaftTicketsDeep.cfg`: `Capacity = 2`, `MaxTerm = 3`, same invariants). **Result: no error. 528,903,132 generated, 104,489,823 distinct, 15 min 54 s.** It is not part of the quick check.
3. **Inductiveness** (`RaftTicketsInductive.cfg`: 3 nodes, `MaxTerm = 2`). TLC starts from **every** election state that satisfies `IInv`, reachable or not (`IndInit`: **359,616** initial states), and checks that a `Next` step keeps `IInv` (and `ElectionSafety`). **Result: no error. 3,208,929 generated, 453,543 distinct, about 7 s.** This is Lemma 2 checked by machine for the finite instance.

The inductive check fixes the log variables (`log`, `commit`, `acked`, `chosen`) to their initial values. This is fine because `IInv` does not mention them, and no action changes the five election variables in a way that depends on them. The one place a log is read is the up-to-date guard of `Vote`. With empty logs it is always true, so it is only more permissive than the real guard, and the proof never relies on it. A state constraint (`LogsAtInit`) ends a path at the first step that changes a log variable: that state is still checked, but not expanded. Without the constraint TLC explores the whole log state space from 359,616 starting points and does not finish.

**The checks are not vacuous.** We broke the model on purpose and TLC found what it should:

- **Vote twice per term.** Remove `newer \/ votedFor[v] \in {"none", c}` from the grant rule (grant always). With only `ElectionSafety` as invariant, `Capacity = 2`, `MaxTerm = 2`: TLC reports `ElectionSafety` violated after 1,877 states generated (783 distinct), in under a second, with a trace of 9 states. Two candidates in term 2 each collect a quorum, so `n1` and `n2` are both leader in term 2. With the full cfg, TLC reports `IInv` violated first (129 states generated).
- **Remove the current-term commit rule** (drop `log[l][i].term = term[l]` from `CanCommit`). TLC does **not** find a violation of `StateMachineSafety` or `LeaderCompleteness` with 3 nodes: `Capacity = 1`, `MaxTerm = 3`: no error, 54,311,708 distinct states, 4 min 21 s. With `RaftTickets.cfg` (`Capacity = 2`, `MaxTerm = 2`): no error either, 912,129 distinct states. [INFERENCE] The classic counterexample for this rule (Raft paper, figure 8) needs 5 nodes. Also, here the leader appends a no-op on election and a follower's ack is the length of the whole log, which is always at least the no-op's index. So a quorum that acked an entry of the leader's term already stores the no-op. The rule is kept because Raft needs it, but the model with 3 nodes does not show it is needed.

The spec is restored to the correct version; all runs in items 1 to 3 are on the correct spec.

## 9. What is not proven

- **Everything except `ElectionSafety`** is model checked on small instances (3 nodes, 2 or 3 terms, 2 seats), not proven for all sizes. A bug that needs more terms or more nodes would not be found. The deeper run (`MaxTerm = 3`) is the widest we did.
- **The refinement is by hand.** The link between model and Elixir code is the table in section 1 and the test suite, not a formal refinement proof.
- **Atomic steps.** `Replicate(l, f)` copies the log and records the ack in one step, and `Vote(c, v)` delivers the vote in one step. In the code these are separate messages. Safety of whole-log replication relies on FIFO delivery between a pair of processes (Erlang gives this) and on the term check, which are assumed, not derived. Messages from an old term that arrive late are not modeled.
- **The model clears `votes` when a node becomes a follower.** The code leaves `votes` as is in the `:append` handler. This does not matter: `votes` is only read in the candidate role, and `start_election/1` resets it.
- **Disk.** `save/1` is assumed atomic (write a temp file, then rename). A crash during a write is not modeled.
- **Timing.** Nothing is claimed about how fast an election finishes (section 6).
- **No membership change, no log compaction.** The cluster is fixed by `Tickets.open/1`.
