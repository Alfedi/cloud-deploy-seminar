defmodule MtgFavoritesWeb.Router do
  use MtgFavoritesWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {MtgFavoritesWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  scope "/", MtgFavoritesWeb do
    pipe_through :browser

    live "/", CardSearchLive, :index
    live "/favorites", FavoritesLive, :index
  end
end
