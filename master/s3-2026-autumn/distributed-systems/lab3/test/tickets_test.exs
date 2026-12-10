defmodule TicketsTest do
  use ExUnit.Case

  test "a single node sells its seats in order and then sells out" do
    :ok = Tickets.open(2, [Node.self()])

    assert Tickets.buy() == {:ok, 1}
    assert Tickets.buy() == {:ok, 2}
    assert Tickets.buy() == :sold_out

    assert Tickets.sold() == 2
  end

  test "a restarted single node keeps its sales" do
    :ok = Tickets.open(2, [Node.self()])
    assert Tickets.buy() == {:ok, 1}

    old = Process.whereis(Tickets.Server)
    Process.exit(old, :kill)
    wait_until(fn -> Process.whereis(Tickets.Server) not in [nil, old] end)

    assert Tickets.buy() == {:ok, 2}
    assert Tickets.buy() == :sold_out
    assert Tickets.sold() == 2
  end

  defp wait_until(condition) do
    unless condition.() do
      Process.sleep(10)
      wait_until(condition)
    end
  end
end
