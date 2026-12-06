defmodule MtgFavorites.ScryfallFixtures do
  @moduledoc "Cut-down Scryfall JSON for tests. The ids and URLs are made up."

  def card_json(overrides \\ %{}) do
    Map.merge(
      %{
        "id" => "11111111-1111-1111-1111-111111111111",
        "oracle_id" => "22222222-2222-2222-2222-222222222222",
        "name" => "Lightning Bolt",
        "mana_cost" => "{R}",
        "type_line" => "Instant",
        "oracle_text" => "Lightning Bolt deals 3 damage to any target.",
        "set" => "tst",
        "set_name" => "Test Set",
        "collector_number" => "1",
        "rarity" => "common",
        "image_uris" => %{"normal" => "https://cards.example.test/bolt.jpg"},
        "scryfall_uri" => "https://scryfall.example.test/card/tst/1"
      },
      overrides
    )
  end

  def search_json(cards) do
    %{"object" => "list", "total_cards" => length(cards), "has_more" => false, "data" => cards}
  end
end
