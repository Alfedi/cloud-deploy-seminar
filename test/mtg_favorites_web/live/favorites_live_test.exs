defmodule MtgFavoritesWeb.FavoritesLiveTest do
  use MtgFavoritesWeb.ConnCase, async: false

  alias MtgFavorites.Favorites
  alias MtgFavorites.Scryfall.Card

  test "lists favorites and removes one", %{conn: conn} do
    {:ok, _favorite} = Favorites.add_favorite(Card.from_json(card_json()))

    {:ok, view, html} = live(conn, ~p"/favorites")
    assert html =~ "Lightning Bolt"

    view |> element("button", "Remove from favorites") |> render_click()

    assert Favorites.list_favorites() == []
    assert render(view) =~ "You have no favorites yet"
  end
end
