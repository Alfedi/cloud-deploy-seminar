defmodule MtgFavorites.Favorites do
  @moduledoc "Favorite cards, stored in the `favorites` table."

  import Ecto.Query

  alias MtgFavorites.Favorites.Favorite
  alias MtgFavorites.Repo
  alias MtgFavorites.Scryfall.Card

  @doc "All favorites, newest first."
  def list_favorites do
    Favorite
    |> order_by(desc: :inserted_at, desc: :id)
    |> Repo.all()
  end

  @doc "Which of the given Scryfall ids are already favorites."
  def favorite_ids(scryfall_ids) when is_list(scryfall_ids) do
    Favorite
    |> where([f], f.scryfall_id in ^scryfall_ids)
    |> select([f], f.scryfall_id)
    |> Repo.all()
    |> MapSet.new()
  end

  @doc """
  Inserts a new row for the card. Returns an error changeset if that printing
  is already a favorite.
  """
  def add_favorite(%Card{} = card) do
    attrs =
      card
      |> Map.from_struct()
      |> Map.put(:scryfall_id, card.id)

    %Favorite{}
    |> Favorite.changeset(attrs)
    |> Repo.insert()
  end

  @doc "Deletes the favorite with this Scryfall id. Returns the number of rows removed."
  def remove_favorite(scryfall_id) do
    {count, _} =
      Favorite
      |> where([f], f.scryfall_id == ^scryfall_id)
      |> Repo.delete_all()

    count
  end
end
