defmodule Tickets do
  # Configures every node in the cluster with the same sorted member list and capacity.
  def open(capacity, nodes \\ [Node.self() | Node.list()]) do
    nodes
    |> :erpc.multicall(Tickets.Server, :configure, [Enum.sort(nodes), capacity])
    |> Enum.each(fn {:ok, :ok} -> :ok end)
  end

  # Buys one ticket via the local server.
  defdelegate buy(), to: Tickets.Server
  # Returns the locally known sold count.
  defdelegate sold(), to: Tickets.Server
end
