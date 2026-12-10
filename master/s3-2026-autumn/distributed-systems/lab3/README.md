# Lab 3: fault-tolerant ticket sales (Raft)

Requirements: Elixir 1.14+ (Erlang/OTP 25+), Java for the TLA+ checker. Run the commands in `lab3/`.

Lab 2 needed an OK from every node, so one crashed node stopped all sales. Lab 3 needs a majority: 2 of 3 nodes keep selling, a minority stops. A restarted server reloads its term, vote and log from disk.

How it works, in short:

- One leader at a time, elected by majority vote in a numbered `term` (a logical clock, like the Lamport clock in lab 2).
- Every 50 ms the leader sends its whole log to every follower, like the whole-map gossip in lab 1. The follower replaces its log with it.
- A sale is an entry `{term, id}` in the log. The leader answers the buyer only after a majority stored the entry and the entry has the leader's current term.
- A new leader appends a no-op entry, so entries of older terms get committed without waiting for a sale.
- Seat number = number of sale entries up to and including the buyer's entry. `Tickets.sold()` counts sale entries in the committed prefix.
- Buyers send a unique `id`. A retry with the same `id` gets the same seat.

State is saved in `data/<node>.bin` (set `config :tickets, :data_dir` to change it). It holds members, capacity, term, voted_for and log, and is written before the node votes or replies.

## Tests

```sh
mix test
```

Runs two unit tests on one node and seven distributed tests. The distributed tests start 3 extra BEAM nodes with `:peer`, each with its own data dir under the temp dir. They cover:

- exactly one leader
- more buyers than seats, concurrent on all nodes
- leader node stopped
- a cut-off leader cannot sell, and its log equals the others after healing
- a killed server restarts from disk
- two of three nodes down, then one back
- a retried buy with the same id

A partition is a real network cut: the peers start with `-kernel dist_auto_connect never` and the test calls `Node.disconnect` and `Node.connect`. There is no fault-injection code in the server.

A buy that returns `{:error, :timeout}` may still commit later. Its entry stays in the leader's log, and it commits once a majority is back. The buyer then holds that seat. The retry rule makes sure it is never sold twice.

## Demo

```sh
mix run demo.exs
```

Starts 3 nodes a, b and c for each step. The steps are: election and sales on every node, leader crash, restart from disk, majority lost. Each step prints what you would type in each node's iex and what it returns, with `#` lines for actions like Ctrl+C. A step that does not behave as expected prints `FAIL`, and the run ends with "All steps passed" otherwise. It takes about 15 seconds.

## Try it by hand

```sh
mix compile
# terminals 1, 2 and 3
iex --sname a --cookie demo -S mix
iex --sname b --cookie demo -S mix
iex --sname c --cookie demo -S mix
# terminal 1
iex(a@host)> Node.connect(:b@host)
iex(a@host)> Node.connect(:c@host)
iex(a@host)> Tickets.open(2)
iex(a@host)> Tickets.status()   # role, term, leader, log_length, commit, sold
# terminal 2
iex(b@host)> Tickets.buy()      # {:ok, 1}, forwarded to the leader
# terminal 3
iex(c@host)> Tickets.buy()      # {:ok, 2}
iex(c@host)> Tickets.buy()      # :sold_out
iex(c@host)> Tickets.sold()     # 2
```

Replace `host` with the host name shown in your iex prompt (for example `a@my-laptop`). `Node.connect` needs the real host name, not `localhost`, when you did not start the nodes with `localhost` in the name.

Stop the leader node with Ctrl+C twice. The other two elect a new leader within about 300 ms and `Tickets.buy()` keeps working. Start the stopped node again with the same `--sname` and it reloads its file from `data/` and catches up.

## Model checking

Needs tla2tools.jar from https://github.com/tlaplus/tlaplus/releases

```sh
cd spec
java -jar tla2tools.jar -workers auto -deadlock RaftTickets.tla
java -jar tla2tools.jar -workers auto -deadlock -config RaftTicketsInductive.cfg RaftTickets.tla
```

Both print "No error has been found". The first checks every reachable state with 3 nodes, 2 seats and 2 terms (535,083 states, a few seconds). The second starts from every election state that satisfies the inductive invariant `IInv` and checks that one step keeps it, which is the step case of the proof. `RaftTicketsDeep.cfg` allows 3 terms and takes about 16 minutes. The hand proof of `ElectionSafety` is in `PROOF.md`.
