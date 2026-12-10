defmodule Tickets.Server do
  use GenServer

  alias Tickets.Storage

  @heartbeat 50
  @election_min 150
  @election_spread 150

  # Starts the server under the name Tickets.Server on this node.
  def start_link(_args), do: GenServer.start_link(__MODULE__, nil, name: __MODULE__)

  # Sets members and capacity on this node (called by Tickets.open).
  def configure(members, capacity),
    do: GenServer.call(__MODULE__, {:configure, members, capacity})

  # Sold seats, the known leader, and a status map of this node.
  def sold, do: GenServer.call(__MODULE__, :sold)
  def leader, do: GenServer.call(__MODULE__, :leader)
  def status, do: GenServer.call(__MODULE__, :status)

  # On start, reloads the saved state from disk or starts empty.
  @impl true
  def init(nil) do
    case Storage.load() do
      {:ok, saved} -> {:ok, blank() |> Map.merge(saved) |> reset_election_timer()}
      :none -> {:ok, blank()}
    end
  end

  # Resets the node to a clean state with new members and capacity.
  @impl true
  def handle_call({:configure, members, capacity}, _from, state) do
    reply_all(state.waiting, {:error, :not_leader})

    state =
      %{blank() | members: members, capacity: capacity, timer: state.timer}
      |> save()
      |> reset_election_timer()

    {:reply, :ok, state}
  end

  # Leader: adds the sale to the log and answers once a majority stored it.
  def handle_call({:buy, id}, from, %{role: :leader} = state) do
    state = %{state | waiting: [{from, id} | state.waiting]}
    state = if needs_entry?(state, id), do: append_sale(state, id), else: state
    {:noreply, commit_and_answer(state)}
  end

  # Not the leader: tells the buyer to retry elsewhere.
  def handle_call({:buy, _id}, _from, state), do: {:reply, {:error, :not_leader}, state}
  def handle_call(:sold, _from, state), do: {:reply, sold(state), state}
  def handle_call(:leader, _from, state), do: {:reply, state.leader, state}

  # Returns role, term, leader, log length, commit and sold.
  def handle_call(:status, _from, state) do
    status = %{
      role: state.role,
      term: state.term,
      leader: state.leader,
      log_length: length(state.log),
      commit: state.commit,
      sold: sold(state)
    }

    {:reply, status, state}
  end

  # Every message from another node enters here, ignored until configured.
  @impl true
  def handle_cast(_message, %{members: []} = state), do: {:noreply, state}

  def handle_cast(message, state) do
    state = observe_term(state, elem(message, 1))
    {:noreply, handle_message(message, state)}
  end

  # Election timeout: start an election.
  @impl true
  def handle_info({:timeout, timer, :election}, %{timer: timer} = state),
    do: {:noreply, start_election(state)}

  # Heartbeat timer: send the log to everyone again.
  def handle_info({:timeout, timer, :heartbeat}, %{timer: timer} = state) do
    state = state |> broadcast_append() |> start_timer(:heartbeat, @heartbeat)
    {:noreply, state}
  end

  # Ignores old timers and unknown messages.
  def handle_info(_message, state), do: {:noreply, state}

  # Empty state: what a node knows before configure or after a restart.
  defp blank do
    %{
      members: [],
      capacity: 0,
      term: 0,
      voted_for: nil,
      log: [],
      role: :follower,
      leader: nil,
      votes: MapSet.new(),
      commit: 0,
      acked: %{},
      waiting: [],
      timer: nil
    }
  end

  # A candidate asks for my vote in this term.
  defp handle_message({:ask_vote, term, candidate, last_term, length}, %{term: term} = state) do
    if grant_vote?(state, candidate, last_term, length) do
      state = %{state | voted_for: candidate} |> save()
      send_to(candidate, {:vote, term, node()})
      reset_election_timer(state)
    else
      state
    end
  end

  # A vote for me: become leader once a majority voted.
  defp handle_message({:vote, term, voter}, %{term: term, role: :candidate} = state) do
    state = %{state | votes: MapSet.put(state.votes, voter)}
    if MapSet.size(state.votes) >= majority(state), do: become_leader(state), else: state
  end

  # Heartbeat from the leader: copy its log and reply with my log length.
  defp handle_message({:append, term, leader, log, commit}, %{term: term} = state) do
    state =
      %{state | role: :follower, leader: leader, log: log, commit: max(state.commit, commit)}
      |> save()

    send_to(leader, {:appended, term, node(), length(log)})
    reset_election_timer(state)
  end

  # Heartbeat from an old leader: reply with my newer term.
  defp handle_message({:append, _old_term, leader, _log, _commit}, state) do
    send_to(leader, {:appended, state.term, node(), length(state.log)})
    state
  end

  # A follower stored the log up to this length: try to commit.
  defp handle_message({:appended, term, follower, length}, %{term: term, role: :leader} = state) do
    commit_and_answer(%{state | acked: Map.put(state.acked, follower, length)})
  end

  # Drops messages from old terms.
  defp handle_message(_stale_or_irrelevant, state), do: state

  # A higher term seen: become a follower in that term.
  defp observe_term(%{term: mine} = state, term) when term > mine do
    reply_all(state.waiting, {:error, :not_leader})
    was_leader = state.role == :leader

    state =
      %{
        state
        | term: term,
          voted_for: nil,
          role: :follower,
          leader: nil,
          votes: MapSet.new(),
          acked: %{},
          waiting: []
      }
      |> save()

    if was_leader, do: reset_election_timer(state), else: state
  end

  defp observe_term(state, _term), do: state

  # New term, vote for myself, ask the others for votes.
  defp start_election(state) do
    state =
      %{
        state
        | term: state.term + 1,
          role: :candidate,
          leader: nil,
          voted_for: node(),
          votes: MapSet.new([node()])
      }
      |> save()
      |> reset_election_timer()

    for member <- others(state) do
      send_to(member, {:ask_vote, state.term, node(), last_term(state.log), length(state.log)})
    end

    if MapSet.size(state.votes) >= majority(state), do: become_leader(state), else: state
  end

  # Vote only once per term and only for a log at least as new as mine.
  defp grant_vote?(state, candidate, last_term, length) do
    state.voted_for in [nil, candidate] and
      {last_term, length} >= {last_term(state.log), length(state.log)}
  end

  # Become leader, add a no-op entry and start heartbeats.
  defp become_leader(state) do
    %{state | role: :leader, leader: node(), acked: %{}, log: state.log ++ [{state.term, :noop}]}
    |> save()
    |> broadcast_append()
    |> start_timer(:heartbeat, @heartbeat)
    |> commit_and_answer()
  end

  # True if this id has no entry yet and seats are left.
  defp needs_entry?(state, id) do
    not List.keymember?(state.log, id, 1) and sales(state.log) < state.capacity
  end

  # Adds a sale entry, saves it and sends the log to everyone.
  defp append_sale(state, id) do
    %{state | log: state.log ++ [{state.term, id}]} |> save() |> broadcast_append()
  end

  # Sends my whole log and commit index to every other member.
  defp broadcast_append(state) do
    for member <- others(state) do
      send_to(member, {:append, state.term, node(), state.log, state.commit})
    end

    state
  end

  # Moves the commit forward, then answers waiting buyers.
  defp commit_and_answer(state), do: state |> advance_commit() |> answer_waiting()

  # Commits up to the length a majority has stored, only for current-term entries.
  defp advance_commit(state) do
    stored =
      [length(state.log) | Map.values(state.acked)]
      |> Enum.sort(:desc)
      |> Enum.at(majority(state) - 1)

    if stored && stored > state.commit && term_at(state.log, stored) == state.term do
      %{state | commit: stored}
    else
      state
    end
  end

  # Replies to buyers whose entry is committed or who got sold out.
  defp answer_waiting(state) do
    waiting =
      Enum.flat_map(state.waiting, fn {from, id} = buyer ->
        case reply_for(state, id) do
          nil ->
            [buyer]

          reply ->
            GenServer.reply(from, reply)
            []
        end
      end)

    %{state | waiting: waiting}
  end

  # Answer for one buyer: its seat, sold out, or nil to keep waiting.
  defp reply_for(state, id) do
    case find_seat(state.log, id) do
      {seat, index} when index <= state.commit -> {:ok, seat}
      {_seat, _index} -> nil
      nil -> if all_sales_committed?(state) and sales(state.log) >= state.capacity, do: :sold_out
    end
  end

  # Seat number = count of sale entries up to this id, plus its log index.
  defp find_seat(log, id), do: find_seat(log, id, 1, 0)

  defp find_seat([], _id, _index, _seats), do: nil
  defp find_seat([{_, id} | _rest], id, index, seats), do: {seats + 1, index}
  defp find_seat([{_, :noop} | rest], id, index, seats), do: find_seat(rest, id, index + 1, seats)
  defp find_seat([_sale | rest], id, index, seats), do: find_seat(rest, id, index + 1, seats + 1)

  # True if every sale in the log is committed.
  defp all_sales_committed?(state), do: sold(state) == sales(state.log)

  # Committed sales, and all sales in a log.
  defp sold(state), do: state.log |> Enum.take(state.commit) |> sales()
  defp sales(log), do: Enum.count(log, fn {_term, id} -> id != :noop end)

  # Term of the last entry, 0 for an empty log.
  defp last_term([]), do: 0
  defp last_term(log), do: log |> List.last() |> elem(0)

  # Term of the entry at a 1-based index.
  defp term_at(log, index), do: log |> Enum.at(index - 1) |> elem(0)

  # Votes or copies needed: more than half of the members.
  defp majority(state), do: div(length(state.members), 2) + 1
  # Members except me.
  defp others(state), do: state.members -- [node()]
  # Sends a message to the server on another node without waiting.
  defp send_to(member, message), do: GenServer.cast({__MODULE__, member}, message)

  # Answers every waiting buyer with the same reply.
  defp reply_all(waiting, reply),
    do: Enum.each(waiting, fn {from, _id} -> GenServer.reply(from, reply) end)

  # Saves to disk and returns the state for piping.
  defp save(state) do
    Storage.save(state)
    state
  end

  # Election timer with a random 150-299 ms delay.
  defp reset_election_timer(state),
    do: start_timer(state, :election, @election_min + :rand.uniform(@election_spread) - 1)

  # Cancels the old timer and starts a new one.
  defp start_timer(state, kind, delay) do
    if state.timer, do: :erlang.cancel_timer(state.timer)
    %{state | timer: :erlang.start_timer(delay, self(), kind)}
  end
end
