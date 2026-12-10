System.cmd("epmd", ["-daemon"])
Node.start(:demo@localhost, :shortnames)
Node.set_cookie(:tickets_demo)

call = fn node, module, fun, args -> :erpc.call(node, module, fun, args, 15_000) end
name = fn node -> Map.fetch!(Process.get(:names), node) end

short = fn text ->
  Enum.reduce(Process.get(:names), text, fn {node, name}, acc ->
    String.replace(acc, inspect(node), ":#{name}")
  end)
end

show = fn node, code, result ->
  IO.puts("iex(#{name.(node)})> #{short.(code)}")
  IO.puts(short.(inspect(result)))
  result
end

iex = fn node, code, fun ->
  IO.write("iex(#{name.(node)})> #{short.(code)}\n")
  result = fun.()
  IO.puts(short.(inspect(result)))
  result
end

note = fn text -> IO.puts("# #{text}") end

open = fn node, capacity, nodes ->
  iex.(node, "Tickets.open(#{capacity})", fn -> call.(node, Tickets, :open, [capacity, nodes]) end)
end

buy = fn node -> iex.(node, "Tickets.buy()", fn -> call.(node, Tickets, :buy, []) end) end
sold = fn node -> iex.(node, "Tickets.sold()", fn -> call.(node, Tickets, :sold, []) end) end

leader = fn node ->
  iex.(node, "Tickets.leader()", fn -> call.(node, Tickets, :leader, []) end)
end

status = fn node ->
  iex.(node, "Tickets.status()", fn -> call.(node, Tickets, :status, []) end)
end

disconnect = fn node, other ->
  iex.(node, "Node.disconnect(#{inspect(other)})", fn ->
    call.(node, Node, :disconnect, [other])
  end)
end

connect = fn node, other ->
  iex.(node, "Node.connect(#{inspect(other)})", fn -> call.(node, Node, :connect, [other]) end)
end

quiet_sold = fn node -> call.(node, Tickets, :sold, []) end
quiet_log = fn node -> call.(node, :sys, :get_state, [Tickets.Server]).log end

eventually = fn fun ->
  Enum.any?(1..50, fn _ ->
    Process.sleep(100)

    try do
      fun.()
    catch
      _, _ -> false
    end
  end)
end

stable_leader = fn nodes ->
  Enum.find_value(1..50, fn _ ->
    Process.sleep(100)
    statuses = Enum.map(nodes, &call.(&1, Tickets, :status, []))
    leaders = for {node, %{role: :leader}} <- Enum.zip(nodes, statuses), do: node

    case leaders do
      [leader] -> if Enum.all?(statuses, &(&1.leader == leader)), do: leader
      _ -> nil
    end
  end)
end

start_peer = fn name, dir ->
  paths = Enum.flat_map(:code.get_path(), &[~c"-pa", &1])

  args =
    [
      ~c"-setcookie",
      Atom.to_charlist(Node.get_cookie()),
      ~c"-kernel",
      ~c"dist_auto_connect",
      ~c"never",
      ~c"-kernel",
      ~c"prevent_overlapping_partitions",
      ~c"false",
      ~c"-kernel",
      ~c"logger_level",
      ~c"error"
    ] ++ paths

  {:ok, pid, node} =
    :peer.start_link(%{name: name, host: ~c"localhost", connection: 0, args: args})

  :ok = :erpc.call(node, Application, :put_env, [:tickets, :data_dir, dir])

  :ok = :erpc.call(node, Application, :put_env, [:logger, :level, :error])
  {:ok, _} = :erpc.call(node, Application, :ensure_all_started, [:tickets])
  {pid, node}
end

stop_peer = fn {pid, _node} ->
  try do
    :peer.stop(pid)
  catch
    :exit, _ -> :ok
  end
end

crash = fn peers, node ->
  note.("Ctrl+C twice in #{name.(node)}'s terminal")
  stop_peer.(Enum.find(peers, fn {_pid, peer} -> peer == node end))
end

