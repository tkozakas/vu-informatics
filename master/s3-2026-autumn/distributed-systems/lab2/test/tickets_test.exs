defmodule TicketsTest do
  use ExUnit.Case

  test "a single node sells its seats in order and then sells out" do
    :ok = Tickets.open(2, [Node.self()])

    assert Tickets.buy() == {:ok, 1}
    assert Tickets.buy() == {:ok, 2}
    assert Tickets.buy() == :sold_out

    assert Tickets.sold() == 2
  end
end
