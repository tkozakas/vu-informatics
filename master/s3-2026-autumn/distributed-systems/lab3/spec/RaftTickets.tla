---------------------------- MODULE RaftTickets ----------------------------
\* Model of lab 3: 3 nodes sell seats through one shared log (simplified Raft).
\* TLC tries every order of steps and checks the predicates below.

EXTENDS Naturals, Sequences, FiniteSets, TLC

CONSTANTS Nodes, Capacity, MaxTerm

VARIABLES
    term,
    votedFor,
    log,
    role,
    votes,
    commit,
    acked,
    votesCast,
    chosen

vars == <<term, votedFor, log, role, votes, commit, acked, votesCast, chosen>>

Roles == {"follower", "candidate", "leader"}
Kinds == {"sale", "noop"}
Entry == [term : 0..MaxTerm, kind : Kinds]

Quorum(S) == 2 * Cardinality(S) > Cardinality(Nodes)

Max(a, b) == IF a > b THEN a ELSE b

Min2(a, b) == IF a < b THEN a ELSE b

Sales(l) == Cardinality({i \in 1..Len(l) : l[i].kind = "sale"})

LastTerm(l) == IF l = <<>> THEN 0 ELSE l[Len(l)].term

AtLeastAsUpToDate(a, b) ==
    \/ LastTerm(a) > LastTerm(b)
    \/ LastTerm(a) = LastTerm(b) /\ Len(a) >= Len(b)

Init ==
    /\ term = [n \in Nodes |-> 0]
    /\ votedFor = [n \in Nodes |-> "none"]
    /\ log = [n \in Nodes |-> <<>>]
    /\ role = [n \in Nodes |-> "follower"]
    /\ votes = [n \in Nodes |-> {}]
    /\ commit = [n \in Nodes |-> 0]
    /\ acked = [n \in Nodes |-> [m \in Nodes |-> 0]]
    /\ votesCast = {}
    /\ chosen = {}

Timeout(n) ==
    /\ role[n] # "leader"
    /\ term[n] < MaxTerm
    /\ term' = [term EXCEPT ![n] = @ + 1]
    /\ votedFor' = [votedFor EXCEPT ![n] = n]
    /\ role' = [role EXCEPT ![n] = "candidate"]
    /\ votes' = [votes EXCEPT ![n] = {n}]
    /\ votesCast' = votesCast \cup {[term |-> term[n] + 1, voter |-> n, candidate |-> n]}
    /\ UNCHANGED <<log, commit, acked, chosen>>

\* A candidate asks a node for its vote: one vote per term, never for an older log.
Vote(c, v) ==
    /\ c # v
    /\ role[c] = "candidate"
    /\ term[c] >= term[v]
    /\ LET newer == term[c] > term[v]
           grant == /\ (newer \/ votedFor[v] \in {"none", c})
                    /\ AtLeastAsUpToDate(log[c], log[v])
       IN /\ term' = [term EXCEPT ![v] = term[c]]
          /\ role' = [role EXCEPT ![v] = IF newer THEN "follower" ELSE @]
          /\ votedFor' = [votedFor EXCEPT ![v] =
                            IF grant THEN c ELSE IF newer THEN "none" ELSE @]
          /\ votes' = [votes EXCEPT ![c] = IF grant THEN @ \cup {v} ELSE @,
                                   ![v] = IF newer THEN {} ELSE @]
          /\ votesCast' = IF grant
                          THEN votesCast \cup {[term |-> term[c], voter |-> v, candidate |-> c]}
                          ELSE votesCast
    /\ UNCHANGED <<log, commit, acked, chosen>>

BecomeLeader(c) ==
    /\ role[c] = "candidate"
    /\ Quorum(votes[c])
    /\ role' = [role EXCEPT ![c] = "leader"]
    /\ log' = [log EXCEPT ![c] = Append(@, [term |-> term[c], kind |-> "noop"])]
    /\ acked' = [acked EXCEPT ![c] = [m \in Nodes |-> 0]]
    /\ UNCHANGED <<term, votedFor, votes, commit, votesCast, chosen>>

