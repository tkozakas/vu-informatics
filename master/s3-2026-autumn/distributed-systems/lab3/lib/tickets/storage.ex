defmodule Tickets.Storage do
  @saved [:members, :capacity, :term, :voted_for, :log]

  # Writes members, capacity, term, vote and log to this node's file.
  def save(state) do
    path = path()
    temp = path <> ".tmp"
    File.mkdir_p!(Path.dirname(path))
    File.write!(temp, state |> Map.take(@saved) |> :erlang.term_to_binary())
    File.rename!(temp, path)
  end

  # Reads this node's file, or :none if there is none.
  def load do
    case File.read(path()) do
      {:ok, binary} -> {:ok, :erlang.binary_to_term(binary)}
      {:error, :enoent} -> :none
    end
  end

  # File path data/<node>.bin.
  defp path do
    dir = Application.get_env(:tickets, :data_dir, "data")
    Path.join(dir, "#{node()}.bin")
  end
end
