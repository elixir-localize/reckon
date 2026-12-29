defmodule Reckon.Token do
  @moduledoc """
  A single lexical item produced by `Reckon.Tokenizer`.

  A token carries its primary reading in `:kind` and `:value`, the exact source
  text it came from, and — importantly — any *alternative* readings in
  `:alternatives`.

  Alternatives exist because this language is genuinely ambiguous and the
  ambiguity cannot be resolved lexically. The clearest case is `in`: it is the
  conversion keyword in `100 celsius in fahrenheit` and the unit `inch` in
  `3 in`. A tokenizer that commits to one reading breaks the other, so the
  tokenizer reports both and `Reckon.Parser` chooses by position — keyword
  where an operator is expected, unit where an operand is expected.

  `:said` is what a word does in its sentence, such as `:from` or `:of`, where the
  language of the line names it. It is `nil` for any other token.

  A `:malformed` token is digits and points that are no number, such as `1.2.3`.
  A line with one in it is refused.

  """

  @type kind ::
          :number
          | :malformed
          | :word
          | :unit
          | :keyword
          | :operator
          | :punctuation
          | :line_ref
          | :temporal
          | :zone
          | :percentage
          | :share
          | :duration
          | :money
          | :currency
          | :tax
          | :ordinal
          | :calendar

  @type t :: %__MODULE__{
          kind: kind(),
          value: term(),
          source: String.t(),
          said: atom(),
          alternatives: keyword(),
          start: non_neg_integer() | nil,
          length: non_neg_integer() | nil
        }

  # Beside a day these may be counted from it, `2 weeks June 1`.
  @lengths_of_time ~w(second minute hour day week fortnight month quarter year decade)

  defstruct [:kind, :value, :source, :said, :start, :length, alternatives: []]

  @doc """
  Builds a token.

  ### Arguments

  * `kind` is the primary classification of the token.

  * `value` is the token's semantic value. For `:number` this is the parsed
    number, for `:unit` the resolved CLDR unit name, for `:keyword` the role
    atom, and for `:operator` the operator atom.

  * `source` is the exact text the token was read from.

  * `alternatives` is a keyword list of other readings, keyed by kind. Defaults
    to `[]`.

  ### Returns

  * A `t:Reckon.Token.t/0`.

  ### Examples

      iex> token = Reckon.Token.new(:number, 3, "3")
      iex> {token.kind, token.value, token.source}
      {:number, 3, "3"}

      iex> token = Reckon.Token.new(:keyword, :to, "in", unit: "inch")
      iex> token.alternatives
      [unit: "inch"]

  """
  @spec new(kind(), term(), String.t(), keyword()) :: t()
  def new(kind, value, source, alternatives \\ []) do
    %__MODULE__{kind: kind, value: value, source: source, alternatives: alternatives}
  end

  @doc """
  Records where in the line a token was read from.

  Spans are what an editor decorates with: highlighting, hover-to-peek, and
  click-an-answer-to-reference all need to map a character position back to the
  token that covers it. They are measured in bytes, matching Elixir's binary
  functions and the `Range` a browser's text APIs want.

  ### Arguments

  * `token` is the token to place.

  * `start` is the byte offset the token begins at.

  * `length` is how many bytes it covers.

  ### Returns

  * The token with its span recorded.

  ### Example

      iex> token = Reckon.Token.at(Reckon.Token.new(:number, 2, "02"), 4, 2)
      iex> {token.start, token.length}
      {4, 2}

  """
  @spec at(t(), non_neg_integer(), non_neg_integer()) :: t()
  def at(%__MODULE__{} = token, start, length) do
    %{token | start: start, length: length}
  end

  @doc """
  Gives a token the span covered by the tokens it was built from.

  Several passes replace a run of tokens with one — `@` and `3` become a line
  reference, `20` and `%` a percentage. The replacement covers everything the
  run did, which is what an editor needs in order to highlight `@3` as one
  thing rather than two.

  ### Arguments

  * `token` is the combined token.

  * `covering` are the tokens it was built from, in source order.

  ### Returns

  * The token spanning from the first covered token to the last. A token built
    from nothing placed is returned unchanged, so a caller need not check.

  ### Example

      iex> at = Reckon.Token.at(Reckon.Token.new(:word, "@", "@"), 0, 1)
      iex> three = Reckon.Token.at(Reckon.Token.new(:number, 3, "3"), 1, 1)
      iex> reference = Reckon.Token.new(:line_ref, 3, "@3")
      iex> token = Reckon.Token.covering(reference, [at, three])
      iex> {token.start, token.length}
      {0, 2}

  """
  @spec covering(t(), [t()]) :: t()
  def covering(%__MODULE__{} = token, covering) do
    placed = Enum.filter(covering, &(not is_nil(&1.start) and not is_nil(&1.length)))

    case placed do
      [] ->
        token

      tokens ->
        start =
          tokens
          |> Enum.map(& &1.start)
          |> Enum.min()

        finish =
          tokens
          |> Enum.map(&(&1.start + &1.length))
          |> Enum.max()

        at(token, start, finish - start)
    end
  end

  @doc """
  The text of every run of tokens from the first, longest run first.

  A name can hold words that mean something else on their own: `New Zealand`
  is a time zone inside `New Zealand dollars`, and `pounds` a unit inside
  `British pounds`. So a name is looked up as the text the reader typed rather
  than by the kinds of token it became, and the first run that is a name is the
  longest.

  ### Arguments

  * `tokens` are the tokens a name may start at the head of, in source order.

  * `maximum_length` is the most characters a run may have, which is the length
    of the longest name worth looking for.

  ### Returns

  * A list of `{text, count}`, where `count` is how many tokens the text
    covers. The text has a space wherever the reader left a gap. A token that
    was never placed ends the last run, because there is no telling where it
    stands.

  ### Example

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {:ok, tokens} = Reckon.Tokenizer.tokenize("hotel, New York", locale: english)
      iex> Reckon.Token.runs(tokens, 6)
      [{"hotel,", 2}, {"hotel", 1}]

  """
  @spec runs([t()], non_neg_integer()) :: [{String.t(), pos_integer()}]
  def runs(tokens, maximum_length) when is_list(tokens) do
    tokens
    |> Stream.take_while(&placed?/1)
    |> Stream.scan({"", nil, 0}, &appended/2)
    |> Stream.map(fn {text, _ending, count} -> {text, count} end)
    |> Enum.take_while(fn {text, _count} -> String.length(text) <= maximum_length end)
    |> Enum.reverse()
  end

  defp placed?(%__MODULE__{start: start, length: length}) do
    not is_nil(start) and not is_nil(length)
  end

  defp appended(%__MODULE__{} = token, {text, ending, count}) do
    {text <> gap(ending, token) <> token.source, token.start + token.length, count + 1}
  end

  defp gap(ending, %__MODULE__{start: start}) when is_integer(ending) and start > ending do
    " "
  end

  defp gap(_ending, _token) do
    ""
  end

  @doc """
  Returns the token's value under an alternative reading.

  ### Arguments

  * `token` is the token to read.

  * `kind` is the alternative kind to look for.

  ### Returns

  * `{:ok, value}` when the token can be read as `kind`, either because that is
    its primary kind or because it appears in `:alternatives`.

  * `:error` when the token has no such reading.

  ### Examples

      iex> token = Reckon.Token.new(:keyword, :to, "in", unit: "inch")
      iex> Reckon.Token.as(token, :unit)
      {:ok, "inch"}

      iex> token = Reckon.Token.new(:keyword, :to, "to")
      iex> Reckon.Token.as(token, :unit)
      :error

  """
  @spec as(t(), kind()) :: {:ok, term()} | :error
  def as(%__MODULE__{kind: kind, value: value}, kind) do
    {:ok, value}
  end

  def as(%__MODULE__{alternatives: alternatives}, kind) do
    Keyword.fetch(alternatives, kind)
  end

  @doc """
  Returns whether the token can be read as `kind`.

  ### Arguments

  * `token` is the token to test.

  * `kind` is the kind to test for.

  ### Returns

  * `true` or `false`.

  ### Example

      iex> token = Reckon.Token.new(:keyword, :to, "in", unit: "inch")
      iex> Reckon.Token.is?(token, :unit)
      true

  """
  @spec is?(t(), kind()) :: boolean()
  def is?(token, kind) do
    match?({:ok, _value}, as(token, kind))
  end

  @doc """
  Turns a keyword that also names a unit back into an ordinary word.

  `in` carries both readings because nothing before evaluation can tell them
  apart: `12 ft + 3 in` is inches and `19 + 22 in cash` is not, and the two are
  the same shape. Only the units failing to agree reveals which it was, and
  demoting is how that discovery is fed back — the word becomes prose, to be
  skipped like any other, rather than falling through to its *other* operator
  reading and turning `in cash` into a conversion with nothing to convert to.

  Every other token is returned unchanged, so a caller can map this over a
  whole line and compare the result to know whether anything was ambiguous.

  ### Arguments

  * `token` is the token to demote.

  ### Returns

  * An inert `:word` token when the token was an ambiguous keyword, and the
    token itself otherwise.

  ### Examples

      iex> token = Reckon.Token.new(:keyword, :to, "in", unit: "inch")
      iex> Reckon.Token.demote(token).kind
      :word

      iex> token = Reckon.Token.new(:keyword, :per, "per")
      iex> Reckon.Token.demote(token) == token
      true

  """
  @spec demote(t()) :: t()
  def demote(%__MODULE__{kind: :keyword, source: source} = token) do
    if is?(token, :unit) do
      %{token | kind: :word, value: source, alternatives: []}
    else
      token
    end
  end

  def demote(%__MODULE__{} = token) do
    token
  end

  @doc false
  # `dinner next week $50` and `Monday 3 hours`, where the week or the weekday is
  # a remark beside the amount. One with an operator, a conversion or another
  # date beside it is part of the sum.
  @spec demote_days([t()]) :: [t()]
  def demote_days(tokens) do
    cond do
      one_amount?(tokens) ->
        money? = Enum.any?(tokens, &(&1.kind == :money))

        Enum.map(tokens, &demote_moment(&1, money?))

      moments_alone?(tokens) ->
        tokens

      true ->
        tokens
        |> without_commas()
        |> demote_apart()
    end
  end

  # `Friday or June 5` is not June 5.
  defp moments_alone?(tokens) do
    values = Enum.reject(tokens, &(&1.kind in [:word, :keyword]))

    match?([_, _ | _], values) and Enum.all?(values, &(&1.kind == :temporal))
  end

  # `June rent $500` and `ran 5 km yesterday`: an amount, a day and words, with
  # nothing that says the day is part of a sum.
  defp one_amount?(tokens) do
    {words, amount} = Enum.split_with(tokens, &(&1.kind in [:word, :temporal]))

    case amount do
      [%__MODULE__{kind: :money}] ->
        Enum.any?(words, &moment?(&1, true))

      [%__MODULE__{kind: :number}, %__MODULE__{kind: :unit, value: unit}] ->
        (unit not in @lengths_of_time and Enum.any?(words, &moment?(&1, false))) or
          logged?(tokens)

      _more ->
        logged?(tokens)
    end
  end

  # `June 5 6.5 hours` and `June 5 4 h 30 min`, the hours worked on a day.
  defp logged?([%__MODULE__{} = day, %__MODULE__{kind: :number} | _more] = tokens) do
    date?(day) and tokens |> tl() |> hours?()
  end

  defp logged?(_tokens) do
    false
  end

  defp hours?([%__MODULE__{kind: :number}, %__MODULE__{kind: :unit, value: unit} | rest])
       when unit in ["hour", "minute"] do
    Enum.all?(rest, &(&1.kind == :word)) or hours?(rest)
  end

  defp hours?(_tokens) do
    false
  end

  defp demote_moment(%__MODULE__{source: source} = token, money?) do
    if moment?(token, money?) do
      %{token | kind: :word, value: source, alternatives: []}
    else
      token
    end
  end

  # A time of day is a remark beside money alone: `lunch 12:30 $20`.
  defp moment?(%__MODULE__{kind: :temporal, value: %{} = fields}, money?) do
    money? or not is_map_key(fields, :hour)
  end

  defp moment?(%__MODULE__{kind: :temporal, value: value}, _money?) do
    value != {:deictic, :now}
  end

  defp moment?(_token, _money?) do
    false
  end

  # `last Monday, 2 hours`
  defp without_commas([
         %__MODULE__{} = day,
         %__MODULE__{kind: :operator, value: :comma} = comma,
         %__MODULE__{kind: kind} = amount | rest
       ])
       when kind in [:number, :money] do
    if day?(day.value) do
      [day, %{comma | kind: :word, value: comma.source} | without_commas([amount | rest])]
    else
      [day, comma | without_commas([amount | rest])]
    end
  end

  defp without_commas([token | rest]) do
    [token | without_commas(rest)]
  end

  defp without_commas([]) do
    []
  end

  defp demote_apart(tokens) do
    [nil | tokens]
    |> Enum.zip(tokens)
    |> Enum.zip(Enum.drop(tokens, 1) ++ [nil])
    |> Enum.map(fn {{previous, token}, next} -> demote_day(token, previous, next) end)
  end

  defp demote_day(%__MODULE__{value: value, source: source} = token, previous, next) do
    remark? = day?(value) or (date?(token) and (amount?(previous) or amount?(next)))

    if remark? and not joins?(previous) and not joins?(next) do
      %{token | kind: :word, value: source, alternatives: []}
    else
      token
    end
  end

  defp day?({:day_part, day, _part}) do
    day?(day)
  end

  defp day?({:week, _offset, _first}) do
    true
  end

  defp day?({:week_of, _period, _position, _week}) do
    true
  end

  defp day?({:week_with, _day, _first}) do
    true
  end

  defp day?({:period_day, {{:week, _first}, _offset}, _position}) do
    true
  end

  defp day?(%{day_of_week: _weekday} = fields) do
    not is_map_key(fields, :month) and not is_map_key(fields, :hour)
  end

  defp day?(_value) do
    false
  end

  # `hotel $200 June 5`, `ran 5 km June 5`
  defp date?(%__MODULE__{kind: :temporal, value: {:day_part, day, _part}} = token) do
    date?(%{token | value: day})
  end

  defp date?(%__MODULE__{kind: :temporal, value: {kind, _, _}}) do
    kind in [:period_day, :stretch]
  end

  defp date?(%__MODULE__{kind: :temporal, value: %{} = fields}) do
    (is_map_key(fields, :month) or is_map_key(fields, :quarter)) and not is_map_key(fields, :hour)
  end

  defp date?(_token) do
    false
  end

  defp amount?(%__MODULE__{kind: kind}) do
    kind in [:money, :unit]
  end

  defp amount?(nil) do
    false
  end

  defp joins?(nil) do
    false
  end

  defp joins?(%__MODULE__{kind: kind}) do
    kind in [:operator, :keyword, :temporal]
  end

  @doc false
  # Whether one token is written against the next, with no space between them.
  @spec flush?(t(), t()) :: boolean()
  def flush?(%__MODULE__{start: start, length: length}, %__MODULE__{start: at})
      when is_integer(start) and is_integer(length) and is_integer(at) do
    start + length == at
  end

  def flush?(%__MODULE__{}, %__MODULE__{}) do
    false
  end

  @doc """
  Takes the longest declared name that the tokens begin with.

  Where both `rent` and `rent increase` are declared, `rent increase` is the
  one that is taken.

  ### Arguments

  * `tokens` is a list of `t:Reckon.Token.t/0`.

  * `names` is a `MapSet` of the names a sheet has declared.

  ### Returns

  * `{:ok, name, rest}` where `rest` is the tokens after the name, or

  * `:error` if the tokens begin with none.

  ### Examples

      iex> tokens = [Reckon.Token.new(:word, "rent", "rent")]
      iex> Reckon.Token.take_name(tokens, MapSet.new(["rent"]))
      {:ok, "rent", []}

      iex> tokens = [Reckon.Token.new(:word, "rent", "rent")]
      iex> Reckon.Token.take_name(tokens, MapSet.new())
      :error

  """
  @spec take_name([t()], MapSet.t(String.t())) :: {:ok, String.t(), [t()]} | :error
  def take_name(tokens, names) when is_list(tokens) do
    words = Enum.take_while(tokens, &(&1.kind == :word))

    words
    |> Enum.count()
    |> countdown()
    |> Enum.find_value(:error, fn length ->
      name =
        words
        |> Enum.take(length)
        |> Enum.map_join(" ", & &1.source)

      if MapSet.member?(names, name) do
        {:ok, name, Enum.drop(tokens, length)}
      end
    end)
  end

  defp countdown(0) do
    []
  end

  defp countdown(count) do
    Enum.to_list(count..1//-1)
  end
end
