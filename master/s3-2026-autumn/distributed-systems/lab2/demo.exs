System.cmd("epmd", ["-daemon"])
Node.start(:demo@localhost, :shortnames)
Node.set_cookie(:tickets_demo)

buy = fn node -> :erpc.call(node, Tickets, :buy, [], 10_000) end
sold = fn node -> :erpc.call(node, Tickets, :sold, []) end

buy_all = fn nodes ->
  nodes |> Enum.map(&Task.async(fn -> buy.(&1) end)) |> Task.await_many(10_000)
end

wait_for = fn node, count ->
  Enum.any?(1..50, fn _ ->
    Process.sleep(100)
    sold.(node) == count
  end)
end

set_sold = fn node, count ->
  code = "Tickets.Server |> :sys.replace_state(&%{&1 | sold: #{count}})"
  :erpc.call(node, Code, :eval_string, [code])
end

times_out = fn node ->
  try do
    buy.(node)
    false
  catch
    _, _ -> true
  end
end

start_peers = fn ->
  id = System.unique_integer([:positive])
  paths = Enum.flat_map(:code.get_path(), &[~c"-pa", &1])
  args = [~c"-setcookie", Atom.to_charlist(Node.get_cookie())] ++ paths

  for i <- 1..3 do
    {:ok, pid, node} =
      :peer.start_link(%{name: :"demo#{i}_#{id}", host: ~c"localhost", args: args})

    {:ok, _} = :erpc.call(node, Application, :ensure_all_started, [:tickets])
    {pid, node}
  end
end

step = fn number, title, goal, fun ->
  IO.puts("#{number}. #{title}")
  IO.puts("   Goal: #{goal}")
  peers = start_peers.()
  nodes = Enum.map(peers, fn {_pid, node} -> node end)

  holds =
    try do
      fun.(nodes, peers)
    after
      for {pid, _node} <- peers do
        try do
          :peer.stop(pid)
        catch
          :exit, _ -> :ok
        end
      end
    end

  IO.puts(if holds, do: "   => PASS\n", else: "   => FAIL\n")
  holds
end

say = fn text -> IO.puts("   #{text}") end

