---------------------------- MODULE GCounter ----------------------------
(* Formal specification of the lab1 replicated counter.                   *)
(* Each node keeps a map: node -> how many increments that node made.     *)
(* A node may only bump its own entry; gossip merges maps with per-entry  *)
(* maximum. The counter value at a node is the sum of its map.            *)

EXTENDS Naturals, FiniteSets

CONSTANTS Nodes, MaxTotal

VARIABLES counts, total

vars == <<counts, total>>

Max(a, b) == IF a > b THEN a ELSE b

RECURSIVE SumOver(_, _)
SumOver(f, s) ==
    IF s = {} THEN 0
    ELSE LET n == CHOOSE x \in s : TRUE
         IN f[n] + SumOver(f, s \ {n})

Value(n) == SumOver(counts[n], Nodes)

Init ==
    /\ counts = [n \in Nodes |-> [m \in Nodes |-> 0]]
    /\ total = 0

Increment(n) ==
    /\ total < MaxTotal
    /\ counts' = [counts EXCEPT ![n][n] = @ + 1]
    /\ total' = total + 1

Gossip(from, to) ==
    /\ from # to
    /\ counts' = [counts EXCEPT
                    ![to] = [m \in Nodes |-> Max(counts[to][m], counts[from][m])]]
    /\ UNCHANGED total

Next ==
    \/ \E n \in Nodes : Increment(n)
    \/ \E from, to \in Nodes : Gossip(from, to)

Fairness == \A from, to \in Nodes : from # to => WF_vars(Gossip(from, to))

Spec == Init /\ [][Next]_vars /\ Fairness

--------------------------------------------------------------------------
(* Properties *)

TypeOK ==
    /\ counts \in [Nodes -> [Nodes -> 0..MaxTotal]]
    /\ total \in 0..MaxTotal

(* Safety: only node m is authoritative for entry m, so no replica ever   *)
(* over-counts another node's increments. Hence Value(n) <= true total.   *)
NoOverCount == \A n, m \in Nodes : counts[n][m] <= counts[m][m]

NoOverValue == \A n \in Nodes : Value(n) <= total

(* Liveness: once increments stop (total is bounded), fair gossip drives  *)
(* every replica to the same state - eventual consistency.                *)
Convergence == <>[](\A n, m \in Nodes : counts[n] = counts[m])

--------------------------------------------------------------------------
(* Inductive invariant: strengthens NoOverCount so induction goes through. *)
(* GCounterInductive.cfg starts TLC in EVERY state satisfying IInv and    *)
(* checks that one Next step cannot leave it, i.e. IInv is inductive.     *)

DiagTotal == SumOver([n \in Nodes |-> counts[n][n]], Nodes)

IInv ==
    /\ TypeOK
    /\ NoOverCount
    /\ total = DiagTotal

==========================================================================
