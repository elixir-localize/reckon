defmodule Reckon.Application do
  @moduledoc false

  # Reckon keeps no process of its own. Its units go to the process in which
  # Localize keeps units, which is started before this.

  use Application

  alias Reckon.OwnUnits

  @impl Application
  def start(_type, _arguments) do
    with :ok <- OwnUnits.register() do
      Supervisor.start_link([], strategy: :one_for_one, name: Reckon.Supervisor)
    end
  end
end
