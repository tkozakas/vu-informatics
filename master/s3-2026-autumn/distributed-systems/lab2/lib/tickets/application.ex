defmodule Tickets.Application do
  use Application

  @impl true
  # Starts the supervision tree with the ticket server.
  def start(_type, _args) do
    children = [
      Tickets.Server
    ]

    Supervisor.start_link(children, strategy: :one_for_one, name: Tickets.Supervisor)
  end
end
