defmodule MtgFavorites.Scryfall.RateLimiter do
  @moduledoc """
  Spaces out requests to Scryfall across the whole application.

  The server only hands out time slots. The caller does the waiting, so the
  server itself is never blocked.
  """

  use GenServer

  def start_link(opts), do: GenServer.start_link(__MODULE__, opts, name: __MODULE__)

  @doc "Waits until the caller may send its next request."
  @spec throttle(non_neg_integer()) :: :ok | {:error, :rate_limited}
  def throttle(interval_ms) do
    with {:ok, wait_ms} <- GenServer.call(__MODULE__, {:reserve, interval_ms}) do
      Process.sleep(wait_ms)
    end
  end

  @doc "Rejects all requests for `duration_ms`. Used after an HTTP 429."
  def block(duration_ms), do: GenServer.cast(__MODULE__, {:block, duration_ms})

  @impl true
  def init(_opts) do
    # Monotonic time can be negative, so 0 is not a safe starting value.
    now = now()
    {:ok, %{next_at: now, blocked_until: now}}
  end

  @impl true
  def handle_call({:reserve, interval_ms}, _from, state) do
    now = now()

    if state.blocked_until > now do
      {:reply, {:error, :rate_limited}, state}
    else
      slot = max(now, state.next_at)
      {:reply, {:ok, slot - now}, %{state | next_at: slot + interval_ms}}
    end
  end

  @impl true
  def handle_cast({:block, duration_ms}, state) do
    {:noreply, %{state | blocked_until: now() + duration_ms}}
  end

  defp now, do: System.monotonic_time(:millisecond)
end
