defmodule Counter do
  defdelegate increment(amount \\ 1), to: Counter.Server
  defdelegate value(), to: Counter.Server
  defdelegate counts(), to: Counter.Server
end
