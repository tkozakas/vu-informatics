defmodule Tickets do
  @buy_deadline 5_000
  @buy_call_timeout 1_000
  @retry_pause 50

  # Sends members and capacity to every node and checks they all answered :ok.
  def open(capacity, nodes \\ [Node.self() | Node.list()]) do
    nodes
    |> :erpc.multicall(Tickets.Server, :configure, [Enum.sort(nodes), capacity])
    |> Enum.each(fn {:ok, :ok} -> :ok end)
  end

  # Buys one seat with a unique id and a 5 second deadline.
  def buy do
    deadline = System.monotonic_time(:millisecond) + @buy_deadline
    buy(make_ref(), deadline)
  end

  defdelegate sold(), to: Tickets.Server
  defdelegate leader(), to: Tickets.Server
  defdelegate status(), to: Tickets.Server

  # Retries until a seat, sold out, or the deadline.
  defp buy(id, deadline) do
    case try_buy(id) do
      {:ok, seat} ->
        {:ok, seat}

      :sold_out ->
        :sold_out

      :retry ->
        if System.monotonic_time(:millisecond) >= deadline do
          {:error, :timeout}
        else
          Process.sleep(@retry_pause)
          buy(id, deadline)
        end
    end
  end

  # One try: find the leader and ask it to sell.
  defp try_buy(id) do
    case leader() do
      nil -> :retry
      node -> call_leader(node, id)
    end
  catch
    :exit, _ -> :retry
  end

  # Calls the leader with a 1 second timeout.
  defp call_leader(node, id) do
    case GenServer.call({Tickets.Server, node}, {:buy, id}, @buy_call_timeout) do
      {:error, :not_leader} -> :retry
      reply -> reply
    end
  end
end
