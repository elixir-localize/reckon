defmodule Reckon.Temporal.Holidays do
  @moduledoc false

  # The days that have a name: `Christmas`, `Ostern`, `fête des mères`, `敬老の日`.
  #
  # The ones that are known everywhere are here, each with its rule in the grammar
  # that Tempo reads. The rest are those of the reader's own territory, by the names
  # that Tempo Holidays has for them in the reader's language: `Mother's Day` is in
  # May in the United States and in March in Britain, and `Thanksgiving` is no day
  # at all in either France or Britain.
  #
  # A holiday is on the day its law names, and not on the Monday it is observed on.
  #
  # The names are kept in `Almanac.Table`, built for a territory the first time one
  # is asked for. `en-IE` has its data in `en-GB` and its holidays in Ireland, so a
  # territory stands where the table has a locale's id. Both are closed sets.

  @behaviour Almanac.Table

  alias Almanac.{Name, Table}
  alias Reckon.{Language, Locales}
  alias Tempo.Holidays.Data

  # Each with its rule. What it is called is in the tables of each language.
  @everywhere [
    {"New Year’s Day", "01-01"},
    {"Epiphany", "01-06"},
    {"Valentine’s Day", "02-14"},
    {"St. Patrick’s Day", "03-17"},
    {"Ash Wednesday", "easter -46"},
    {"Good Friday", "easter -2"},
    {"Easter Sunday", "easter"},
    {"Easter Monday", "easter 1"},
    {"Ascension Day", "easter 39"},
    {"Pentecost", "easter 49"},
    {"Whit Monday", "easter 50"},
    {"Halloween", "10-31"},
    {"All Saints’ Day", "11-01"},
    {"Christmas Eve", "12-24"},
    {"Christmas Day", "12-25"},
    {"Boxing Day", "12-26"},
    {"New Year’s Eve", "12-31"}
  ]

  # Days that everybody in a territory knows and its data does not have.
  @unlisted %{
    JP: %{
      "Mother’s Day" => "2nd sunday in May",
      "Father’s Day" => "3rd sunday in June"
    },
    FR: %{
      "Father’s Day" => "3rd sunday in June"
    },
    IT: %{
      "Father’s Day" => "03-19"
    }
  }

  @rules Map.new(@everywhere)

  # A holiday that was on one day of one year.
  @one_day ~r/^(?:substitutes )?\d{4}-/

  @type holiday :: {name :: String.t(), territory :: atom()}

  @doc false
  # Whether there is a day of a name, by its English one.
  @spec known?(holiday()) :: boolean()
  def known?({name, territory}) do
    match?({:ok, _rule}, rule(name, territory))
  end

  @doc false
  # The holiday a name is of, in the reader's language and territory.
  @spec called(String.t(), Locales.tag()) :: {:ok, holiday()} | :error
  def called(name, locale) do
    territory = territory(locale)
    :ok = Table.ensure(__MODULE__, territory)

    case Table.lookup(__MODULE__, territory, {Locales.language(locale), folded(name)}) do
      {:ok, holiday} -> {:ok, {holiday, territory}}
      :error -> :error
    end
  end

  @doc false
  @impl Almanac.Table
  def rows(territory) do
    holidays = territory_holidays(territory)

    for {language, _names} <- Language.table(:holidays_called),
        {name, holiday} <- names(holidays, territory, language) do
      {{language, name}, holiday}
    end
  end

  @doc false
  # One form for the ways a name is written: `Mother’s Day` and `mothers day`.
  @spec folded(String.t()) :: String.t()
  def folded(name) do
    name
    |> String.replace(~r/['’.]/u, "")
    |> String.replace(~r/[\s-]+/u, " ")
    |> Name.fold()
  end

  @doc false
  # The day in a year, or the one that is `:nearest`, `:next` or `:last`.
  @spec day(holiday(), integer() | {:year, integer()} | atom(), Date.t()) ::
          {:ok, Date.t()} | {:error, :no_dates}
  def day(holiday, year, _reference) when is_integer(year) do
    in_year(holiday, year)
  end

  def day(holiday, {:year, offset}, reference) do
    in_year(holiday, reference.year + offset)
  end

  def day(holiday, :this, reference) do
    in_year(holiday, reference.year)
  end

  def day(holiday, side, reference) do
    with {:error, :no_dates} <- around(holiday, side, reference, 1) do
      # `Election Day` is every fourth year.
      around(holiday, side, reference, 4)
    end
  end

  @doc false
  # The first on a day or after it.
  @spec on_or_after(holiday(), Date.t()) :: {:ok, Date.t()} | {:error, :no_dates}
  def on_or_after(holiday, date) do
    day(holiday, :next, Date.add(date, -1))
  end

  defp around(holiday, side, reference, years) do
    days =
      for year <- (reference.year - years)..(reference.year + years),
          {:ok, day} <- [in_year(holiday, year)],
          on_side?(day, side, reference) do
        day
      end

    case Enum.sort_by(days, &abs(Date.diff(&1, reference))) do
      [nearest | _further] -> {:ok, nearest}
      [] -> {:error, :no_dates}
    end
  end

  defp on_side?(day, :next, reference) do
    Date.after?(day, reference)
  end

  defp on_side?(day, :last, reference) do
    Date.before?(day, reference)
  end

  defp on_side?(_day, _nearest, _reference) do
    true
  end

  defp in_year(holiday, year) when year in 1..9999 do
    case days(holiday, year) do
      {:ok, days} ->
        days
        |> Tempo.IntervalSet.map(&Tempo.Interval.from/1)
        |> Enum.flat_map(&date/1)
        |> earliest()

      {:error, _reason} ->
        {:error, :no_dates}
    end
  end

  defp in_year(_holiday, _year) do
    {:error, :no_dates}
  end

  defp days({name, territory}, year) do
    with {:ok, rule} <- rule(name, territory),
         {:ok, within} <- Tempo.new(year: year) do
      Tempo.to_interval(rule, within: within)
    end
  end

  defp rule(name, territory) do
    case Map.merge(unlisted_rules(territory), @rules) do
      %{^name => rule} -> Tempo.Holidays.compile(rule)
      _listed -> Tempo.Holidays.holiday(name, territory: territory, dates: :gazetted)
    end
  end

  defp unlisted_rules(territory) do
    Map.get(@unlisted, territory, %{})
  end

  defp date(moment) do
    case Tempo.to_date(moment) do
      {:ok, date} -> [date]
      {:error, _reason} -> []
    end
  end

  defp earliest([]) do
    {:error, :no_dates}
  end

  defp earliest(dates) do
    {:ok, Enum.min(dates, Date)}
  end

  # ── Names ──

  @doc false
  # The territory whose days are the reader's.
  @spec territory(Locales.tag()) :: atom()
  def territory(locale) do
    case Localize.Territory.territory_from_locale(locale) do
      {:ok, territory} -> territory
      {:error, _reason} -> nil
    end
  end

  defp territory_holidays(territory) do
    case Data.for_territory(territory) do
      {:ok, holidays} -> holidays
      {:error, _reason} -> []
    end
  end

  # What is known everywhere has the last word.
  defp names(holidays, territory, language) do
    listed = by_name(holidays, Atom.to_string(language))

    listed
    |> Map.merge(short(language, listed))
    |> Map.merge(unlisted(territory))
    |> Map.merge(everywhere(language))
  end

  defp by_name(holidays, language) do
    for %{names: %{^language => called}} = holiday <- holidays,
        not Regex.match?(@one_day, holiday.rule),
        into: %{} do
      {folded(without_remark(called)), holiday.name}
    end
  end

  # `Sankt Martin (Faschingsbeginn)`
  defp without_remark(called) do
    String.replace(called, ~r/\s*\(.*\)/u, "")
  end

  defp short(language, listed) do
    names = Map.values(listed)

    for {called, name} <- Language.get(:holidays_called, language), name in names, into: %{} do
      {folded(called), name}
    end
  end

  defp unlisted(territory) do
    unlisted = Map.get(@unlisted, territory, %{})

    for {_language, names} <- Language.table(:holidays_unlisted),
        {name, called} <- names,
        is_map_key(unlisted, name),
        into: %{} do
      {folded(called), name}
    end
  end

  defp everywhere(language) do
    for {name, called} <- Language.fetch!(:holidays_everywhere, language),
        one <- called,
        into: %{} do
      {folded(one), name}
    end
  end

  @doc false
  # The fields of a holiday, which has the day that it is on as well: the nearest, or the
  # one of a year.
  @spec fields({String.t(), atom()}, integer() | nil, Date.t()) :: map()
  def fields(holiday, nil, today) do
    holiday
    |> on(:nearest, today)
    |> Map.put(:holiday, holiday)
  end

  def fields(holiday, year, today) do
    holiday
    |> on(year, today)
    |> Map.merge(%{holiday: holiday, year: year})
  end

  # One that is in no year near this one keeps the day it cannot be, and is refused
  # where it is resolved.
  defp on(holiday, year, today) do
    date =
      case day(holiday, year, today) do
        {:ok, date} -> date
        {:error, _reason} -> today
      end

    %{calendar: Calendar.ISO, month: date.month, day: date.day}
  end
end
