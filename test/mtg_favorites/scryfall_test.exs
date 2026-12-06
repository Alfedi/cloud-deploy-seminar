defmodule MtgFavorites.ScryfallTest do
  use ExUnit.Case, async: true

  import MtgFavorites.ScryfallFixtures

  alias MtgFavorites.Scryfall
  alias MtgFavorites.Scryfall.{Cache, Card}

  test "sends the query and the headers Scryfall requires" do
    Req.Test.stub(Scryfall, fn conn ->
      conn = Plug.Conn.fetch_query_params(conn)

      assert conn.request_path == "/cards/search"
      assert conn.query_params["q"] == "bolt"
      assert Plug.Conn.get_req_header(conn, "user-agent") == ["MtgFavorites/0.1"]
      assert [_accept] = Plug.Conn.get_req_header(conn, "accept")

      Req.Test.json(conn, search_json([card_json()]))
    end)

    assert {:ok, result} = Scryfall.search("  bolt ")
    assert result.total_cards == 1
    assert [%Card{name: "Lightning Bolt", set_code: "tst"}] = result.cards
  end

  test "a 404 means no cards matched" do
    Req.Test.stub(Scryfall, fn conn ->
      conn
      |> Plug.Conn.put_status(404)
      |> Req.Test.json(%{"object" => "error", "details" => "No cards found."})
    end)

    assert {:ok, %{cards: [], total_cards: 0}} = Scryfall.search("zzzz")
  end

  test "reports rate limiting" do
    Req.Test.stub(Scryfall, fn conn ->
      conn |> Plug.Conn.put_status(429) |> Req.Test.json(%{"object" => "error"})
    end)

    assert Scryfall.search("bolt") == {:error, :rate_limited}
  end

  test "reports network failures" do
    Req.Test.stub(Scryfall, &Req.Test.transport_error(&1, :timeout))

    assert {:error, {:transport_error, _exception}} = Scryfall.search("bolt")
  end

  test "reads images and text from the faces of a double-faced card" do
    faces = [
      %{
        "oracle_text" => "Front text",
        "mana_cost" => "{1}{U}",
        "image_uris" => %{"normal" => "https://cards.example.test/front.jpg"}
      },
      %{"oracle_text" => "Back text", "mana_cost" => ""}
    ]

    json =
      card_json(%{"card_faces" => faces})
      |> Map.drop(["image_uris", "oracle_text", "mana_cost"])

    card = Card.from_json(json)

    assert card.image_url == "https://cards.example.test/front.jpg"
    assert card.oracle_text == "Front text\n//\nBack text"
    assert card.mana_cost == "{1}{U}"
  end

  test "the cache returns stored values" do
    key = {:test, make_ref()}

    assert Cache.fetch(key) == :error
    Cache.put(key, :value, 60_000)
    assert Cache.fetch(key) == {:ok, :value}
  end
end