results = [
  step.(1, "MutualExclusion", "only one node sells at a time", fn [a, b, c], _ ->
    :ok = Tickets.open(1, [a, b, c])
    say.("Setup: 3 nodes, 1 seat for sale")
    say.("Action: a, b and c all try to buy at the same moment")
    [ra, rb, rc] = buy_all.([a, b, c])
    say.("Result: a got #{inspect(ra)}, b got #{inspect(rb)}, c got #{inspect(rc)}")
    say.("Expected: exactly one buyer gets seat 1, the other two get :sold_out")
    Enum.sort([ra, rb, rc]) == [:sold_out, :sold_out, {:ok, 1}]
  end),
  step.(2, "ExactCount", "the seller learns the real count from the others", fn [a, b, c], _ ->
    :ok = Tickets.open(3, [a, b, c])
    say.("Setup: 3 nodes, 3 seats for sale")
    say.("Action: a buys, then b buys")
    say.("  a got #{inspect(buy.(a))}")
    say.("  b got #{inspect(buy.(b))}")
    wait_for.(c, 2)
    set_sold.(c, 0)
    say.("Action: corrupt c's local counter so c wrongly thinks 0 seats are sold (c reads #{sold.(c)})")
    say.("Action: c buys")
    result = buy.(c)
    say.("Result: c got #{inspect(result)}")
    say.("Expected: seat 3, because the OK replies from a and b tell c that 2 are already sold")
    result == {:ok, 3}
  end),
  step.(3, "NoOversell", "never sell more seats than exist", fn nodes, _ ->
    :ok = Tickets.open(10, nodes)
    say.("Setup: 3 nodes, 10 seats for sale")
    say.("Action: 15 buyers at once (5 on each node) compete for the 10 seats")
    results = buy_all.(Enum.flat_map(nodes, &List.duplicate(&1, 5)))
    seats = for {:ok, seat} <- results, do: seat
    sold_out = Enum.count(results, &(&1 == :sold_out))
    say.("Result: #{length(seats)} buyers got seats #{inspect(Enum.sort(seats))}")
    say.("        #{sold_out} buyers got :sold_out")
    say.("Expected: seats 1..10 each sold exactly once, the other 5 buyers turned away")
    Enum.sort(seats) == Enum.to_list(1..10) and sold_out == 5
  end),
  step.(4, "BuyFinishes", "a buy waits for a slow node, then completes", fn [a, b, c], _ ->
    :ok = Tickets.open(1, [a, b, c])
    say.("Setup: 3 nodes, 1 seat for sale")
    :ok = :erpc.call(c, :sys, :suspend, [Tickets.Server])
    say.("Action: freeze c so it cannot reply, then a tries to buy")
    task = Task.async(fn -> buy.(a) end)

    if Task.yield(task, 1_000) == nil do
      say.("Result: after 1 s a is still waiting, because it needs an OK from c")
      say.("Action: unfreeze c")
      :ok = :erpc.call(c, :sys, :resume, [Tickets.Server])
      result = Task.await(task, 10_000)
      say.("Result: a got #{inspect(result)}")
      say.("Expected: a waits while c is frozen and gets seat 1 once c answers")
      result == {:ok, 1}
    else
      say.("Result: a finished without c's OK")
      false
    end
  end),
  step.(5, "Convergence", "all nodes end up agreeing on the count", fn [a, b, c], _ ->
    :ok = Tickets.open(2, [a, b, c])
    say.("Setup: 3 nodes, 2 seats for sale")
    say.("Action: a buys one seat, b buys one seat, c buys nothing")
    buy.(a)
    buy.(b)
    Process.sleep(500)
    [ca, cb, cc] = Enum.map([a, b, c], sold)
    say.("Result: sold count seen by a=#{ca}, b=#{cb}, c=#{cc}")
    say.("Expected: every node, including c, reports 2")
    [ca, cb, cc] == [2, 2, 2]
  end),
  step.(6, "Crashed node", "show what a dead node does", fn [a, b, c], [_, _, {pid, _}] ->
    :ok = Tickets.open(1, [a, b, c])
    say.("Setup: 3 nodes, 1 seat for sale")
    :peer.stop(pid)
    say.("Action: kill c, then a tries to buy")
    timed_out = times_out.(a)
    say.(if timed_out, do: "Result: a gave up after 10 s waiting for c's OK", else: "Result: a finished")
    [ca, cb] = Enum.map([a, b], sold)
    say.("Result: sold count seen by a=#{ca}, b=#{cb}")
    say.("Expected: a blocks (no OK from c), nothing gets sold. Safe, but stuck")
    timed_out and [ca, cb] == [0, 0]
  end),
  step.(7, "Restarted server", "show what a node that lost its memory does", fn [a, b, c], _ ->
    :ok = Tickets.open(2, [a, b, c])
    say.("Setup: 3 nodes, 2 seats for sale")
    say.("Action: a buys")
    say.("  a got #{inspect(buy.(a))}")
    wait_for.(c, 1)
    c |> :erpc.call(Process, :whereis, [Tickets.Server]) |> Process.exit(:kill)
    Process.sleep(200)
    say.("Action: crash c's server; it restarts blank (no members, count #{sold.(c)})")
    say.("Action: b tries to buy")
    timed_out = times_out.(b)
    say.(if timed_out, do: "Result: b gave up after 10 s, c ignores b because it forgot b is a member", else: "Result: b finished")
    [ca, cb] = Enum.map([a, b], sold)
    say.("Result: sold count seen by a=#{ca}, b=#{cb}")
    say.("Expected: b blocks, a and b keep the correct count of 1. Safe, but stuck")
    timed_out and [ca, cb] == [1, 1]
  end)
]

if Enum.all?(results) do
  IO.puts("All steps passed")
else
  System.halt(1)
end
