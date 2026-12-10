defmodule DistributedTest do
  use ExUnit.Case

  @moduletag timeout: 60_000

  setup do
    dir = Path.join(System.tmp_dir!(), "tickets_test_#{System.unique_integer([:positive])}")
    on_exit(fn -> File.rm_rf!(dir) end)

    peers =
      for i <- 1..3, do: start_peer(:"peer#{i}_#{System.unique_integer([:positive])}", dir)

    nodes = Enum.map(peers, fn {_pid, node} -> node end)
    on_exit(fn -> Enum.each(peers, &stop_peer/1) end)
    connect_all(nodes)

    %{dir: dir, peers: peers, nodes: nodes}
  end

  test "exactly one leader is elected", %{nodes: nodes} do
    :ok = Tickets.open(3, nodes)

    leader = wait_for_leader(nodes)
    Process.sleep(500)

    assert wait_for_leader(nodes) == leader
    assert nodes |> Enum.map(&status(&1).term) |> Enum.uniq() |> length() == 1
  end

  test "more buyers than seats: every seat sold once, the rest sold out", %{nodes: nodes} do
    :ok = Tickets.open(3, nodes)

    outcomes =
      for node <- nodes, _ <- 1..4 do
        Task.async(fn -> buy(node) end)
      end
      |> Enum.map(&Task.await(&1, 15_000))

    assert outcomes |> Enum.filter(&match?({:ok, _}, &1)) |> Enum.sort() == [ok: 1, ok: 2, ok: 3]
    assert Enum.count(outcomes, &(&1 == :sold_out)) == 9
    eventually(fn -> assert sold(nodes) == [3, 3, 3] end)
  end

  test "a new leader is elected after the leader stops", %{peers: peers, nodes: nodes} do
    :ok = Tickets.open(5, nodes)
    leader = wait_for_leader(nodes)

    {:ok, 1} = buy(leader)
    {:ok, 2} = buy(leader)

    {pid, _} = Enum.find(peers, fn {_pid, node} -> node == leader end)
    stop_peer({pid, leader})
    survivors = nodes -- [leader]

    eventually(fn -> assert wait_for_leader(survivors) != leader end)

    seats = for node <- survivors, do: buy(node)
    assert Enum.sort(seats) == [ok: 3, ok: 4]
    eventually(fn -> assert sold(survivors) == [4, 4] end)
  end

  test "a cut-off leader cannot sell, and catches up after the cut heals", %{nodes: nodes} do
    :ok = Tickets.open(5, nodes)
    leader = wait_for_leader(nodes)
    majority = nodes -- [leader]

    assert buy(leader) == {:ok, 1}
    eventually(fn -> assert sold(nodes) == [1, 1, 1] end)

    cut(leader, majority)
    new_leader = eventually(fn -> assert_new_leader(majority, leader) end)

    assert buy(leader) == {:error, :timeout}
    assert buy(new_leader) == {:ok, 2}
    assert buy(hd(majority -- [new_leader])) == {:ok, 3}
    assert sold(leader) == 1
    eventually(fn -> assert sold(majority) == [3, 3] end)

    heal(leader, majority)

    eventually(fn ->
      assert sold(nodes) == [3, 3, 3]
      assert nodes |> Enum.map(&log/1) |> Enum.uniq() |> length() == 1
    end)

    assert wait_for_leader(nodes) in majority
  end

  test "a killed server restarts from disk and catches up", %{nodes: nodes} do
    :ok = Tickets.open(5, nodes)
    leader = wait_for_leader(nodes)
    [follower, other] = nodes -- [leader]

    assert buy(leader) == {:ok, 1}
    assert buy(leader) == {:ok, 2}
    eventually(fn -> assert sold(nodes) == [2, 2, 2] end)
    before = state(follower)

    cut(follower, [leader, other])
    old = server_pid(follower)
    Process.exit(old, :kill)
    eventually(fn -> assert server_pid(follower) not in [nil, old] end)

    after_restart = state(follower)
    assert after_restart.log == before.log
    assert after_restart.term >= before.term
    assert after_restart.members == before.members
    assert after_restart.capacity == 5
    assert sold(follower) == 0

    heal(follower, [leader, other])
    eventually(fn -> assert sold(nodes) == [2, 2, 2] end)
    assert buy(follower) == {:ok, 3}
    eventually(fn -> assert sold(nodes) == [3, 3, 3] end)
  end

  test "with two of three nodes down nothing sells, with one back sales resume",
       %{dir: dir, peers: peers, nodes: nodes} do
    :ok = Tickets.open(5, nodes)
    leader = wait_for_leader(nodes)
    [down1, down2] = nodes -- [leader]

    assert buy(leader) == {:ok, 1}
    eventually(fn -> assert sold(nodes) == [1, 1, 1] end)

    peers |> Enum.filter(fn {_pid, node} -> node in [down1, down2] end) |> Enum.each(&stop_peer/1)

    assert buy(leader) == {:error, :timeout}
    assert sold(leader) == 1

    back = start_peer(short_name(down1), dir)
    on_exit(fn -> stop_peer(back) end)
    connect_all([leader, down1])

    assert buy(leader) == {:ok, 3}
    eventually(fn -> assert sold([leader, down1]) == [3, 3] end)
  end

  test "a retried buy with the same id gets the same seat", %{nodes: nodes} do
    :ok = Tickets.open(5, nodes)
    leader = wait_for_leader(nodes)
    follower = hd(nodes -- [leader])
    id = make_ref()

    same_time =
      for _ <- 1..2 do
        Task.async(fn -> call_buy(leader, id) end)
      end
      |> Enum.map(&Task.await(&1, 10_000))

    assert same_time == [{:ok, 1}, {:ok, 1}]
    assert call_buy(leader, id) == {:ok, 1}
    assert call_buy(follower, id) == {:error, :not_leader}
    assert buy(leader) == {:ok, 2}
    eventually(fn -> assert sold(nodes) == [2, 2, 2] end)
  end

  defp assert_new_leader(nodes, old) do
    leader = wait_for_leader(nodes)
    assert leader != old
    leader
  end

  defp call_buy(node, id),
    do: :erpc.call(node, GenServer, :call, [{Tickets.Server, node}, {:buy, id}, 5_000])

  defp buy(node), do: :erpc.call(node, Tickets, :buy, [], 15_000)

  defp sold(nodes) when is_list(nodes), do: Enum.map(nodes, &sold/1)
  defp sold(node), do: :erpc.call(node, Tickets, :sold, [])

  defp status(node), do: :erpc.call(node, Tickets, :status, [])
  defp state(node), do: :erpc.call(node, :sys, :get_state, [Tickets.Server])
  defp log(node), do: state(node).log
  defp server_pid(node), do: :erpc.call(node, Process, :whereis, [Tickets.Server])

  defp wait_for_leader(nodes) do
    eventually(fn ->
      statuses = Enum.map(nodes, &status/1)
      leaders = for {node, %{role: :leader}} <- Enum.zip(nodes, statuses), do: node
      assert [leader] = leaders
      assert Enum.all?(statuses, &(&1.leader == leader))
      leader
    end)
  end

  defp cut(node, others) do
    Enum.each(others, &:erpc.call(node, Node, :disconnect, [&1]))

    eventually(fn ->
      assert :erpc.call(node, Node, :list, []) |> Enum.all?(&(&1 not in others))
    end)
  end

  defp heal(node, others), do: Enum.each(others, &:erpc.call(node, Node, :connect, [&1]))

  defp connect_all(nodes) do
    for a <- nodes, b <- nodes, a != b, do: true = :erpc.call(a, Node, :connect, [b])
  end

  defp short_name(node),
    do: node |> Atom.to_string() |> String.split("@") |> hd() |> String.to_atom()

  defp start_peer(name, dir) do
    args =
      [
        ~c"-setcookie",
        Atom.to_charlist(Node.get_cookie()),
        ~c"-kernel",
        ~c"dist_auto_connect",
        ~c"never",
        ~c"-kernel",
        ~c"prevent_overlapping_partitions",
        ~c"false"
      ] ++ code_paths()

    {:ok, pid, node} =
      :peer.start_link(%{name: name, host: ~c"localhost", connection: 0, args: args})

    :ok = :erpc.call(node, Application, :put_env, [:tickets, :data_dir, dir])

    :ok = :erpc.call(node, Application, :put_env, [:logger, :level, :error])
    {:ok, _apps} = :erpc.call(node, Application, :ensure_all_started, [:tickets])
    {pid, node}
  end

  defp stop_peer({pid, node}) do
    try do
      :peer.stop(pid)
    catch
      :exit, _ -> :ok
    end

    eventually(fn -> refute node in Node.list() end)
  end

  defp code_paths, do: Enum.flat_map(:code.get_path(), &[~c"-pa", &1])

  defp eventually(assertion, retries \\ 50) do
    assertion.()
  rescue
    e in [ExUnit.AssertionError, MatchError] ->
      if retries == 0, do: reraise(e, __STACKTRACE__)
      Process.sleep(100)
      eventually(assertion, retries - 1)
  end
end
