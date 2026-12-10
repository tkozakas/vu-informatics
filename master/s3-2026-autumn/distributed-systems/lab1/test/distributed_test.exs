defmodule DistributedTest do
  use ExUnit.Case

  @moduletag timeout: 30_000

  setup do
    :sys.replace_state(Counter.Server, fn _ -> %{} end)
    peers = for i <- 1..3, do: start_peer(:"peer#{i}_#{System.unique_integer([:positive])}")
    on_exit(fn -> Enum.each(peers, &stop_peer/1) end)
    %{peers: peers, nodes: Enum.map(peers, fn {_pid, node} -> node end)}
  end

  defp stop_peer({pid, node}) do
    try do
      :peer.stop(pid)
    catch
      :exit, _ -> :ok
    end

    eventually(fn -> refute node in Node.list() end)
  end

  test "increments on different nodes converge to the same value", %{nodes: nodes} do
    [n1, n2, n3] = nodes
    :rpc.call(n1, Counter, :increment, [1])
    :rpc.call(n2, Counter, :increment, [2])
    :rpc.call(n3, Counter, :increment, [3])

    eventually(fn ->
      assert Enum.map(nodes, &:rpc.call(&1, Counter, :value, [])) == [6, 6, 6]
    end)
  end

  test "a crashed server is restarted by its supervisor and recovers state from peers",
       %{nodes: [n1 | _] = nodes} do
    :rpc.call(n1, Counter, :increment, [5])

    eventually(fn ->
      assert Enum.map(nodes, &:rpc.call(&1, Counter, :value, [])) == [5, 5, 5]
    end)

    :rpc.call(n1, Process, :exit, [:rpc.call(n1, Process, :whereis, [Counter.Server]), :kill])

    eventually(fn ->
      assert Enum.map(nodes, &:rpc.call(&1, Counter, :value, [])) == [5, 5, 5]
    end)
  end

  test "value on any replica never exceeds the true total", %{nodes: nodes} do
    for node <- nodes, _ <- 1..5, do: :rpc.call(node, Counter, :increment, [1])

    values = Enum.map(nodes, &:rpc.call(&1, Counter, :value, []))
    assert Enum.all?(values, &(&1 <= 15))

    eventually(fn ->
      assert Enum.map(nodes, &:rpc.call(&1, Counter, :value, [])) == [15, 15, 15]
    end)
  end

  defp start_peer(name) do
    {:ok, pid, node} =
      :peer.start_link(%{
        name: name,
        host: ~c"localhost",
        args: [~c"-setcookie", Atom.to_charlist(Node.get_cookie())] ++ code_paths()
      })

    {:ok, _apps} = :erpc.call(node, Application, :ensure_all_started, [:counter])
    {pid, node}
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
