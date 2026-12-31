defmodule Reckon.Tokenizer.AfternoonHours do
  @moduledoc false

  # The five of `tomorrow at 5` is in the afternoon, in a language whose hours are said with
  # AM and PM: nobody who means five in the morning leaves that out. From seven on, an hour
  # is as likely to be the one of the morning, and is read as it is written.
  #
  # Only an hour of a day is one of these. `5:30 in Berlin` is a clock, `05:00` has the zero
  # that a clock of 24 hours writes, and `tomorrow morning at 5` says which it is.
  #
  # A number that is not yet known to be an hour, as in `every Monday after 5`, is read so by
  # `Reckon.Temporal.Recurrence.TimesOfDay`.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Lexicon, Locales, Token}
  alias Reckon.Temporal.Recurrence.DayParts
  alias Reckon.Tokenizer.SeveralDays

  @hours 1..6
  @half ~r/(?<!\p{L})([ap])\.?\s?m(?!\p{L})/iu

  # `2027-06-05 5:00` and `5:00 UTC` are on a clock of 24 hours.
  @on_a_clock ~r/\d{4}-\d\d-\d\d|(?<!\p{L})(?:UTC|GMT|Z)(?!\p{L})/u

  # The `at 3` of `every Monday at 3 sites`
  @bare_hour ~r/(\p{L}+)\s+\d\d?$/u

  @doc false
  # Whether an hour with nothing beside it is one after noon.
  @spec said?(integer(), Locales.tag()) :: boolean()
  def said?(hour, locale) do
    hour in @hours and trait?(Locales.language(locale), :am_and_pm)
  end

  @doc false
  @spec mark([Token.t()], String.t(), Locales.tag()) :: [Token.t()]
  def mark(tokens, text, locale) do
    tokens = counted(tokens, text, locale)

    if trait?(Locales.language(locale), :am_and_pm) and hour?(tokens) and
         of_a_day?(tokens, locale) and not settled?(tokens, text, locale) do
      later(
        tokens,
        %{text: text, morning?: in_the_morning?(text), between?: false, locale: locale},
        locale
      )
    else
      tokens
    end
  end

  defp hour?(tokens) do
    Enum.any?(tokens, &(hour(&1) in @hours))
  end

  defp of_a_day?(tokens, locale) do
    SeveralDays.repeats?(tokens, locale) or
      Enum.any?(tokens, &(with_day?(&1) or SeveralDays.day?(&1)))
  end

  # Whatever part of the day the line names is that of its hours.
  defp settled?(tokens, text, locale) do
    Regex.match?(@on_a_clock, text) or
      Enum.any?(tokens, &(not is_nil(DayParts.named_by(&1, locale)))) or
      ~r/\p{L}+/u
      |> Regex.scan(text)
      |> Enum.any?(fn [word] ->
        not is_nil(DayParts.named_by(Token.new(:word, word, word), locale))
      end)
  end

  defp in_the_morning?(text) do
    halves = Regex.scan(@half, text, capture: :all_but_first)

    match?([_ | _], halves) and Enum.all?(halves, &(&1 in [["a"], ["A"]]))
  end

  # ── The hours ──

  defp later([%Token{} = from, %Token{value: joined} = link, %Token{} = to | rest], said, locale) do
    said = %{said | between?: said.between? or between?(from, locale)}
    pair? = (joined == :to or (joined == :intersect and said.between?)) and time?(to)

    if pair? and not is_nil(hour(from)) do
      {from, to} = span(from, to, said)

      [from, link, to | later(rest, %{said | between?: false}, locale)]
    else
      [alone(from, said) | later([link, to | rest], said, locale)]
    end
  end

  defp later(tokens, said, _locale) do
    Enum.map(tokens, &alone(&1, said))
  end

  # `5 to 7` is after noon at both ends, `6 to 2pm` begins in the morning, and `1pm to 5` ends
  # in the afternoon.
  defp span(from, to, said) do
    {first, last} = {hour(from), hour(to)}

    cond do
      bare?(from, said) and last > first ->
        both_after_noon(from, to, said)

      bare?(to, said) and last <= first and last + 12 > first ->
        {from, after_noon(to)}

      true ->
        {from, to}
    end
  end

  defp both_after_noon(from, to, said) do
    {first, last} = {hour(from), hour(to)}

    cond do
      last < 12 and unsaid?(to, said) -> {after_noon(from), after_noon(to)}
      last > first + 12 -> {after_noon(from), to}
      true -> {from, to}
    end
  end

  defp alone(token, said) do
    if bare?(token, said) and not said.morning? do
      after_noon(token)
    else
      token
    end
  end

  defp bare?(token, said) do
    hour(token) in @hours and unsaid?(token, said)
  end

  # Neither AM nor PM, and no zero before it. The 2 of `June 5, 2027 2 times` is no hour, and
  # a name for a time has the hour that it was given.
  defp unsaid?(token, said) do
    written = written(token, said.text)

    says_hour?(written, said.locale) and not Regex.match?(@half, written) and
      not Regex.match?(~r/\d\s\d{1,2}$/u, written) and
      not Regex.match?(~r/(?<![\d:.\/-])0#{hour(token)}(?!\d?[-\/])/, written)
  end

  # `5` and `five`
  defp says_hour?(written, locale) do
    written =~ ~r/\d/ or
      ~r/\p{L}+/u
      |> Regex.scan(written)
      |> Enum.any?(fn [word] ->
        match?({:ok, _number}, Lexicon.number(String.downcase(word), locale))
      end)
  end

  defp after_noon(%Token{value: {:at, day, %{hour: hour} = time}} = token) do
    %{token | value: {:at, day, %{time | hour: hour + 12}}}
  end

  defp after_noon(%Token{value: %{hour: hour} = fields} = token) do
    %{token | value: %{fields | hour: hour + 12}}
  end

  # ── What is counted ──

  # `every Monday at 3 sites` is no time, and `Monday at 3 sales meeting` is one.
  defp counted([%Token{} = moment, %Token{kind: :word} = things | rest], text, locale) do
    if not match?([%Token{kind: :word} | _], rest) and things?(things, locale) and
         counts?(moment, text, locale) do
      [%{moment | kind: :malformed}, things | rest]
    else
      [moment | counted([things | rest], text, locale)]
    end
  end

  defp counted([token | rest], text, locale) do
    [token | counted(rest, text, locale)]
  end

  defp counted([], _text, _locale) do
    []
  end

  defp things?(%Token{source: source, said: said}, locale) do
    is_nil(said) and trait?(Locales.language(locale), :plural_in_s) and
      source =~ ~r/^\p{Ll}{2,}[^\Ws]s$/u and
      not SeveralDays.repeats?([Token.new(:word, source, source)], locale)
  end

  # The `las` of `a las 3` is said of hours only.
  defp counts?(%Token{} = moment, text, locale) do
    hour = hour(moment)
    number = Regex.run(@bare_hour, written(moment, text))

    case is_integer(hour) and hour > 1 and number do
      [_all, before] ->
        before = String.downcase(before)

        [before] in Lexicon.at(locale) and
          not Language.word?(:day_numbers_articles, before, locale)

      _no_count ->
        false
    end
  end

  # ── A token ──

  defp hour(%Token{kind: :temporal, value: {:at, _day, %{hour: hour}}}) do
    hour
  end

  defp hour(%Token{kind: :temporal, value: %{hour: hour}}) do
    hour
  end

  defp hour(_token) do
    nil
  end

  # A time and no day.
  defp time?(%Token{value: value} = token) do
    is_map(value) and not is_nil(hour(token)) and not with_day?(token)
  end

  defp with_day?(%Token{kind: :temporal, value: {:at, _day, _time}}) do
    true
  end

  defp with_day?(%Token{kind: :temporal, value: %{hour: _hour} = fields}) do
    is_map_key(fields, :day) or is_map_key(fields, :day_of_week)
  end

  defp with_day?(_token) do
    false
  end

  defp between?(%Token{source: source}, locale) do
    Language.word?(:link_between, String.downcase(source), locale)
  end

  defp written(%Token{start: start, length: length}, text)
       when is_integer(start) and is_integer(length) and start + length <= byte_size(text) do
    binary_part(text, start, length)
  end

  defp written(_token, _text) do
    ""
  end
end
