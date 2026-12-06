defmodule MtgFavorites.Favorites.Favorite do
  @moduledoc """
  A favorited card printing. The card data is copied from Scryfall so the
  favorites page works without calling the API again.
  """

  use Ecto.Schema

  import Ecto.Changeset

  @fields [
    :scryfall_id,
    :oracle_id,
    :name,
    :mana_cost,
    :type_line,
    :oracle_text,
    :set_code,
    :set_name,
    :collector_number,
    :rarity,
    :image_url,
    :scryfall_uri
  ]

  schema "favorites" do
    field :scryfall_id, Ecto.UUID
    field :oracle_id, Ecto.UUID
    field :name, :string
    field :mana_cost, :string
    field :type_line, :string
    field :oracle_text, :string
    field :set_code, :string
    field :set_name, :string
    field :collector_number, :string
    field :rarity, :string
    field :image_url, :string
    field :scryfall_uri, :string

    timestamps(type: :utc_datetime)
  end

  def changeset(favorite, attrs) do
    favorite
    |> cast(attrs, @fields)
    |> validate_required([:scryfall_id, :name, :scryfall_uri])
    |> unique_constraint(:scryfall_id)
  end
end
