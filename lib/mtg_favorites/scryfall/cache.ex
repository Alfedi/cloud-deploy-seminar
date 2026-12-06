defmodule MtgFavorites.Scryfall.Cache do
  @moduledoc """
  Small in-memory (ETS) cache for Scryfall responses.

  It is emptied when it reaches `@max_entries`, which keeps memory bounded
  without extra bookkeeping.
  """

  use GenServer

  @table __MODULE__
  @max_entries 500

  def start_link(opts), do: GenServer.start_link(__MODULE__, opts, name: __MODULE__)

  def fetch(key) do
    now = System.monotonic_time(:millisecond)

    case :ets.lookup(@table, key) do
      [{^key, value, expires_at}] when expires_at > now -> {:ok, value}
      _ -> :error
    end
  end

  def put(_key, _value, ttl_ms) when ttl_ms <= 0, do: :ok

  def put(key, value, ttl_ms) do
    if :ets.info(@table, :size) >= @max_entries, do: :ets.delete_all_objects(@table)
    :ets.insert(@table, {key, value, System.monotonic_time(:millisecond) + ttl_ms})
    :ok
  end

  @impl true
  def init(_opts) do
    :ets.new(@table, [:named_table, :public, :set, read_concurrency: true])
    {:ok, nil}
  end
end
