defmodule DistributedTest do
  use ExUnit.Case

  @moduletag timeout: 30_000

  setup do
    peers = for i <- 1..3, do: start_peer(:"peer#{i}_#{System.unique_integer([:positive])}")
    on_exit(fn -> Enum.each(peers, &stop_peer/1) end)
    %{peers: peers, nodes: Enum.map(peers, fn {_pid, node} -> node end)}
  end

  test "the last seat goes to exactly one buyer", %{nodes: nodes} do
    :ok = Tickets.open(1, nodes)

    outcomes =
      nodes
      |> Enum.map(fn node -> Task.async(fn -> buy(node) end) end)
      |> Enum.map(&Task.await(&1, 10_000))

    assert Enum.sort(outcomes) == [:sold_out, :sold_out, {:ok, 1}]
    eventually(fn -> assert sold(nodes) == [1, 1, 1] end)
  end

  test "every seat is sold exactly once", %{nodes: nodes} do
    :ok = Tickets.open(10, nodes)

    outcomes =
      for node <- nodes, _ <- 1..5 do
        Task.async(fn -> buy(node) end)
      end
      |> Enum.map(&Task.await(&1, 10_000))

    assert outcomes |> Enum.filter(&match?({:ok, _}, &1)) |> Enum.sort() ==
             Enum.map(1..10, &{:ok, &1})

    assert Enum.count(outcomes, &(&1 == :sold_out)) == 5
    eventually(fn -> assert sold(nodes) == [10, 10, 10] end)
  end

  test "a node with an old count still sells the right seat", %{nodes: [n1, n2, n3] = nodes} do
    :ok = Tickets.open(3, nodes)

    assert buy(n1) == {:ok, 1}
    assert buy(n2) == {:ok, 2}
    eventually(fn -> assert sold(n3) == 2 end)

    :erpc.call(n3, Code, :eval_string, ["Tickets.Server |> :sys.replace_state(&%{&1 | sold: 0})"])
    assert sold(n3) == 0

    assert buy(n3) == {:ok, 3}
    eventually(fn -> assert sold(nodes) == [3, 3, 3] end)
  end

  test "a slow node delays sales but nothing is oversold", %{nodes: [n1, n2, n3] = nodes} do
    :ok = Tickets.open(1, nodes)
    :ok = :erpc.call(n3, :sys, :suspend, [Tickets.Server])

    task = Task.async(fn -> buy(n1) end)

    assert Task.yield(task, 500) == nil
    assert sold(n1) == 0
    assert sold(n2) == 0

    :ok = :erpc.call(n3, :sys, :resume, [Tickets.Server])

    assert Task.await(task, 5_000) == {:ok, 1}
  end

  test "a crashed node stops sales but nothing is oversold",
       %{peers: [_, _, {pid3, _}], nodes: [n1, n2, _] = nodes} do
    :ok = Tickets.open(1, nodes)
    :ok = :peer.stop(pid3)

    task = Task.async(fn -> buy(n1) end)

    assert Task.yield(task, 1_000) == nil
    assert Task.shutdown(task, :brutal_kill) == nil

    assert sold(n1) == 0
    assert sold(n2) == 0
  end

  test "a restarted server stops sales but nothing is oversold", %{nodes: [n1, n2, n3] = nodes} do
    :ok = Tickets.open(2, nodes)
    assert buy(n1) == {:ok, 1}
    eventually(fn -> assert sold(nodes) == [1, 1, 1] end)

    old = :erpc.call(n3, Process, :whereis, [Tickets.Server])
    Process.exit(old, :kill)

    eventually(fn ->
      assert :erpc.call(n3, Process, :whereis, [Tickets.Server]) not in [nil, old]
    end)

    task = Task.async(fn -> buy(n2) end)

    assert Task.yield(task, 1_000) == nil
    assert Task.shutdown(task, :brutal_kill) == nil

    assert sold(nodes) == [1, 1, 0]
  end

  defp buy(node), do: :erpc.call(node, Tickets, :buy, [], 10_000)

  defp sold(nodes) when is_list(nodes), do: Enum.map(nodes, &sold/1)
  defp sold(node), do: :erpc.call(node, Tickets, :sold, [])

  defp start_peer(name) do
    {:ok, pid, node} =
      :peer.start_link(%{
        name: name,
        host: ~c"localhost",
        args: [~c"-setcookie", Atom.to_charlist(Node.get_cookie())] ++ code_paths()
      })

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
    e in ExUnit.AssertionError ->
      if retries == 0, do: reraise(e, __STACKTRACE__)
      Process.sleep(100)
      eventually(assertion, retries - 1)
  end
end