Sell(l) ==
    /\ role[l] = "leader"
    /\ Sales(log[l]) < Capacity
    /\ log' = [log EXCEPT ![l] = Append(@, [term |-> term[l], kind |-> "sale"])]
    /\ UNCHANGED <<term, votedFor, role, votes, commit, acked, votesCast, chosen>>

Replicate(l, f) ==
    /\ l # f
    /\ role[l] = "leader"
    /\ IF term[l] < term[f]
       THEN
            /\ term' = [term EXCEPT ![l] = term[f]]
            /\ votedFor' = [votedFor EXCEPT ![l] = "none"]
            /\ role' = [role EXCEPT ![l] = "follower"]
            /\ votes' = [votes EXCEPT ![l] = {}]
            /\ UNCHANGED <<log, commit, acked>>
       ELSE
            /\ term' = [term EXCEPT ![f] = term[l]]
            /\ votedFor' = [votedFor EXCEPT ![f] =
                              IF term[l] > term[f] THEN "none" ELSE @]
            /\ role' = [role EXCEPT ![f] = "follower"]
            /\ votes' = [votes EXCEPT ![f] = {}]
            /\ log' = [log EXCEPT ![f] = log[l]]
            /\ commit' = [commit EXCEPT ![f] = Max(@, commit[l])]
            /\ acked' = [acked EXCEPT ![l][f] = Len(log[l])]
    /\ UNCHANGED <<votesCast, chosen>>

\* An entry is final when it is from the leader's own term and a majority stores it.
CanCommit(l, i) ==
    /\ log[l][i].term = term[l]
    /\ Quorum({l} \cup {n \in Nodes : acked[l][n] >= i})

Commit(l) ==
    /\ role[l] = "leader"
    /\ \E i \in (commit[l] + 1)..Len(log[l]) :
         /\ CanCommit(l, i)
         /\ commit' = [commit EXCEPT ![l] = i]
         /\ chosen' = chosen \cup
              {[idx |-> j, term |-> log[l][j].term, kind |-> log[l][j].kind,
                by |-> term[l]] :
                 j \in (commit[l] + 1)..i}
    /\ UNCHANGED <<term, votedFor, log, role, votes, acked, votesCast>>

Restart(n) ==
    /\ role' = [role EXCEPT ![n] = "follower"]
    /\ votes' = [votes EXCEPT ![n] = {}]
    /\ commit' = [commit EXCEPT ![n] = 0]
    /\ acked' = [acked EXCEPT ![n] = [m \in Nodes |-> 0]]
    /\ UNCHANGED <<term, votedFor, log, votesCast, chosen>>

\* All steps a node can take. TLC tries any of them, in any order.
Next ==
    \/ \E n \in Nodes : Timeout(n)
    \/ \E c, v \in Nodes : Vote(c, v)
    \/ \E c \in Nodes : BecomeLeader(c)
    \/ \E l \in Nodes : Sell(l)
    \/ \E l, f \in Nodes : Replicate(l, f)
    \/ \E l \in Nodes : Commit(l)
    \/ \E n \in Nodes : Restart(n)

Spec == Init /\ [][Next]_vars

Symmetry == Permutations(Nodes)

--------------------------------------------------------------------------

VoteRecord == [term : 1..MaxTerm, voter : Nodes, candidate : Nodes]

\* Proves every variable always holds the right kind of value.
TypeOK ==
    /\ term \in [Nodes -> 0..MaxTerm]
    /\ votedFor \in [Nodes -> Nodes \cup {"none"}]
    /\ log \in [Nodes -> Seq(Entry)]
    /\ role \in [Nodes -> Roles]
    /\ votes \in [Nodes -> SUBSET Nodes]
    /\ commit \in [Nodes -> Nat]
    /\ \A n \in Nodes : commit[n] <= Len(log[n])
    /\ acked \in [Nodes -> [Nodes -> Nat]]
    /\ votesCast \subseteq VoteRecord
    /\ chosen \subseteq [idx : Nat, term : 0..MaxTerm, kind : Kinds, by : 0..MaxTerm]

