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

  alias Reckon.{Language, Locales, Token}
  alias Reckon.Temporal.Week

  # The weeks of ISO 8601.
  @iso_weeks {1, 4}

  @marks ["?", "？", "."]

  # What makes a question polite.
  @polite Language.words(:calendar_fact_polite)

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
    week_number(date, Week.week_rule(locale))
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
    case asked(tokens, Language.get(:calendar_fact_leap, language)) do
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
    with :error <- now(tokens, :week, Language.get(:calendar_fact_week_now, language)),
         :error <- now(tokens, :day, Language.get(:calendar_fact_day_now, language)),
         :error <- before_week(tokens, Language.get(:calendar_fact_before_week, language, [])),
         :error <- of_day(tokens, :week, Language.get(:calendar_fact_week, language), language) do
      of_day(tokens, :day, Language.get(:calendar_fact_day, language), language)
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
      |> without_article(Language.get(:calendar_fact_articles, language))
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
    Enum.find_value(@polite, tokens, fn polite ->
      case taken(Enum.reverse(tokens), polite, :last) do
        {:ok, rest} -> Enum.reverse(rest)
        :error -> nil
      end
    end)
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
