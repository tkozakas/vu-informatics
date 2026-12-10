defmodule Tickets.Server do
  use GenServer

  # Starts the singleton server registered under the module name.
  def start_link(_opts) do
    GenServer.start_link(__MODULE__, nil, name: __MODULE__)
  end

  # Resets this node's state with the given cluster members and seat capacity.
  def configure(members, capacity) do
    GenServer.call(__MODULE__, {:configure, members, capacity})
  end

  # Blocks until this node enters the critical section and tries to sell one seat.
  def buy, do: GenServer.call(__MODULE__, :buy)

  # Returns the number of seats this node knows have been sold.
  def sold, do: GenServer.call(__MODULE__, :sold)

  @impl true
  # Starts as a single-node cluster with zero capacity until configured.
  def init(nil), do: {:ok, new([Node.self()], 0)}

  @impl true
  # Replaces the state with a fresh configuration.
  def handle_call({:configure, members, capacity}, _from, _state) do
    {:reply, :ok, new(members, capacity)}
  end

  # Replies with the locally known sold count.
  def handle_call(:sold, _from, state), do: {:reply, state.sold, state}

  # Queues the caller and requests the critical section if no request is pending.
  def handle_call(:buy, from, state) do
    state = %{state | buyers: :queue.in(from, state.buyers)}
    {:noreply, if(state.request, do: state, else: ask(state))}
  end

  @impl true
  # Ricart-Agrawala: defers a peer's request if ours has priority, otherwise replies OK.
  def handle_cast({:request, ts, node}, state) do
    state = %{state | clock: max(state.clock, ts)}

    cond do
      node not in state.members ->
        {:noreply, state}

      state.request && state.request < {ts, node} ->
        {:noreply, %{state | deferred: MapSet.put(state.deferred, node)}}

      true ->
        send_ok(node, state.sold)
        {:noreply, state}
    end
  end

  # Records a peer's OK and sold count, then enters the critical section if all have answered.
  def handle_cast({:ok, node, sold}, state) do
    state = %{state | sold: max(state.sold, sold), oks: MapSet.put(state.oks, node)}
    {:noreply, hold(state)}
  end

  # Updates the sold count broadcast by a peer leaving the critical section.
  def handle_cast({:sold, sold}, state) do
    {:noreply, %{state | sold: max(state.sold, sold)}}
  end

  # Builds the initial server state.
  defp new(members, capacity) do
    %{
      # all nodes in the sale
      members: members,
      # total seats in system
      capacity: capacity,
      # Lamport clock for ordering
      clock: 0,
      # my {clock, node} or nil
      request: nil,
      # nodes that answered OK
      oks: MapSet.new(),
      # nodes I make wait
      deferred: MapSet.new(),
      # seats sold system-wide
      sold: 0,
      # local callers awaiting reply
      buyers: :queue.new()
    }
  end

  # Lists all members except this node.
  defp others(state), do: state.members -- [Node.self()]

  # Bumps the Lamport clock and broadcasts a timestamped request to all peers.
  defp ask(state) do
    clock = state.clock + 1
    state = %{state | clock: clock, request: {clock, Node.self()}, oks: MapSet.new()}

    for member <- others(state) do
      GenServer.cast({__MODULE__, member}, {:request, clock, Node.self()})
    end

    hold(state)
  end

  # Does nothing when there is no pending request.
  defp hold(%{request: nil} = state), do: state

  # Once every peer has replied OK, serves the next buyer, releases, and re-requests if more wait.
  defp hold(state) do
    if MapSet.equal?(state.oks, MapSet.new(others(state))) do
      {{:value, buyer}, buyers} = :queue.out(state.buyers)
      {outcome, state} = sell(%{state | buyers: buyers})
      state = release(state)
      GenServer.reply(buyer, outcome)
      if :queue.is_empty(state.buyers), do: state, else: ask(state)
    else
      state
    end
  end

  # Sells a seat while capacity remains.
  defp sell(%{sold: sold, capacity: capacity} = state) when sold < capacity do
    {{:ok, sold + 1}, %{state | sold: sold + 1}}
  end

  # Reports sold out when capacity is reached.
  defp sell(state), do: {:sold_out, state}

  # Leaves the critical section: answers deferred peers and broadcasts the new sold count.
  defp release(state) do
    for node <- state.deferred, do: send_ok(node, state.sold)

    for node <- others(state), node not in state.deferred do
      GenServer.cast({__MODULE__, node}, {:sold, state.sold})
    end

    %{state | deferred: MapSet.new(), oks: MapSet.new(), request: nil}
  end

  # Sends an OK reply carrying our sold count to a peer.
  defp send_ok(node, sold) do
    GenServer.cast({__MODULE__, node}, {:ok, Node.self(), sold})
  end
end
