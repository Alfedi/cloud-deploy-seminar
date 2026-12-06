defmodule MtgFavorites.Application do
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      MtgFavorites.Repo,
      {Phoenix.PubSub, name: MtgFavorites.PubSub},
      MtgFavorites.Scryfall.RateLimiter,
      MtgFavorites.Scryfall.Cache,
      MtgFavoritesWeb.Endpoint
    ]

    Supervisor.start_link(children, strategy: :one_for_one, name: MtgFavorites.Supervisor)
  end

  @impl true
  def config_change(changed, _new, removed) do
    MtgFavoritesWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
