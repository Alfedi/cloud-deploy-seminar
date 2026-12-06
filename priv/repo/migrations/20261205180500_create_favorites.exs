defmodule MtgFavorites.Repo.Migrations.CreateFavorites do
  use Ecto.Migration

  def change do
    create table(:favorites) do
      add :scryfall_id, :uuid, null: false
      add :oracle_id, :uuid
      add :name, :text, null: false
      add :mana_cost, :text
      add :type_line, :text
      add :oracle_text, :text
      add :set_code, :text
      add :set_name, :text
      add :collector_number, :text
      add :rarity, :text
      add :image_url, :text
      add :scryfall_uri, :text, null: false

      timestamps(type: :utc_datetime)
    end

    create unique_index(:favorites, [:scryfall_id])
  end
end
