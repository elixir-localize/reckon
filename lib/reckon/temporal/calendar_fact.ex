defmodule Reckon.Temporal.CalendarFact do
  @moduledoc false

  # What the calendar says of a day or a year: `week number of June 5, 2027`, `welche
  # KW ist heute`, `quel jour de l'année est le 5 juin`, `2028年はうるう年`.
  #
  # The number of a week is by the reader's own weeks, as `week 23` is read. In the
  # United States they begin on Sunday and the first has January 1 in it, in most of
  # Europe on Monday with at least four days of January, which are the weeks of ISO
  # 8601. `ISO week number` asks for those anywhere.
  #
  # A question is what is written before the day and after it, compared without its
  # spaces, since a tokenizer takes `l'année` and `何週目` apart in its own way. What
  # is between has to be a day and nothing else.

  alias Reckon.{Locales, Token}
  alias Reckon.Tokenizer.PeriodParts

  # The weeks of ISO 8601.
  @iso_weeks {1, 4}

  @marks ["?", "？", "."]

  # Before the day, and after it.
  @week %{
    en: [
      {"week number of", ""},
      {"week number for", ""},
      {"week number on", ""},
      {"the week number of", ""},
      {"what is the week number of", ""},
      {"what is the week number for", ""},
      {"what week number is", ""},
      {"what week number was", ""},
      {"what week is", ""},
      {"what week was", ""},
      {"what week is", "in"},
      {"which week is", ""},
      {"which week is", "in"},
      {"what week of the year is", ""},
      {"which week of the year is", ""},
      {"calendar week of", ""}
    ],
    de: [
      {"welche kalenderwoche ist", ""},
      {"welche kalenderwoche war", ""},
      {"welche kw ist", ""},
      {"welche kw war", ""},
      {"welche woche ist", ""},
      {"in welcher kalenderwoche ist", ""},
      {"in welcher kalenderwoche liegt", ""},
      {"in welcher kw ist", ""},
      {"in welcher kw liegt", ""},
      {"kalenderwoche am", ""},
      {"kalenderwoche vom", ""},
      {"kw am", ""},
      {"kw vom", ""}
    ],
    fr: [
      {"numéro de semaine du", ""},
      {"numéro de semaine de", ""},
      {"numéro de la semaine du", ""},
      {"quelle semaine est", ""},
      {"quel numéro de semaine est", ""},
      {"dans quelle semaine est", ""},
      {"dans quelle semaine tombe", ""}
    ],
    es: [
      {"número de semana del", ""},
      {"número de semana de", ""},
      {"número de la semana del", ""},
      {"qué semana es", ""},
      {"qué número de semana es", ""},
      {"en qué semana cae", ""},
      {"en qué semana está", ""}
    ],
    ja: [
      {"", "は何週目"},
      {"", "は第何週"},
      {"", "は年の何週目"},
      {"", "は年の第何週"},
      {"", "の週番号"}
    ]
  }

  # Before `semana del 5 de junio`, which is read as one token. `número de lunes en
  # 2027` counts them.
  @before_week %{
    fr: [{"numéro de", ""}, {"numéro de la", ""}],
    es: [{"número de", ""}, {"número de la", ""}]
  }

  @week_now %{
    en: [
      "what week is it",
      "what week number is it",
      "which week is it",
      "what is the week number",
      "what week of the year is it",
      "which week of the year is it",
      "current week number"
    ],
    de: [
      "welche kalenderwoche ist es",
      "welche kalenderwoche haben wir",
      "welche kw ist es",
      "welche kw haben wir",
      "welche woche haben wir",
      "aktuelle kalenderwoche",
      "aktuelle kw"
    ],
    fr: [
      "quelle semaine sommes-nous",
      "en quelle semaine sommes-nous",
      "dans quelle semaine sommes-nous",
      "quel est le numéro de la semaine"
    ],
    es: ["en qué semana estamos", "qué semana es", "qué número de semana es"],
    ja: ["何週目", "第何週", "週番号"]
  }

  @day %{
    en: [
      {"what day of the year is", ""},
      {"what day of the year was", ""},
      {"which day of the year is", ""},
      {"day of the year of", ""},
      {"day of the year for", ""},
      {"day of year of", ""},
      {"day of year for", ""}
    ],
    de: [
      {"welcher tag des jahres ist", ""},
      {"welcher tag des jahres war", ""},
      {"der wievielte tag des jahres ist", ""},
      {"wievielter tag des jahres ist", ""}
    ],
    fr: [
      {"quel jour de l'année est", ""},
      {"quel jour de l'année était", ""},
      {"numéro du jour du", ""}
    ],
    es: [
      {"qué día del año es", ""},
      {"qué día del año fue", ""},
      {"número de día del", ""}
    ],
    ja: [{"", "は年の何日目"}, {"", "は一年の何日目"}, {"", "は1年の何日目"}]
  }

  @day_now %{
    en: ["what day of the year is it", "which day of the year is it"],
    de: ["welcher tag des jahres ist es"],
    fr: ["quel jour de l'année sommes-nous"],
    es: [],
    ja: []
  }

  @leap %{
    en: [
      {"is", "a leap year"},
      {"was", "a leap year"},
      {"will", "be a leap year"},
      {"is", "leap year"},
      {"", "is a leap year"}
    ],
    de: [
      {"ist", "ein schaltjahr"},
      {"war", "ein schaltjahr"},
      {"wird", "ein schaltjahr"},
      {"ist das jahr", "ein schaltjahr"}
    ],
    fr: [
      {"", "est-elle bissextile"},
      {"", "est-elle une année bissextile"},
      {"", "est-il bissextile"},
      {"l'année", "est-elle bissextile"},
      {"est-ce que", "est bissextile"},
      {"est-ce que", "est une année bissextile"}
    ],
    es: [
      {"es", "bisiesto"},
      {"es", "un año bisiesto"},
      {"es", "año bisiesto"},
      {"fue", "bisiesto"},
      {"fue", "un año bisiesto"},
      {"será", "bisiesto"},
      {"será", "un año bisiesto"},
      {"es bisiesto", ""}
    ],
    ja: [
      {"", "年はうるう年"},
      {"", "年は閏年"},
      {"", "年はうるう年ですか"},
      {"", "年は閏年ですか"}
    ]
  }

  @articles %{
    en: ~w(the),
    de: ~w(der dem den),
    fr: ~w(le du),
    es: ~w(el del),
    ja: []
  }

  # What makes a Japanese question polite.
  @polite "ですか"

  @type part :: :week | :iso_week | :day
  @type fact :: {:place_in_year, part(), [Token.t()]} | {:leap_year, integer()}

  @doc false
  # What is asked, with the tokens of the day it is asked of. No tokens is today.
  @spec match([Token.t()], Locales.tag()) :: {:ok, fact()} | :error
  def match(tokens, locale) do
    language = Locales.language(locale)
    tokens = Enum.reject(tokens, &(&1.source in @marks))

    with :error <- leap_year(tokens, language) do
      tokens
      |> without_polite()
      |> place(language)
    end
  end

  @doc false
  # The words of a question that is answered are words, and no refused sum.
  @spec worded([Token.t()], Locales.tag()) :: [Token.t()]
  def worded(tokens, locale) do
    if match(tokens, locale) == :error do
      tokens
    else
      Enum.map(tokens, &word/1)
    end
  end

  defp word(%Token{kind: :malformed} = token) do
    %{token | kind: :word, value: token.source}
  end

  defp word(token) do
    token
  end

  @doc false
  # The number of the day, or of the week that it is in, from the first of its year.
  @spec number(part(), Date.t(), Locales.tag()) :: pos_integer()
  def number(:day, date, _locale) do
    Date.day_of_year(date)
  end

  def number(:iso_week, date, _locale) do
    week_number(date, @iso_weeks)
  end

  def number(:week, date, locale) do
    week_number(date, PeriodParts.week_rule(locale))
  end

  # The last days of December may be in the first week of the next year, and the
  # first of January in the last of the year before.
  defp week_number(date, rule) do
    first =
      [date.year + 1, date.year, date.year - 1]
      |> Enum.map(&first_week(&1, rule))
      |> Enum.find(&(not Date.after?(&1, date)))

    Integer.floor_div(Date.diff(date, first), 7) + 1
  end

  # The first week is the one with as many days of January as the rule wants, so the
  # day of that number is in it.
  defp first_week(year, {first_day, least_days}) do
    day = Date.new!(year, 1, least_days)

    Date.add(day, -Integer.mod(Date.day_of_week(day) - first_day, 7))
  end

  defp leap_year(tokens, language) do
    case asked(tokens, @leap[language]) do
      {:ok, [%Token{kind: :number, value: year}]} when is_integer(year) and year in 1..9999 ->
        {:ok, {:leap_year, year}}

      _no_year ->
        :error
    end
  end

  defp place([%Token{source: iso} | tokens], language) when iso in ["ISO", "iso", "ISO-"] do
    with {:ok, {:place_in_year, :week, day}} <- place(tokens, language) do
      {:ok, {:place_in_year, :iso_week, day}}
    end
  end

  defp place(tokens, language) do
    with :error <- now(tokens, :week, @week_now[language]),
         :error <- now(tokens, :day, @day_now[language]),
         :error <- before_week(tokens, Map.get(@before_week, language, [])),
         :error <- of_day(tokens, :week, @week[language], language) do
      of_day(tokens, :day, @day[language], language)
    end
  end

  defp now(tokens, part, questions) do
    if written(tokens) in Enum.map(questions, &without_spaces/1) do
      {:ok, {:place_in_year, part, []}}
    else
      :error
    end
  end

  # `numéro de semaine du 5 juin`, whose last words are read as the week that June 5
  # is in.
  defp before_week(tokens, questions) do
    case asked(tokens, questions) do
      {:ok, [%Token{kind: :temporal, value: {:week_with, day, _first}} = week]} ->
        {:ok, {:place_in_year, :week, [%{week | value: day}]}}

      _no_week ->
        :error
    end
  end

  defp of_day(tokens, part, questions, language) do
    with {:ok, [_ | _] = day} <- asked(tokens, questions) do
      day
      |> without_article(@articles[language])
      |> a_day(part)
    end
  end

  defp a_day([%Token{kind: :temporal} | _more] = day, part) do
    if Enum.any?(day, &(&1.kind in [:word, :malformed])) do
      :error
    else
      {:ok, {:place_in_year, part, day}}
    end
  end

  defp a_day(_tokens, _part) do
    :error
  end

  defp without_article([%Token{source: source} | rest] = tokens, articles) do
    if String.downcase(source) in articles do
      rest
    else
      tokens
    end
  end

  # The tokens between the two halves of a question, the fewest where `es … bisiesto`
  # and `es … un año bisiesto` are both what is written.
  defp asked(tokens, questions) do
    questions
    |> Enum.map(&between(tokens, &1))
    |> Enum.filter(&match?({:ok, [_ | _]}, &1))
    |> Enum.min_by(fn {:ok, between} -> length(between) end, fn -> :error end)
  end

  defp between(tokens, {before, behind}) do
    with {:ok, rest} <- taken(tokens, without_spaces(before)),
         {:ok, rest} <- taken(Enum.reverse(rest), without_spaces(behind), :last) do
      {:ok, Enum.reverse(rest)}
    end
  end

  defp taken(tokens, text, side \\ :first)

  defp taken(tokens, "", _side) do
    {:ok, tokens}
  end

  defp taken([%Token{source: source} | rest], text, side) do
    source = plain(source)

    with {:ok, left} <- cut(text, source, side) do
      taken(rest, left, side)
    end
  end

  defp taken([], _text, _side) do
    :error
  end

  defp cut(text, source, :first) do
    if String.starts_with?(text, source) do
      {:ok, String.replace_prefix(text, source, "")}
    else
      :error
    end
  end

  defp cut(text, source, :last) do
    if String.ends_with?(text, source) do
      {:ok, String.replace_suffix(text, source, "")}
    else
      :error
    end
  end

  # `ですか` is one word on some lines and two on others.
  defp without_polite(tokens) do
    case taken(Enum.reverse(tokens), @polite, :last) do
      {:ok, rest} -> Enum.reverse(rest)
      :error -> tokens
    end
  end

  defp written(tokens) do
    Enum.map_join(tokens, &plain(&1.source))
  end

  defp plain(source) do
    source
    |> String.downcase()
    |> String.replace("’", "'")
    |> without_spaces()
  end

  defp without_spaces(text) do
    String.replace(text, ~r/\s/u, "")
  end
end
