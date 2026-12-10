defmodule CounterTest do
  use ExUnit.Case

  setup do
    :sys.replace_state(Counter.Server, fn _ -> %{} end)
    :ok
  end

  test "starts at zero" do
    assert Counter.value() == 0
  end

  test "increment adds to own node entry" do
    Counter.increment()
    Counter.increment(4)
    assert Counter.value() == 5
    assert Counter.counts() == %{Node.self() => 5}
  end

  test "merge takes per-node maximum" do
    Counter.increment(3)
    Counter.Server.merge(Node.self(), %{Node.self() => 1, other: 7})
    assert Counter.counts() == %{Node.self() => 3, other: 7}
    assert Counter.value() == 10
  end

  test "merge is idempotent" do
    Counter.increment(2)
    counts = Counter.counts()
    Counter.Server.merge(Node.self(), counts)
    Counter.Server.merge(Node.self(), counts)
    assert Counter.counts() == counts
  end
end