step = fn number, title, fun ->
  IO.puts("\n# #{number}. #{title}")
  id = System.unique_integer([:positive])
  dir = Path.join(System.tmp_dir!(), "tickets_demo_#{id}")
  peers = for i <- 1..3, do: start_peer.(:"demo#{i}_#{id}", dir)
  nodes = Enum.map(peers, fn {_pid, node} -> node end)
  Process.put(:names, Map.new(Enum.zip(nodes, [:a, :b, :c])))
  for a <- nodes, b <- nodes, a != b, do: :erpc.call(a, Node, :connect, [b])
  note.("a, b and c are running and connected")

  holds =
    try do
      fun.(nodes, peers, dir)
    after
      Enum.each(peers, stop_peer)
      File.rm_rf!(dir)
    end

  unless holds, do: IO.puts("# FAIL")
  holds
end

name_of = fn node -> node |> Atom.to_string() |> String.split("@") |> hd() |> String.to_atom() end

results = [
  step.(1, "Election, then sales on every node", fn [a | _] = nodes, _, _ ->
    open.(a, 3, nodes)
    stable_leader.(nodes)
    statuses = Enum.map(nodes, status)
    roles = statuses |> Enum.map(& &1.role) |> Enum.sort()
    note.("a, b and c press Enter at the same moment")

    results =
      nodes
      |> Enum.map(&Task.async(fn -> call.(&1, Tickets, :buy, []) end))
      |> Task.await_many(15_000)

    Enum.zip_with(nodes, results, &show.(&1, "Tickets.buy()", &2))
    eventually.(fn -> Enum.map(nodes, quiet_sold) == [3, 3, 3] end)
    sales = sold.(a)
    last = buy.(a)

    roles == [:follower, :follower, :leader] and Enum.sort(results) == [ok: 1, ok: 2, ok: 3] and
      sales == 3 and last == :sold_out
  end),
  step.(2, "Leader crash", fn [a | _] = nodes, peers, _ ->
    open.(a, 5, nodes)
    old = stable_leader.(nodes)
    leader.(a)
    first = [buy.(old), buy.(old)]
    crash.(peers, old)
    survivors = nodes -- [old]
    stable_leader.(survivors)
    new = leader.(hd(survivors))
    later = Enum.map(survivors, buy)

    first == [ok: 1, ok: 2] and new in survivors and Enum.sort(later) == [ok: 3, ok: 4]
  end),
  step.(3, "Server restarts from disk", fn [a | _] = nodes, _, _ ->
    open.(a, 5, nodes)
    current = stable_leader.(nodes)
    [follower, other] = nodes -- [current]
    leader.(a)
    first = [buy.(current), buy.(current)]
    eventually.(fn -> Enum.map(nodes, quiet_sold) == [2, 2, 2] end)
    log_before = quiet_log.(follower)
    before = status.(follower)
    Enum.each([current, other], &disconnect.(follower, &1))
    old_pid = call.(follower, Process, :whereis, [Tickets.Server])

    iex.(follower, "Process.exit(Process.whereis(Tickets.Server), :kill)", fn ->
      call.(follower, Process, :exit, [old_pid, :kill])
    end)

    eventually.(fn ->
      call.(follower, Process, :whereis, [Tickets.Server]) not in [nil, old_pid]
    end)

    note.("the supervisor restarted the server, it loaded its file")
    restarted = status.(follower)
    log_after = quiet_log.(follower)
    Enum.each([current, other], &connect.(follower, &1))
    caught_up = eventually.(fn -> quiet_sold.(follower) == 2 end)
    final = sold.(follower)

    first == [ok: 1, ok: 2] and log_after == log_before and
      restarted.log_length == before.log_length and restarted.term >= before.term and
      restarted.sold == 0 and caught_up and final == 2
  end),
  step.(4, "Majority lost, then one node back", fn [a | _] = nodes, peers, dir ->
    open.(a, 5, nodes)
    current = stable_leader.(nodes)
    [down, gone] = nodes -- [current]
    leader.(a)
    first = buy.(current)
    eventually.(fn -> Enum.map(nodes, quiet_sold) == [1, 1, 1] end)
    crash.(peers, down)
    crash.(peers, gone)
    stuck = buy.(current)
    still = sold.(current)
    note.("start #{name.(down)} again: iex --sname #{name.(down)} --cookie demo -S mix")
    back = start_peer.(name_of.(down), dir)
    connect.(current, down)
    resumed = buy.(current)
    note.("seat 2 went to the buy that timed out: it committed once #{name.(down)} was back")
    stop_peer.(back)

    first == {:ok, 1} and stuck == {:error, :timeout} and still == 1 and resumed == {:ok, 3}
  end)
]

if Enum.all?(results) do
  IO.puts("\nAll steps passed")
else
  System.halt(1)
end
