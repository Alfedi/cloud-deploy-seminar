defmodule MtgFavorites.FavoritesTest do
  use MtgFavorites.DataCase, async: true

  alias MtgFavorites.Favorites
  alias MtgFavorites.Favorites.Favorite
  alias MtgFavorites.Scryfall.Card

  test "add_favorite/1 creates one row per card" do
    card = Card.from_json(card_json())

    assert {:ok, favorite} = Favorites.add_favorite(card)
    assert favorite.scryfall_id == card.id
    assert favorite.name == "Lightning Bolt"

    assert {:error, changeset} = Favorites.add_favorite(card)
    assert {"has already been taken", _} = changeset.errors[:scryfall_id]
    assert Repo.aggregate(Favorite, :count) == 1
  end

  test "favorite_ids/1 and remove_favorite/1" do
    card = Card.from_json(card_json())
    {:ok, _favorite} = Favorites.add_favorite(card)

    assert Favorites.favorite_ids([card.id]) == MapSet.new([card.id])
    assert Favorites.remove_favorite(card.id) == 1
    assert Favorites.list_favorites() == []
  end
end
