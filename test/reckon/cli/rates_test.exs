defmodule Reckon.CLI.RatesTest do
  use ExUnit.Case, async: true

  alias Reckon.CLI.Rates

  defp retrieve(result) do
    test = self()

    fn ->
      send(test, :retrieved)
      result
    end
  end

  test "rates are retrieved once, for the lines that need them" do
    sheet = Rates.sheet("10 EUR in AUD\n20 EUR in AUD", locale: "en", rates: retrieve(:error))

    assert [%{error: {:no_exchange_rate, :EUR, :AUD}}, _second] = sheet.lines
    assert_received :retrieved
    refute_received :retrieved
  end

  test "no other line needs the network" do
    sheet = Rates.sheet("5 km in miles\n10 EUR + 5 EUR", locale: "en", rates: retrieve(:ok))

    assert Enum.all?(sheet.lines, &is_binary(&1.formatted))
    refute_received :retrieved
  end

  test "a retriever that is still waiting for the network is no crash" do
    waiting = spawn_link(fn -> Process.sleep(:infinity) end)

    assert Rates.refusal(fn -> GenServer.call(waiting, :latest_rates_available?, 1) end) =~
             "exchange rates"
  end

  test "an application that has its own rates is not given these" do
    assert [%{error: {:no_exchange_rate, _from, _to}}] =
             Rates.sheet("10 EUR in AUD", locale: "en").lines
  end
end
