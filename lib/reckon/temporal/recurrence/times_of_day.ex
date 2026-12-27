defmodule Reckon.Temporal.Recurrence.TimesOfDay do
  @moduledoc false

  # The time a repeat comes at, `every Monday at 6pm`, and the hours it lasts,
  # `jeden Montag 9-17 Uhr`. A rule has days and no times, so the time is taken out
  # of the line before the rule is made, and put on each day after.

  alias Reckon.Token

  @at ~w(at um à a at. に)
  @from ~w(from between von zwischen de des entre desde)
  @to ~w(to until till - – — bis à a から ~ 〜 ～)

  # `between 9 and 5`, where `at 9 and 5` is two times.
  @between ~w(between zwischen entre)
  @ands ~w(and und et y)
  @until ~w(まで)

  # `a las 18:00`, whose article says nothing of its own.
  @articles ~w(las la)
  @hour_follows @at ++ @articles

  @morning ~r/a\.?\s?m\.?$/iu
  @afternoon ~r/p\.?\s?m\.?$/iu

  @time [:hour, :minute, :second]

  # Kept as they are by a day that loses its time.
  @on_its_own [:calendar]

  # The 4 of `June 1, 2027 4 times`, which is not said to be an hour.
  @two_numbers ~r/\d\s\d{1,2}$/u

  @type time :: {0..24, 0..59, 0..59}
  @type said :: [at: time()] | [during: {time(), time()}] | []

  @doc false
  # The line without its time. Two times that are no span are refused, and so is a
  # time on another clock, whose day may not be the reader's.
  @spec split([Token.t()]) :: {:ok, [Token.t()], said()} | {:error, term()}
  def split(tokens) do
    case Enum.find(tokens, &two_numbers?/1) do
      %Token{source: source} -> {:error, {:unexpected, source}}
      nil -> split_apart(tokens)
    end
  end

  defp split_apart(tokens) do
    tokens =
      tokens
      |> hours()
      |> Enum.flat_map(&parted/1)
      |> without_articles()

    case Enum.filter(tokens, &time?/1) do
      [] -> {:ok, tokens, []}
      [time] -> one(tokens, time)
      [from, to] -> span(tokens, from, to)
      [_, _, third | _] -> {:error, {:unexpected, third.source}}
    end
  end

  defp two_numbers?(%Token{kind: :temporal, value: %{hour: _hour, day: _day}, source: source}) do
    Regex.match?(@two_numbers, source)
  end

  defp two_numbers?(_token) do
    false
  end

  @doc false
  # A day and the time written with it, apart.
  @spec apart(Token.t()) :: {Token.t(), Token.t()} | Token.t()
  def apart(%Token{kind: :temporal, value: %{hour: _hour} = fields} = token) do
    {time, day} = Map.split(fields, [:time_zone | @time])

    if Enum.empty?(Map.keys(day) -- @on_its_own) do
      token
    else
      {%{token | value: day}, %{token | value: time}}
    end
  end

  def apart(token) do
    token
  end

  # `from today at 9am`
  defp parted(%Token{value: {:at, day, %{hour: _hour} = time}} = token) do
    [%{token | value: day}, %{token | value: time}]
  end

  defp parted(token) do
    case apart(token) do
      {day, time} -> [day, time]
      token -> [token]
    end
  end

  defp without_articles([%Token{} = article, %Token{} = time | rest]) do
    if spoken(article) in @articles and time?(time) do
      [time | without_articles(rest)]
    else
      [article | without_articles([time | rest])]
    end
  end

  defp without_articles(tokens) do
    tokens
  end

  # `between 9 and 5pm`
  defp hours([
         %Token{} = between,
         %Token{kind: :number, value: hour} = number,
         %Token{} = link,
         %Token{kind: :temporal, value: %{hour: finish}} = time
         | rest
       ])
       when is_integer(hour) and hour in 0..23 do
    if spoken(between) in @between and spoken(link) in @ands do
      start = %{hour: in_half(hour, finish, time.source)}

      [between, %{number | kind: :temporal, value: start}, link, time | hours(rest)]
    else
      [between | hours([number, link, time | rest])]
    end
  end

  # `täglich um 9`
  defp hours([%Token{} = at, %Token{kind: :number, value: hour} = number | rest])
       when is_integer(hour) and hour in 0..23 do
    if spoken(at) in @hour_follows and
         not match?([%Token{kind: kind} | _] when kind != :word, rest) do
      [at, %{number | kind: :temporal, value: %{hour: hour}} | hours(rest)]
    else
      [at | hours([number | rest])]
    end
  end

  defp hours([token | rest]) do
    [token | hours(rest)]
  end

  defp hours([]) do
    []
  end

  # The 2 of `between 2 and 5pm` is in the afternoon, and the 10 of `between 10 and
  # 2am` at night.
  defp in_half(hour, finish, source) when hour < 12 do
    if (Regex.match?(@afternoon, source) and hour + 12 < finish) or
         (Regex.match?(@morning, source) and hour > finish) do
      hour + 12
    else
      hour
    end
  end

  defp in_half(hour, _finish, _source) do
    hour
  end

  defp time?(%Token{kind: :temporal, value: %{hour: _hour} = fields}) do
    Enum.empty?(Map.keys(fields) -- [:calendar, :time_zone | @time])
  end

  defp time?(_token) do
    false
  end

  defp one(tokens, time) do
    with {:ok, at} <- on_clock(time) do
      index = Enum.find_index(tokens, &(&1 == time))

      {:ok, blank(tokens, [index | beside(tokens, index - 1, @at)]), [at: at]}
    end
  end

  defp span(tokens, from, to) do
    first = Enum.find_index(tokens, &(&1 == from))
    last = length(tokens) - 1 - Enum.find_index(Enum.reverse(tokens), &(&1 == to))
    between = Enum.slice(tokens, (first + 1)..(last - 1)//1)

    with {:ok, start} <- on_clock(from),
         {:ok, finish} <- on_clock(to),
         :ok <- spanned(between, Enum.at(tokens, max(first - 1, 0)), {start, finish}, to) do
      around = beside(tokens, first - 1, @from) ++ beside(tokens, last + 1, @until)

      {:ok, blank(tokens, Enum.to_list(first..last) ++ around), [during: {start, finish}]}
    end
  end

  defp spanned([%Token{} = link], before, {start, finish}, _to) when start != finish do
    if spoken(link) in @to or (spoken(link) in @ands and spoken(before) in @between) do
      :ok
    else
      {:error, {:unexpected, link.source}}
    end
  end

  defp spanned(_between, _before, _times, to) do
    {:error, {:unexpected, to.source}}
  end

  defp on_clock(%Token{value: %{time_zone: _zone}, source: source}) do
    {:error, {:unexpected, source}}
  end

  defp on_clock(%Token{value: %{hour: hour} = fields}) do
    {:ok, {hour, whole(Map.get(fields, :minute, 0)), whole(Map.get(fields, :second, 0))}}
  end

  defp whole(value) do
    trunc(value)
  end

  defp beside(_tokens, index, _words) when index < 0 do
    []
  end

  defp beside(tokens, index, words) do
    case Enum.at(tokens, index) do
      %Token{} = token -> index_of(spoken(token) in words, index)
      nil -> []
    end
  end

  defp index_of(true, index) do
    [index]
  end

  defp index_of(false, _index) do
    []
  end

  defp blank(tokens, indices) do
    tokens
    |> Enum.with_index()
    |> Enum.map(fn {token, index} ->
      if index in indices do
        %{token | kind: :word, value: "", source: ""}
      else
        token
      end
    end)
  end

  defp spoken(%Token{source: source}) do
    String.downcase(source)
  end
end
