defmodule Counter.Server do
  use GenServer

  def start_link(_opts) do
    GenServer.start_link(__MODULE__, %{}, name: __MODULE__)
  end

  def increment(amount \\ 1) when is_integer(amount) and amount > 0 do
    GenServer.call(__MODULE__, {:increment, amount})
  end

  def value, do: GenServer.call(__MODULE__, :value)

  def counts, do: GenServer.call(__MODULE__, :counts)

  def merge(node, counts), do: GenServer.cast({__MODULE__, node}, {:merge, counts})

  @impl true
  def init(counts), do: {:ok, counts}

  @impl true
  def handle_call({:increment, amount}, _from, counts) do
    {:reply, :ok, Map.update(counts, Node.self(), amount, &(&1 + amount))}
  end

  def handle_call(:value, _from, counts) do
    {:reply, counts |> Map.values() |> Enum.sum(), counts}
  end

  def handle_call(:counts, _from, counts), do: {:reply, counts, counts}

  @impl true
  def handle_cast({:merge, remote}, counts) do
    {:noreply, Map.merge(counts, remote, fn _node, own, other -> max(own, other) end)}
  end
end
