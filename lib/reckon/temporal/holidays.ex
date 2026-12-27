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
  alias Reckon.Locales
  alias Tempo.Holidays.Data

  # Each with its rule, and what it is called.
  @everywhere [
    {"New Year’s Day", "01-01",
     %{
       en: ["new year", "new years", "new year's", "new year's day"],
       de: ["neujahr", "neujahrstag"],
       fr: ["nouvel an", "le nouvel an", "jour de l'an"],
       es: ["año nuevo"],
       ja: ["元日", "元旦"]
     }},
    {"Epiphany", "01-06",
     %{
       en: ["epiphany"],
       de: ["heilige drei könige", "dreikönigstag"],
       fr: ["épiphanie"],
       es: ["día de reyes", "epifanía"],
       ja: []
     }},
    {"Valentine’s Day", "02-14",
     %{
       en: ["valentine's day", "valentine's"],
       de: ["valentinstag"],
       fr: ["saint-valentin", "saint valentin"],
       es: ["san valentín", "día de san valentín"],
       ja: ["バレンタインデー", "バレンタイン"]
     }},
    {"St. Patrick’s Day", "03-17",
     %{en: ["st. patrick's day", "saint patrick's day"], de: [], fr: [], es: [], ja: []}},
    {"Ash Wednesday", "easter -46",
     %{
       en: ["ash wednesday"],
       de: ["aschermittwoch"],
       fr: ["mercredi des cendres"],
       es: ["miércoles de ceniza"],
       ja: []
     }},
    {"Good Friday", "easter -2",
     %{
       en: ["good friday"],
       de: ["karfreitag"],
       fr: ["vendredi saint"],
       es: ["viernes santo"],
       ja: []
     }},
    {"Easter Sunday", "easter",
     %{
       en: ["easter", "easter sunday"],
       de: ["ostern", "ostersonntag"],
       fr: ["pâques", "dimanche de pâques"],
       es: ["pascua", "domingo de pascua", "domingo de resurrección"],
       ja: ["イースター", "復活祭"]
     }},
    {"Easter Monday", "easter 1",
     %{
       en: ["easter monday"],
       de: ["ostermontag"],
       fr: ["lundi de pâques"],
       es: ["lunes de pascua"],
       ja: []
     }},
    {"Ascension Day", "easter 39",
     %{
       en: ["ascension day"],
       de: ["christi himmelfahrt", "himmelfahrt"],
       fr: ["ascension", "l'ascension", "jeudi de l'ascension"],
       es: ["día de la ascensión"],
       ja: []
     }},
    {"Pentecost", "easter 49",
     %{
       en: ["pentecost", "whit sunday"],
       de: ["pfingsten", "pfingstsonntag"],
       fr: ["pentecôte", "la pentecôte"],
       es: ["pentecostés"],
       ja: []
     }},
    {"Whit Monday", "easter 50",
     %{
       en: ["whit monday"],
       de: ["pfingstmontag"],
       fr: ["lundi de pentecôte"],
       es: ["lunes de pentecostés"],
       ja: []
     }},
    {"Halloween", "10-31",
     %{
       en: ["halloween"],
       de: ["halloween"],
       fr: ["halloween"],
       es: ["halloween"],
       ja: ["ハロウィン"]
     }},
    {"All Saints’ Day", "11-01",
     %{
       en: ["all saints' day"],
       de: ["allerheiligen"],
       fr: ["toussaint", "la toussaint"],
       es: ["todos los santos", "día de todos los santos"],
       ja: []
     }},
    {"Christmas Eve", "12-24",
     %{
       en: ["christmas eve"],
       de: ["heiligabend", "heiliger abend"],
       fr: ["veille de noël", "réveillon de noël"],
       es: ["nochebuena"],
       ja: ["クリスマスイブ", "クリスマス・イブ"]
     }},
    {"Christmas Day", "12-25",
     %{
       en: ["christmas", "christmas day", "xmas"],
       de: ["weihnachten", "erster weihnachtstag", "1. weihnachtstag"],
       fr: ["noël", "jour de noël"],
       es: ["navidad", "día de navidad"],
       ja: ["クリスマス"]
     }},
    {"Boxing Day", "12-26",
     %{
       en: ["boxing day"],
       de: ["zweiter weihnachtstag", "2. weihnachtstag"],
       fr: [],
       es: [],
       ja: []
     }},
    {"New Year’s Eve", "12-31",
     %{
       en: ["new year's eve"],
       de: ["silvester"],
       fr: ["saint-sylvestre", "réveillon du nouvel an"],
       es: ["nochevieja"],
       ja: ["大晦日"]
     }}
  ]

  # What the days of a territory are called for short, or by another name than the
  # data has.
  @called %{
    en: %{
      "thanksgiving" => "Thanksgiving Day",
      "labor day" => "Labour Day",
      "mlk day" => "Martin Luther King Jr. Day",
      "martin luther king day" => "Martin Luther King Jr. Day",
      "presidents' day" => "Washington’s Birthday",
      "president's day" => "Washington’s Birthday",
      "black friday" => "Day after Thanksgiving Day"
    },
    de: %{
      "tag der arbeit" => "Labour Day",
      "martinstag" => "Saint Martin",
      "vatertag" => "Ascension Day",
      "fasching" => "Shrove Tuesday"
    },
    fr: %{
      "fête nationale" => "Bastille Day",
      "armistice" => "Armistice Day",
      "victoire 1945" => "Victory Day"
    },
    es: %{
      "día del trabajo" => "Labour Day",
      "día del padre" => "Saint Joseph",
      "inmaculada concepción" => "Immaculate Conception",
      "la inmaculada" => "Immaculate Conception"
    },
    ja: %{}
  }

  # Days that everybody in a territory knows and its data does not have.
  @unlisted %{
    JP: %{
      "Mother’s Day" => {"2nd sunday in May", "母の日"},
      "Father’s Day" => {"3rd sunday in June", "父の日"}
    },
    FR: %{
      "Father’s Day" => {"3rd sunday in June", "fête des pères"}
    }
  }

  @rules Map.new(@everywhere, fn {name, rule, _called} -> {name, rule} end)

  # A holiday that was on one day of one year.
  @one_day ~r/^(?:substitutes )?\d{4}-/

  @type holiday :: {name :: String.t(), territory :: atom()}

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

    for {language, _names} <- @called, {name, holiday} <- names(holidays, territory, language) do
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
    @unlisted
    |> Map.get(territory, %{})
    |> Map.new(fn {name, {rule, _called}} -> {name, rule} end)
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

  defp territory(locale) do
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

    for {called, name} <- @called[language], name in names, into: %{} do
      {folded(called), name}
    end
  end

  defp unlisted(territory) do
    for {name, {_rule, called}} <- Map.get(@unlisted, territory, %{}), into: %{} do
      {folded(called), name}
    end
  end

  defp everywhere(language) do
    for {name, _rule, called} <- @everywhere, one <- called[language], into: %{} do
      {folded(one), name}
    end
  end
end
