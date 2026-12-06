defmodule MtgFavorites.Repo do
  use Ecto.Repo,
    otp_app: :mtg_favorites,
    adapter: Ecto.Adapters.Postgres
end
