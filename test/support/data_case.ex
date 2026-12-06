defmodule MtgFavorites.DataCase do
  @moduledoc "Setup for tests that use the database."

  use ExUnit.CaseTemplate

  using do
    quote do
      alias MtgFavorites.Repo

      import MtgFavorites.ScryfallFixtures
    end
  end

  setup tags do
    pid = Ecto.Adapters.SQL.Sandbox.start_owner!(MtgFavorites.Repo, shared: not tags[:async])
    on_exit(fn -> Ecto.Adapters.SQL.Sandbox.stop_owner(pid) end)
    :ok
  end
end
