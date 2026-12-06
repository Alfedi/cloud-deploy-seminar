defmodule MtgFavoritesWeb.FavoritesLive do
  use MtgFavoritesWeb, :live_view

  import MtgFavoritesWeb.CardComponents

  alias MtgFavorites.Favorites

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, page_title: "Favorites", favorites: Favorites.list_favorites())}
  end

  @impl true
  def handle_event("remove_favorite", %{"id" => scryfall_id}, socket) do
    Favorites.remove_favorite(scryfall_id)

    {:noreply,
     socket
     |> assign(favorites: Favorites.list_favorites())
     |> put_flash(:info, "Removed from favorites.")}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <h1>Your favorites</h1>

      <p :if={@favorites == []} class="status">
        You have no favorites yet. <.link navigate={~p"/"}>Search for a card</.link>.
      </p>

      <div class="grid">
        <.card_tile
          :for={favorite <- @favorites}
          id={"favorite-#{favorite.id}"}
          card={favorite}
        >
          <button
            type="button"
            class="secondary"
            phx-click="remove_favorite"
            phx-value-id={favorite.scryfall_id}
          >
            ★ Remove from favorites
          </button>
        </.card_tile>
      </div>
    </Layouts.app>
    """
  end
end
