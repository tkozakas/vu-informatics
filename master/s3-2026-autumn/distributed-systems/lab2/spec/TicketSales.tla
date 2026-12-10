---------------------------- MODULE TicketSales ----------------------------
\* Ticket sales on N nodes that never sell more than Capacity seats.
\* Before a node sells, it needs an OK from every other node, and Lamport
\* clocks decide who goes first (Ricart-Agrawala). Every OK carries the
\* sender's count of seats sold. Messages are a set: never lost, any order.

EXTENDS Naturals

\* N nodes, Capacity seats, and a cap on buys so TLC's search stays finite.
CONSTANTS N, Capacity, MaxBuys

\* clock: Lamport clock per node. request: timestamp of the pending request, 0 if none.
\* oks: nodes that replied OK. deferred: nodes this node makes wait.
\* sold: each node's view of seats sold. net: messages in flight.
\* sales: the real number of seats sold (model only). buys: buys started so far.
VARIABLES clock, request, oks, deferred, sold, net, sales, buys

\* All variables, for UNCHANGED and fairness.
vars == <<clock, request, oks, deferred, sold, net, sales, buys>>

\* The node ids 1..N.
Nodes == 1..N

\* Every node except n.
Others(n) == Nodes \ {n}

\* The larger of two numbers.
Max(a, b) == IF a > b THEN a ELSE b

\* True if request a = <<ts, node>> goes before b: lower clock first, node id breaks ties.
Older(a, b) == a[1] < b[1] \/ (a[1] = b[1] /\ a[2] < b[2])

\* n has a request and every other node has said OK, so n may sell.
Holding(n) == request[n] # 0 /\ oks[n] = Others(n)

\* Start: clocks at 0, no requests, nothing sold, empty network.
Init ==
    /\ clock = [n \in Nodes |-> 0]
    /\ request = [n \in Nodes |-> 0]
    /\ oks = [n \in Nodes |-> {}]
    /\ deferred = [n \in Nodes |-> {}]
    /\ sold = [n \in Nodes |-> 0]
    /\ net = {}
    /\ sales = 0
    /\ buys = 0

\* n starts a buy: bumps its clock and sends a timestamped request to every other node.
Buy(n) ==
    /\ request[n] = 0
    /\ buys < MaxBuys
    /\ clock' = [clock EXCEPT ![n] = @ + 1]
    /\ request' = [request EXCEPT ![n] = clock[n] + 1]
    /\ oks' = [oks EXCEPT ![n] = {}]
    /\ net' = net \cup {[type |-> "request", from |-> n, to |-> k, ts |-> clock[n] + 1] :
                            k \in Others(n)}
    /\ buys' = buys + 1
    /\ UNCHANGED <<deferred, sold, sales>>

\* A node receives a request: defers it if its own request is older, otherwise replies OK with its count.
GetRequest(m) ==
    /\ m.type = "request"
    /\ LET i == m.to
           defer == request[i] # 0 /\ Older(<<request[i], i>>, <<m.ts, m.from>>)
           ok == [type |-> "ok", from |-> i, to |-> m.from, sold |-> sold[i]]
       IN /\ clock' = [clock EXCEPT ![i] = Max(@, m.ts)]
          /\ deferred' = IF defer THEN [deferred EXCEPT ![i] = @ \cup {m.from}]
                                  ELSE deferred
          /\ net' = IF defer THEN net \ {m} ELSE (net \ {m}) \cup {ok}
    /\ UNCHANGED <<request, oks, sold, sales, buys>>

\* A node receives an OK: records the sender and takes the larger sold count.
GetOk(m) ==
    /\ m.type = "ok"
    /\ sold' = [sold EXCEPT ![m.to] = Max(@, m.sold)]
    /\ oks' = [oks EXCEPT ![m.to] = @ \cup {m.from}]
    /\ net' = net \ {m}
    /\ UNCHANGED <<clock, request, deferred, sales, buys>>

\* A node receives a sold broadcast and takes the larger sold count.
GetSold(m) ==
    /\ m.type = "sold"
    /\ sold' = [sold EXCEPT ![m.to] = Max(@, m.sold)]
    /\ net' = net \ {m}
    /\ UNCHANGED <<clock, request, oks, deferred, sales, buys>>

\* n holds the lock: sells a seat if one is free, sends OK to deferred nodes,
\* sends the new count to the rest, and clears its request.
Sell(n) ==
    /\ Holding(n)
    /\ LET free == sold[n] < Capacity
           new == IF free THEN sold[n] + 1 ELSE sold[n]
       IN /\ sold' = [sold EXCEPT ![n] = new]
          /\ sales' = IF free THEN sales + 1 ELSE sales
          /\ net' = net
                    \cup {[type |-> "ok", from |-> n, to |-> k, sold |-> new] :
                              k \in deferred[n]}
                    \cup {[type |-> "sold", from |-> n, to |-> k, sold |-> new] :
                              k \in Others(n) \ deferred[n]}
    /\ request' = [request EXCEPT ![n] = 0]
    /\ oks' = [oks EXCEPT ![n] = {}]
    /\ deferred' = [deferred EXCEPT ![n] = {}]
    /\ UNCHANGED <<clock, buys>>

\* Deliver any message in the network, in any order.
Receive(m) == GetRequest(m) \/ GetOk(m) \/ GetSold(m)

\* One step: some node buys or sells, or some message is delivered.
Next ==
    \/ \E n \in Nodes : Buy(n) \/ Sell(n)
    \/ \E m \in net : Receive(m)

\* A possible sell or delivery cannot be ignored forever, so runs keep making progress.
Fairness ==
    /\ \A n \in Nodes : WF_vars(Sell(n))
    /\ WF_vars(\E m \in net : Receive(m))

\* Start in Init, take Next steps (or stutter), under Fairness.
Spec == Init /\ [][Next]_vars /\ Fairness

--------------------------------------------------------------------------
\* Properties

\* Every message shape the network may carry.
Messages ==
    [type : {"request"}, from : Nodes, to : Nodes, ts : 1..MaxBuys]
        \cup [type : {"ok", "sold"}, from : Nodes, to : Nodes, sold : 0..Capacity]

\* Every variable stays within its expected type and range.
TypeOK ==
    /\ clock \in [Nodes -> 0..MaxBuys]
    /\ request \in [Nodes -> 0..MaxBuys]
    /\ oks \in [Nodes -> SUBSET Nodes]
    /\ deferred \in [Nodes -> SUBSET Nodes]
    /\ sold \in [Nodes -> 0..Capacity]
    /\ net \subseteq Messages
    /\ sales \in Nat
    /\ buys \in 0..MaxBuys

\* At most one node holds the lock.
MutualExclusion == \A m, n \in Nodes : m # n => ~(Holding(m) /\ Holding(n))

\* The lock holder's count is the real number of seats sold.
ExactCount == \A n \in Nodes : Holding(n) => sold[n] = sales

\* Never more seats sold than exist.
NoOversell == sales <= Capacity

\* Every request ends: the node gets the lock and lets it go.
BuyFinishes == \A n \in Nodes : request[n] # 0 ~> request[n] = 0

\* In the end every node shows the real count.
Convergence == <>[](\A n \in Nodes : sold[n] = sales)

==========================================================================
