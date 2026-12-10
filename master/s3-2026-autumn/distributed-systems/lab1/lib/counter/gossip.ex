defmodule Counter.Gossip do
  use GenServer

  @interval 50

  def start_link(_opts) do
    GenServer.start_link(__MODULE__, nil, name: __MODULE__)
  end

  @impl true
  def init(nil) do
    schedule()
    {:ok, nil}
  end

  @impl true
  def handle_info(:gossip, state) do
    counts = Counter.Server.counts()
    Enum.each(Node.list(), &Counter.Server.merge(&1, counts))
    schedule()
    {:noreply, state}
  end

  defp schedule, do: Process.send_after(self(), :gossip, @interval)
end
