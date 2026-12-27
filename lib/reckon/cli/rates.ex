defmodule Reckon.CLI.Rates do
  @moduledoc false

  # Exchange rates for the escript, which has no application to start them for it. They
  # are asked for once, and only where a line converts a currency, so that no other line
  # needs the network.
  #
  # Money retrieves them from Open Exchange Rates, whose app id is in the environment.

  alias Money.ExchangeRates
  alias Money.ExchangeRates.Retriever
  alias Reckon.Sheet

  @app_id "OPEN_EXCHANGE_RATES_APP_ID"

  @type retrieve :: (-> :ok | :error)

  @doc false
  # A sheet whose lines have the rates they need. `:rates` in the options is what
  # retrieves them, and without it none are.
  @spec sheet(String.t(), Keyword.t()) :: Sheet.t()
  def sheet(source, options) do
    {retrieve, reader} = Keyword.pop(options, :rates)
    sheet = Sheet.new(source, reader)

    if is_function(retrieve, 0) and Enum.any?(sheet.lines, &unrated?/1) and retrieve.() == :ok do
      Sheet.new(source, reader)
    else
      sheet
    end
  end

  @doc false
  @spec retrieve() :: :ok | :error
  def retrieve do
    app_id = System.get_env(@app_id, "")

    if app_id == "" or is_pid(Process.whereis(Retriever)) do
      :error
    else
      Application.put_env(:ex_money, :open_exchange_rates_app_id, app_id)
      # What it logs of a request that fails has the app id in it.
      Logger.put_module_level(Localize.Utils.Http, :none)

      retrieved(started(%{ExchangeRates.config() | retrieve_every: nil}))
    end
  end

  @doc false
  # Why a line has no rate, for whoever is at the terminal.
  @spec refusal((-> boolean())) :: String.t()
  def refusal(available? \\ &ExchangeRates.latest_rates_available?/0) do
    cond do
      System.get_env(@app_id, "") == "" ->
        "there are no exchange rates: set #{@app_id} to an Open Exchange Rates app id"

      answered(available?) == true ->
        "there is no exchange rate for that"

      true ->
        "the exchange rates could not be retrieved"
    end
  end

  defp unrated?(%{error: {:no_exchange_rate, _from, _to}}) do
    true
  end

  defp unrated?(_line) do
    false
  end

  defp started(config) do
    Supervisor.start_child(Money.Supervisor, {Retriever, [config: config]})
  end

  defp retrieved({:ok, _retriever}) do
    case answered(&Retriever.latest_rates/0) do
      {:ok, _rates} -> :ok
      {:error, _reason} -> :error
    end
  end

  defp retrieved({:error, _reason}) do
    :error
  end

  # Money waits five seconds for its retriever and then exits, and there is no other way
  # to ask it. While it waits for the network it answers nothing else either.
  defp answered(ask) do
    ask.()
  catch
    :exit, reason -> {:error, reason}
  end
end