\* Proves there are never two leaders in the same term.
ElectionSafety ==
    \A a, b \in Nodes :
        role[a] = "leader" /\ role[b] = "leader" /\ term[a] = term[b] => a = b

Committed(n) == SubSeq(log[n], 1, commit[n])

\* Proves no node ever counts more sold seats than Capacity.
NoOversell == \A n \in Nodes : Sales(Committed(n)) <= Capacity

\* Proves all nodes agree on the committed log, so no seat is sold twice.
StateMachineSafety ==
    \A a, b \in Nodes :
        \A i \in 1..Min2(commit[a], commit[b]) : log[a][i] = log[b][i]

\* Proves two logs with the same term at a position are equal up to there.
LogMatching ==
    \A a, b \in Nodes :
        \A i \in 1..Min2(Len(log[a]), Len(log[b])) :
            log[a][i].term = log[b][i].term =>
                SubSeq(log[a], 1, i) = SubSeq(log[b], 1, i)

\* Proves a new leader has every committed sale, so a confirmed sale is never lost.
LeaderCompleteness ==
    \A l \in Nodes : role[l] = "leader" =>
        \A c \in chosen :
            c.by < term[l] =>
                /\ Len(log[l]) >= c.idx
                /\ log[l][c.idx] = [term |-> c.term, kind |-> c.kind]

--------------------------------------------------------------------------

\* Proves a node votes at most once per term.
OneVotePerTerm ==
    \A x, y \in votesCast :
        x.term = y.term /\ x.voter = y.voter => x.candidate = y.candidate

\* Proves nobody votes in a term it has not reached.
VotesNotInFuture == \A x \in votesCast : x.term <= term[x.voter]

\* Proves votedFor matches the vote given in the current term.
VotedForMatches ==
    /\ \A x \in votesCast : x.term = term[x.voter] => votedFor[x.voter] = x.candidate
    /\ \A n \in Nodes : votedFor[n] # "none" =>
         [term |-> term[n], voter |-> n, candidate |-> votedFor[n]] \in votesCast

\* Proves a candidate only counts votes really given to it.
CountedVotesCast ==
    \A c \in Nodes : \A v \in votes[c] :
        [term |-> term[c], voter |-> v, candidate |-> c] \in votesCast

\* Proves every leader has a majority of votes.
LeaderHasQuorum == \A c \in Nodes : role[c] = "leader" => Quorum(votes[c])

\* Proves ElectionSafety for any number of steps: if these hold, one step keeps them.
IInv ==
    /\ OneVotePerTerm
    /\ VotesNotInFuture
    /\ VotedForMatches
    /\ CountedVotesCast
    /\ LeaderHasQuorum

LogsAtInit ==
    /\ log = [n \in Nodes |-> <<>>]
    /\ commit = [n \in Nodes |-> 0]
    /\ acked = [n \in Nodes |-> [m \in Nodes |-> 0]]
    /\ chosen = {}

IndInit ==
    /\ votesCast \in SUBSET VoteRecord
    /\ OneVotePerTerm
    /\ term \in [Nodes -> 0..MaxTerm]
    /\ VotesNotInFuture
    /\ votedFor \in [Nodes -> Nodes \cup {"none"}]
    /\ VotedForMatches
    /\ votes \in [Nodes -> SUBSET Nodes]
    /\ CountedVotesCast
    /\ role \in [Nodes -> Roles]
    /\ LeaderHasQuorum
    /\ log = [n \in Nodes |-> <<>>]
    /\ commit = [n \in Nodes |-> 0]
    /\ acked = [n \in Nodes |-> [m \in Nodes |-> 0]]
    /\ chosen = {}

==========================================================================
