# Lab 1 — replicated counter

A counter that lives on several Erlang nodes at once. You can increment it on any node. You can read it on any node. All nodes eventually agree on the same value. No consensus, no clocks, no leader — just gossip.

### What it is

Each node runs a small Elixir app under a supervisor:

- `Counter.Server` — a GenServer holding the state.
- `Counter.Gossip` — a GenServer that wakes up every 50 ms and pushes the state to all connected nodes.

```mermaid
flowchart TD
    subgraph node1[node 1]
        S1[Supervisor] --> C1[Counter.Server]
        S1 --> G1[Counter.Gossip]
        G1 -- "call :counts" --> C1
    end
    subgraph node2[node 2]
        S2[Supervisor] --> C2[Counter.Server]
        S2 --> G2[Counter.Gossip]
        G2 -- "call :counts" --> C2
    end
    subgraph node3[node 3]
        S3[Supervisor] --> C3[Counter.Server]
        S3 --> G3[Counter.Gossip]
        G3 -- "call :counts" --> C3
    end
    G1 -. "cast {:merge, counts}" .-> C2
    G1 -. "cast {:merge, counts}" .-> C3
    G2 -. "cast {:merge, counts}" .-> C1
    G2 -. "cast {:merge, counts}" .-> C3
    G3 -. "cast {:merge, counts}" .-> C1
    G3 -. "cast {:merge, counts}" .-> C2
```

### The trick (the pattern)

The state is not a single number. It is a map: `%{node => how many increments that node made}`.

- A node only ever bumps **its own** entry. Nobody else touches it.
- Gossip merges two maps by taking the **maximum** per entry.
- The counter value is the **sum** of all entries.

This is a **G-Counter** — a grow-only CRDT (conflict-free replicated data type). The replication style is **gossip** (also called epidemic replication). The consistency model is **eventual consistency**: replicas may briefly disagree, but once increments stop, they all converge.

Why max-merge just works, in whatever order messages arrive:

- max is idempotent — receiving the same gossip twice changes nothing;
- max is commutative — order of gossip does not matter;
- entries only grow — a merge can never lose an increment.

```mermaid
sequenceDiagram
    participant A as node a
    participant B as node b
    Note over A: increment → a: 1
    Note over B: increment → b: 2
    A->>B: merge %{a: 1}
    Note over B: %{a: 1, b: 2} → value 3
    B->>A: merge %{a: 1, b: 2}
    Note over A: %{a: 1, b: 2} → value 3
    Note over A,B: converged, both read 3
```

### Fault tolerance

Both processes sit under a `one_for_one` supervisor. If `Counter.Server` crashes, the supervisor restarts it with an empty map — and the next gossip round from any peer restores everything the cluster knew, including this node's own increments. The state is backed up by the replication itself.

```mermaid
sequenceDiagram
    participant Sup as Supervisor (node a)
    participant A as Counter.Server (node a)
    participant B as node b
    A--xA: crash
    Sup->>A: restart (state = %{})
    B->>A: gossip %{a: 5, b: 3}
    Note over A: state recovered, value 8
```

### Try it by hand

```sh
# terminal 1
iex --sname a --cookie demo -S mix
# terminal 2
iex --sname b --cookie demo -S mix
iex(b@host)> Node.connect(:a@host)
iex(b@host)> Counter.increment(2)
# terminal 1
iex(a@host)> Counter.increment(1)
iex(a@host)> Counter.value()   # 3 after a moment
```

### Tests

`mix test` runs both unit and distributed tests. The distributed ones start 3 real BEAM nodes with `:peer.start_link`, boot the app on each, and check:

- increments made on different nodes converge to the same value on every node;
- a killed `Counter.Server` is restarted by the supervisor and recovers its state from peers;
- no replica ever reads more than the true total (only less, while gossip is in flight).

### Formal specification

`spec/GCounter.tla` models the core behaviour in TLA+. Two actions:

- `Increment(n)` — node `n` bumps its own entry;
- `Gossip(from, to)` — `to` takes the per-entry max with `from`'s map.

Checked properties:

- `NoOverCount` (safety, invariant): for all nodes `n, m`: `counts[n][m] <= counts[m][m]`. Node `m` is the only writer of entry `m`, so no replica ever over-counts. It follows that a replica's value never exceeds the real number of increments (`NoOverValue`).
- `Convergence` (liveness, temporal): with fair gossip, once increments stop, eventually all replicas hold the same map — the eventual-consistency promise, stated formally.

Both properties are proven by hand in [PROOF.md](PROOF.md): safety by induction with an inductive invariant `IInv`, convergence via monotone + bounded + fair propagation.

Check it yourself (needs Java and [tla2tools.jar](https://github.com/tlaplus/tlaplus/releases)):

```sh
cd spec
java -jar tla2tools.jar -workers auto -deadlock GCounter.tla
java -jar tla2tools.jar -workers auto -deadlock -config GCounterInductive.cfg GCounter.tla
```

The first run explores every reachable state (414 for 3 nodes, 3 increments) and confirms all properties. The second starts from *every* state satisfying `IInv` (15 for 2 nodes, 2 increments) and confirms one step cannot leave it — the induction step of the proof, checked by machine.
