defmodule Reckon.Tokenizer.Wages do
  @moduledoc false

  # Rates that come first, as Japanese writes them: `時給2500円で8時間`, where
  # `時給` makes the amount one an hour and `で` multiplies it by how long.
  #
  # The unit of a wage was never written, so its two tokens have no place in the
  # text.
  #
  # An article does the same work after a price: `20 € la hora`, `5 € das Kilo`,
  # `20 € l'heure`. In `1時間2500円` the unit comes first.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Lexicon, Locales, Token, Units}

  @per Language.words(:wages_per)

  # Before a unit that has its article joined to it, and what that opens with.
  @of_each for {_language, {of, _article}} <- Language.table(:wages_of_each), do: of
  @each_articles for {_language, {_of, article}} <- Language.table(:wages_of_each), do: article

  @dividing [:divide, :per]
  @distances ~w(meter kilometer mile)
  @lengths ~w(second minute hour day week month quarter year)

  @every Language.entries(:wages_every)

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join([%Token{kind: :word} = word, %Token{kind: :money} = money | rest], locale) do
    case Lexicon.wage(word.source, locale) do
      {:ok, unit} -> [word, money | paid(unit, rest, locale)]
      :error -> [word | join([money | rest], locale)]
    end
  end

  # `週40時間で6週間`, `週40時間×6週間`
  def join(
        [
          %Token{source: every} = each,
          %Token{kind: :number} = number,
          %Token{kind: :unit, value: "hour"} = hours,
          %Token{} = joint,
          %Token{kind: :number} = count,
          %Token{kind: :unit, value: unit} = length | rest
        ],
        locale
      )
      when is_map_key(@every, every) and :erlang.map_get(every, @every) == unit do
    each = [%{each | kind: :word}, number, hours, Token.new(:keyword, :per, "")]

    each ++ [Token.new(:unit, unit, "") | after_rate([joint, count, length | rest], unit, locale)]
  end

  # `週8時間`
  def join(
        [
          %Token{source: every} = each,
          %Token{kind: :number} = number,
          %Token{kind: :unit, value: "hour"} = hours
        ],
        _locale
      )
      when is_map_key(@every, every) do
    [
      %{each | kind: :word},
      number,
      hours,
      Token.new(:keyword, :per, ""),
      Token.new(:unit, Map.fetch!(@every, every), "")
    ]
  end

  # `時速80キロで2時間`.
  def join(
        [
          %Token{kind: :word} = word,
          %Token{kind: :number} = number,
          %Token{kind: :unit} = distance | rest
        ],
        locale
      ) do
    case Lexicon.speed(word.source, locale) do
      {:ok, unit} -> [word, number, distance | paid(unit, rest, locale)]
      :error -> [word | join([number, distance | rest], locale)]
    end
  end

  def join(
        [
          %Token{kind: :money} = money,
          %Token{value: role} = per,
          %Token{kind: :unit} = unit | rest
        ],
        locale
      )
      when role in @dividing do
    [money, per, unit | after_rate(rest, unit.value, locale)]
  end

  # `8 hours a day for 5 days`
  def join(
        [
          %Token{kind: :unit} = unit,
          %Token{value: role} = per,
          %Token{kind: :unit} = each | rest
        ],
        locale
      )
      when role in @dividing do
    [unit, per, each | after_rate(rest, each.value, locale)]
  end

  # `8 horas al día durante 5 días`
  def join(
        [
          %Token{kind: :unit} = unit,
          %Token{source: a} = per,
          %Token{kind: :unit} = each,
          %Token{source: source} = particle | rest
        ],
        locale
      )
      when a in @per do
    if Lexicon.after_rate?(source, locale) do
      per = %{per | kind: :keyword, value: :per, alternatives: []}

      [unit, per, each | after_rate([particle | rest], each.value, locale)]
    else
      [unit, per | join([each, particle | rest], locale)]
    end
  end

  # `20 € de l'heure`
  def join([%Token{kind: :money} = money, %Token{} = first, %Token{} = second | rest], locale)
      when first.source in @of_each and second.kind == :word do
    if of_each?(second) do
      join([money, second | rest], locale)
    else
      [money | join([first, second | rest], locale)]
    end
  end

  def join([%Token{kind: :money} = money, %Token{kind: :word} = article | rest], locale) do
    case each(article, rest, locale) do
      {:ok, per, unit, rest} -> [money, per, unit | after_rate(rest, unit.value, locale)]
      :error -> [money | join([article | rest], locale)]
    end
  end

  # `1時間2500円で8時間`, and `8時間で1時間2500円`, whose `で` multiplies.
  def join(
        [
          %Token{kind: :number, value: 1} = one,
          %Token{kind: :unit} = unit,
          %Token{kind: :money} = money | rest
        ],
        locale
      ) do
    if trait?(Locales.language(locale), :particles) do
      [
        %{one | kind: :word},
        money,
        Token.new(:keyword, :per, ""),
        unit | after_rate(rest, unit.value, locale)
      ]
    else
      [one, unit | join([money | rest], locale)]
    end
  end

  def join(
        [
          %Token{kind: :unit} = length,
          %Token{} = particle,
          %Token{kind: :number, value: 1} = one,
          %Token{kind: :unit} = unit,
          %Token{kind: :money} = money | rest
        ],
        locale
      ) do
    rate = join([one, unit, money | rest], locale)

    if Lexicon.after_rate?(particle.source, locale) do
      [length, %{particle | kind: :keyword, value: :at, alternatives: []} | rate]
    else
      [length, particle | rate]
    end
  end

  # `1日2リットル`, where `1日5時間` is a day and five hours.
  def join(
        [
          %Token{kind: :number, value: 1} = one,
          %Token{kind: :unit, value: "day"} = day,
          %Token{kind: :number} = number,
          %Token{kind: :unit, value: unit} = amount
        ],
        locale
      )
      when unit not in @lengths do
    if trait?(Locales.language(locale), :particles) do
      [%{one | kind: :word}, number, amount, Token.new(:keyword, :per, ""), day]
    else
      [one, day, number, amount]
    end
  end

  # `1日8時間で5日`, `1日2リットルで1週間`
  def join(
        [
          %Token{kind: :number, value: 1} = one,
          %Token{kind: :unit, value: "day"} = day,
          %Token{kind: :number} = number,
          %Token{kind: :unit} = amount,
          %Token{said: :by} = particle | rest
        ],
        locale
      ) do
    each = [%{one | kind: :word}, number, amount, Token.new(:keyword, :per, ""), day]

    each ++ after_rate([particle | rest], "day", locale)
  end

  def join([token | rest], locale) do
    [token | join(rest, locale)]
  end

  def join([], _locale) do
    []
  end

  defp each(%Token{source: source} = article, [%Token{kind: :unit} = unit | rest], locale) do
    if String.downcase(source) in Lexicon.rate_articles(locale) do
      {:ok, %{article | kind: :keyword, value: :per}, unit, rest}
    else
      :error
    end
  end

  # `l'heure` is one word.
  defp each(%Token{source: <<letter, mark::utf8, name::binary>>} = word, rest, locale)
       when letter in [?l, ?L] and mark in [?', ?’] do
    with {:ok, unit} <- elided_unit(name, locale) do
      {:ok, Token.new(:keyword, :per, ""), %{word | kind: :unit, value: unit}, rest}
    end
  end

  defp each(_article, _rest, _locale) do
    :error
  end

  defp elided_unit(name, locale) do
    if trait?(Locales.language(locale), :elided_articles) and Units.named?(name, locale) do
      unit(name, locale)
    else
      :error
    end
  end

  defp unit(name, locale) do
    with :error <- Lexicon.unit_word(name, locale) do
      Almanac.Units.resolve(name, locale)
    end
  end

  # `時給20ユーロ/時間` has it written.
  defp paid(_unit, [%Token{value: role}, %Token{kind: :unit} | _rest] = rest, locale)
       when role in @dividing do
    join(rest, locale)
  end

  defp paid(unit, rest, locale) do
    [Token.new(:keyword, :per, ""), Token.new(:unit, unit, "") | after_rate(rest, unit, locale)]
  end

  # `時速50キロで100キロ` is how long the distance takes, and `20 km/h for 20 m²`
  # is nothing.
  defp after_rate(
         [%Token{} = particle, %Token{kind: :number} = number, %Token{kind: :unit} = unit | rest],
         each,
         locale
       ) do
    if Lexicon.after_rate?(particle.source, locale) do
      [joined(particle, unit.value, each), number, unit | join(rest, locale)]
    else
      [particle | join([number, unit | rest], locale)]
    end
  end

  defp after_rate(rest, _each, locale) do
    join(rest, locale)
  end

  defp joined(particle, length, each) do
    cond do
      Units.alike?(length, each) -> %{particle | kind: :operator, value: :times, alternatives: []}
      length in @distances -> %{particle | kind: :keyword, value: :at, alternatives: []}
      true -> %{particle | kind: :malformed, alternatives: []}
    end
  end

  defp of_each?(each) do
    String.starts_with?(each.source, @each_articles)
  end
end
