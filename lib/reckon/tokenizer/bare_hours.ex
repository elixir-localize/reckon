defmodule Reckon.Tokenizer.BareHours do
  @moduledoc false

  # Two numbers after a day are the hours from one to the other: `every Monday 9 to 5`,
  # `mañana de 9 a 18`, `montags von 9 bis 18`. `9 to 5` alone is two numbers, and so are
  # those with anything after them that is not a place.
  #
  # Whoever says `9 to 5` of a day means five in the afternoon, and `22 to 6` is the night.

  alias Almanac.Weekdays
  alias Reckon.{Language, Lexicon, Locales, Token}
  alias Reckon.Temporal.Recurrence.Habits

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join(tokens, locale) do
    join(tokens, Enum.any?(tokens, &Lexicon.every?(word(&1), locale)), locale)
  end

  # `Friday 9`, whose 9 was taken for the 9th.
  defp join(
         [
           %Token{kind: :temporal, value: %{day_of_week: _weekday, day: day} = fields} = named
           | rest
         ] =
           tokens,
         every?,
         locale
       )
       when not is_map_key(fields, :month) and not is_map_key(fields, :hour) do
    number = %{named | kind: :number, value: day}

    case from_to([number | rest], :times_of_day_to, locale) do
      {:ok, joined} -> [%{named | value: weekday(fields), source: weekday_name(named)} | joined]
      :error -> [hd(tokens) | join(rest, every?, locale)]
    end
  end

  defp join([%Token{} = day | rest], every?, locale) do
    case hours(rest, locale) do
      {:ok, joined} ->
        if day?(day, locale) or (every? and repeated?(day, locale)) do
          [day | joined]
        else
          [day | join(rest, every?, locale)]
        end

      :error ->
        [day | join(rest, every?, locale)]
    end
  end

  defp join([], _every?, _locale) do
    []
  end

  # `every Monday` has no `:relative`, and nor has the day of `Friday the 13th`.
  defp weekday(fields) do
    fields
    |> Map.delete(:day)
    |> Map.put(:relative, :this)
  end

  defp weekday_name(%Token{source: source}) do
    source
    |> String.split()
    |> List.first(source)
  end

  # `every day 9 to 5`, `tous les lundis de 9 à 18`. `ogni mese dal 5 al 10` is days.
  defp repeated?(%Token{value: "day"}, _locale) do
    true
  end

  defp repeated?(token, locale) do
    word = word(token)
    language = Locales.language(locale)
    workdays = Language.get(:habits_workdays, language, [])
    every = Language.get(:habits_every_workday, language, [])

    word in Enum.map(List.flatten([workdays, every]), &String.downcase/1) or
      weekday?(word, language, locale)
  end

  defp weekday?(word, language, locale) do
    plural = Language.get(:habits_plural, language)

    singular =
      if is_nil(plural) do
        word
      else
        String.replace(word, plural, "")
      end

    match?({:ok, _day}, Weekdays.resolve(singular, locale))
  end

  defp hours([%Token{kind: :number} | _rest] = tokens, locale) do
    from_to(tokens, :times_of_day_to, locale)
  end

  defp hours([%Token{} = from | rest], locale) do
    if Language.word?(:times_of_day_from, word(from), locale) do
      with {:ok, joined} <- from_to(rest, until(from, locale), locale) do
        {:ok, [from | joined]}
      end
    else
      :error
    end
  end

  defp hours([], _locale) do
    :error
  end

  # `between 9 and 17`
  defp until(from, locale) do
    if Language.word?(:link_between, word(from), locale) do
      :link_and
    else
      :times_of_day_to
    end
  end

  defp from_to(
         [%Token{kind: :number} = one, %Token{} = to, %Token{kind: :number} = another | rest],
         until,
         locale
       ) do
    if hour?(one) and hour?(another) and one.value != another.value and ends?(rest) and
         Language.word?(until, word(to), locale) do
      {:ok, [clock(one, one.value), to, clock(another, afternoon(one, another)) | rest]}
    else
      :error
    end
  end

  defp from_to(_tokens, _until, _locale) do
    :error
  end

  defp afternoon(%Token{value: from}, %Token{value: to}) do
    if to < from and from < 12 do
      to + 12
    else
      to
    end
  end

  defp hour?(%Token{value: value}) do
    is_integer(value) and value in 0..23
  end

  defp clock(token, hour) do
    %{token | kind: :temporal, value: %{hour: hour, minute: 0}, alternatives: []}
  end

  # `Monday 9 to 17 people` is no time, and nor is `Monday 9 to 17 June`.
  defp ends?([]) do
    true
  end

  defp ends?([%Token{value: :to}, %Token{kind: :zone} | _rest]) do
    true
  end

  # A city is made a zone after this.
  defp ends?([%Token{value: :to}, %Token{kind: :word, source: source} | _rest]) do
    source =~ ~r/^\p{Lu}/u
  end

  defp ends?([%Token{kind: :zone} | _rest]) do
    true
  end

  defp ends?(_rest) do
    false
  end

  defp day?(%Token{kind: :temporal, value: {:deictic, _day}}, _locale) do
    true
  end

  defp day?(%Token{kind: :temporal, value: %{hour: _hour}}, _locale) do
    false
  end

  defp day?(%Token{kind: :temporal, value: %{} = fields}, _locale) do
    is_map_key(fields, :day_of_week) or is_map_key(fields, :day)
  end

  # `Mondays 9 to 5`, `daily from 9 to 5`
  defp day?(%Token{} = token, locale) do
    time = Token.new(:temporal, %{hour: 9}, "9:00")

    Habits.arrange([token, time], locale) != [token, time]
  end

  defp word(%Token{source: source}) do
    String.downcase(source)
  end
end
