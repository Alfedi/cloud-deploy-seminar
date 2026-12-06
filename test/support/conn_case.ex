defmodule MtgFavoritesWeb.ConnCase do
  @moduledoc "Setup for tests that drive the web pages."

  use ExUnit.CaseTemplate

  using do
    quote do
      @endpoint MtgFavoritesWeb.Endpoint

      use MtgFavoritesWeb, :verified_routes

      import Phoenix.ConnTest
      import Phoenix.LiveViewTest
      import MtgFavorites.ScryfallFixtures
    end
  end

  setup tags do
    pid = Ecto.Adapters.SQL.Sandbox.start_owner!(MtgFavorites.Repo, shared: not tags[:async])
    on_exit(fn -> Ecto.Adapters.SQL.Sandbox.stop_owner(pid) end)
    {:ok, conn: Phoenix.ConnTest.build_conn()}
  end
end
