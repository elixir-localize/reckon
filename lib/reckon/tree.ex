defmodule Reckon.Tree do
  @moduledoc """
  What a line means, as a tree that is the same in every language.

  `Reckon.parse/2` and the `:tree` of a `Reckon.Line` give one. `in 3 days`,
  `in 3 Tagen` and `3日後` are one tree, and so are `half of 50` and `50の半分`. The
  tree and the reader's locale and clock are all that the answer depends on.

  `Reckon.Grammar` says which phrases make which tree.

  ## Values

  * `{:number, number}` is a number, and `{:percent, number}` a percentage.

  * `{:quantity, number, unit}` is that many of a unit, by its CLDR name, and
    `{:unit, unit}` the unit alone.

  * `{:length, parts}` is a length of time in months and days, as a keyword list.

  * `{:money, code, number}` is an amount of a currency.

  * `{:tax, name, rate}` is a sales tax. The rate is `nil` until the sheet gives it.

  * `{:variable, name}` is a name the sheet has declared, and `{:line, number}` the
    answer of another line.

  A name may stand wherever its value could, a date's for a date.

  ## Days and times

  * `{:date, year, month, day}`, `{:month, year, month}`,
    `{:quarter, year, quarter}`, `{:half, year, half}` and `{:year, year}` are what
    they say. The year is a `t:year/0`, since a reader seldom gives it, and 44 BC is
    -43.

  * `{:holiday, year, name}` is a day that has a name, by its English one, in a
    year: `{:holiday, 2027, "Easter Sunday"}`.

  * `{:day, :coming, day}` is the next day of a month with that number, `the 15th`.

  * `{:weekday, side, day}` is a weekday from 1, a Monday, to 7. The side is
    `:coming`, `:next` or `:last`.

  * `{:named_day, day, date}` is a date with its weekday, which has to be right.
    With a `{:day, :coming, day}` it is the next day that is both, `Friday the
    13th`, and with a `{:day, :last, day}` the last one before today.

  * `{:relative, unit, offset}` is a day, a week, a weekend, a month, a quarter
    or a year, counted from the one it is now. Today is `{:relative, :day, 0}`.

  * `{:nth, position, part, period}` is a part of a period by its place in it. The
    part is `:day`, `:week`, `:weekend` or `{:weekday, day}`, and the last is -1. An
    `:iso_week` is one of `2027-W10`, which begins on a Monday in every language.

  * `{:stretch, part, period}` is the `:early`, `:middle` or `:late` part of a
    period. It is no one day, so it is answered with the period.

  * `{:day_part, part, day}` is a part of a day, `:morning`, `:afternoon`,
    `:evening` or `:night`, and what some languages have besides. It names no hour.

  * `{:weekday_in, day, week}` is a weekday of a week.

  * `{:week_of, day}` is the week a day is in.

  * `:now` is the moment the line is read.

  * `{:time, hour, minute, second}` is a time of day. The hour is 24 at the end of
    a day, and more in a night that runs on into the next: `Friday night at 1` is
    hour 25 of the Friday.

  * `{:at, day, time}` is a time on a day, and `{:in_zone, value, zone}` a value in
    a time zone. `{:in_calendar, calendar, date}` is a date of another calendar.

  * `{:decade, year}` is some year of the ten from `year`: `the 1560s` is
    `{:decade, 1560}`. `{:approximate, {:year, year}}` is about that year, `circa
    1955`.

  ## Operations

  * `{:add, left, right}`, `{:sub, left, right}`, `{:mul, left, right}`,
    `{:div, left, right}`, `{:mod, left, right}`, `{:pow, left, right}`,
    `{:neg, value}` and `{:factorial, value}` are arithmetic. A date takes a length
    of time to the right of `:add` and `:sub`. `:mod` is what is left after a
    division, and has the sign of what is divided by.

  * `{:of, rate, value}`, `{:on, rate, value}` and `{:off, rate, value}` take, add
    and leave out a percentage or a tax.

  * `{:at_price, count, price}` is a number of things at a price for each.

  * `{:convert, value, target}` is a value in another unit, currency, time zone or
    calendar. The target is a `t:target/0`.

  * `{:span, from, to}` is the time from one end to the other, and
    `{:both, left, right}` what two spans share.

  * `{:lasting, moment, length}` is the time from a moment on, `Monday at 9am for 2
    hours`, whose length is a `{:quantity, 2, "hour"}`.

  * `{:together, left, right}` is two answers on one line, `sunrise and sunset` or
    `Christmas and Easter`, and another of the same to the right where there are more.
    The `:nearest` of a date in one is the next.

  ## Questions

  * `{:until, unit, moment}` and `{:since, unit, moment}`, whose unit is `:length`
    where none was asked for, count to and from a moment. The `:nearest` of a date
    they count to is the next, and of one they count from the last.

  * `{:workdays, count, from}` is the day so many working days from another, and
    `{:workdays_between, from, to}` is how many there are, from the first day of
    `from` to the last of `to`. `{:weekdays_between, weekday, from, to}` is how
    many of one weekday there are, and a weekend is counted by its first day.

  * `{:workday?, day}` is whether a day is a working day, and `{:weekday_of, day}`
    which weekday it is. `{:place_in_year, part, day}` is the number, in its year, of
    the `:day` or of the `:week` it is in, or the `:iso_week`, and `{:leap_year?,
    year}` whether a year is one.

  * `{:repeat, {interval, unit}, which, bounds}` is a day that comes round. `which`
    has the `:weekdays`, as pairs of a position or `nil` and a day, the `:days` of
    the month, the `:months` and the `:position` among them, or the `:holiday` by
    its name. Where the days are so many before or after those, `:away` is how many,
    -3 for three before and `{-2, "month"}` or `{-2, "workday"}` for other units, and
    `:except` leaves out some of those. Several days of a year are a list, `:any`, of
    such a `which` for each, and `:through` is the last day of each stretch of them.
    `:lasts` is how long each lasts, `{3, "day"}`. Where the days are of a week and of a
    year, or of a month, the pair is `:several`, and each of `:any` a pair of its own
    interval and unit and its `which`.

    `bounds` has the days it runs `:from` and `:until`, the length it goes on `:for`,
    as a number and a unit, and how many `:times` it comes.

    It has the time it is `:at`, the pair it lasts `:during`, or the `:part` of the
    day, `:morning`, and a list where there are several. The `:zone` is that of the
    clock they are on. A repeat of a unit shorter than a day has times for the days
    it runs `:from` and `:until`.

    The days it leaves out, `:except`, are each a day as above, which may be of
    `:every` year and month, `{:year, year}`, `{:weekday, day}`, `{:weekday,
    position, day}` in each month, `{:through, from, to}`, `{:away, away, day}` for
    one so far from another, or `{:place, position, which}` among all the days of the
    repeat, where `which` is `:all` or a list of weekdays.

  * `{:what_percent, kind, part, whole}`, `{:whole, part, rate}`,
    `{:proportion, a, b, c}` and `{:per, value, unit}` have an unknown: `20 is what
    % of 200`.

  * `{:difference, a, b}` is how far apart two values are, whichever is larger.

  * `{:aggregate, wanted, values}` is the `:sum`, the `:average`, the `:median`,
    the `:minimum` or the `:maximum` of the values listed on one line, or of the
    whole numbers `{:through, from, to}`.

  * `{:zone_difference, a, b}` is how far apart the clocks of two time zones are.

  * `{:finance, kind, amounts}` is a loan or a deposit.

  * `{:sky, event, day, zone}` is when the sun or the moon rises or sets, what the
    moon looks like, how much `:daylight` there is, or when the moon is next or
    was last at a phase, `:next_full_moon`. The day and the zone are `nil` where the line has none,
    and the day of `next sunset` is `:next`.
    A city that no time zone is named for is `{:point, {longitude, latitude}, zone}`.

  ## What can be relied on

  A node listed here keeps its shape within a major version. A minor version may
  add a node, or read a line as a different tree, so code that takes one apart
  needs a clause for a node it does not know.

  """

  alias Reckon.{Percentage, Rate, SalesTax}
  alias Reckon.Sky.Phases
  alias Reckon.Temporal.Recurrence.DayParts
  alias Reckon.Temporal.Zones

  @powers %{2 => "square-", 3 => "cubic-"}

  @arithmetic [:add, :sub, :mul, :div, :mod, :pow]
  @proportions [:of, :on, :off]
  @periods [:day, :week, :weekend, :month, :quarter, :year]
  @comparisons [:percent_of, :percent_off, :percent_more, :percent_less]
  @events [:sunrise, :sunset, :moonrise, :moonset, :moon_phase, :daylight | Phases.events()]
  @aggregates [:sum, :average, :median, :minimum, :maximum]
  @sides [:coming, :next, :last]
  @moments [
    :date,
    :holiday,
    :month,
    :quarter,
    :half,
    :year,
    :weekday,
    :named_day,
    :relative,
    :stretch,
    :day_part,
    :week_of,
    :time,
    :at,
    :in_zone,
    :in_calendar
  ]
  @pairs [:span, :both, :together, :at_price, :lasting]

  # Those with one part that is a node, those whose second part alone is one, and those with
  # two.
  @one_part [:neg, :factorial, :week_of, :workday?, :weekday_of, :leap_year?, :approximate]
  @named_parts [:until, :since, :workdays, :place_in_year, :stretch, :day_part] ++
                 [:weekday_in, :named_day, :in_calendar]
  @two_parts @arithmetic ++
               @proportions ++
               @pairs ++ [:at, :convert, :workdays_between, :whole, :difference]

  @kinds [
           :now,
           :day,
           :number,
           :percent,
           :quantity,
           :unit,
           :length,
           :money,
           :tax,
           :variable,
           :line,
           :approximate,
           :decade,
           :nth,
           :weekday_in,
           :neg,
           :factorial,
           :convert,
           :until,
           :since,
           :workdays,
           :workdays_between,
           :weekdays_between,
           :workday?,
           :weekday_of,
           :place_in_year,
           :leap_year?,
           :repeat,
           :what_percent,
           :whole,
           :proportion,
           :difference,
           :aggregate,
           :zone_difference,
           :per,
           :finance,
           :sky
         ] ++ @moments ++ @arithmetic ++ @proportions ++ @pairs

  @typedoc """
  The year of a date: a number, the one that puts the date nearest to today, the
  next or the last time it comes, or one counted from this year.
  """
  @type year :: integer() | :nearest | :next | :last | {:relative, integer()}

  @typedoc "A day, or a longer or shorter time."
  @type moment ::
          :now
          | {:date, year(), 1..13, 1..31}
          | {:holiday, year(), String.t()}
          | {:day, :coming | :last, 1..31}
          | {:month, year(), 1..13}
          | {:quarter, year(), 1..4}
          | {:half, year(), 1..2}
          | {:year, year()}
          | {:weekday, :coming | :next | :last, 1..7}
          | {:named_day, 1..7, t()}
          | {:relative, :day | :week | :weekend | :month | :quarter | :year, integer()}
          | {:nth, integer(), :day | :week | :iso_week | :weekend | {:weekday, 1..7}, t()}
          | {:weekday_in, 1..7, t()}
          | {:stretch, :early | :middle | :late, t()}
          | {:day_part, atom(), t()}
          | {:week_of, t()}
          | {:time, 0..29, 0..59, 0..59}
          | {:at, t(), t()}
          | {:in_zone, t(), String.t()}
          | {:in_calendar, module(), t()}
          | {:decade, integer()}
          | {:approximate, {:year, integer()}}

  @typedoc """
  How often something comes round: so many days, weeks, months or years apart, or hours and
  shorter.
  """
  @type every :: {pos_integer(), String.t()}

  @typedoc "How far one day is from another, in days or in another unit."
  @type away :: integer() | {integer(), String.t()}

  @typedoc """
  Which days come round.

  * `:weekdays` has pairs of a place in the month and a weekday, and a place of `nil` is
    every one.

  * `:days` are days of the month, of which the last is -1, `:months` those they are in,
    and `:position` which of all of them.

  * `:holiday` is a day of the year by its name.

  * `:away` is how far the days are from those.

  * `:through` is the last day of a stretch that begins with each, and `:lasts` how long
    each lasts.

  * `:any` has a list of these for each of several kinds of day.

  """
  @type which :: [
          {:weekdays, [{integer() | nil, 1..7}]}
          | {:days, [integer()]}
          | {:months, [1..12]}
          | {:position, [integer()]}
          | {:holiday, String.t()}
          | {:away, away()}
          | {:through, left_out()}
          | {:lasts, every()}
          | {:any, [which() | {every(), which()}]}
        ]

  @typedoc "A time of day, whose hour is over 23 in a night that runs on."
  @type clock :: {:time, 0..29, 0..59, 0..59}

  @typedoc "A day or days that a repeat leaves out."
  @type left_out ::
          {:date, integer() | :every, 1..12 | :every, integer()}
          | {:month, integer() | :every, 1..12}
          | {:year, integer()}
          | {:holiday, integer() | :every, String.t()}
          | {:weekday, 1..7}
          | {:weekday, integer(), 1..7}
          | {:through, left_out(), left_out()}
          | {:away, away(), left_out()}
          | {:place, integer(), :all | [1..7]}

  @typedoc """
  When a repeat begins and ends, and what is said of each of its days.

  Each is said once, and there is one at the most of `:at`, `:during` and `:part`.
  """
  @type bounds :: [
          {:from | :until, Date.t() | clock()}
          | {:for, every()}
          | {:times, pos_integer()}
          | {:at, clock() | [clock()]}
          | {:during, {clock(), clock()} | [{clock(), clock()}]}
          | {:part, atom() | [atom()]}
          | {:zone, String.t()}
          | {:except, [left_out()]}
        ]

  @typedoc "What a value can be converted to."
  @type target ::
          {:unit, String.t()}
          | {:unit_or_currency, String.t(), atom()}
          | {:currency, atom()}
          | {:zone, String.t()}
          | {:calendar, module()}
          | {:preferred, atom()}
          | t()

  @type t ::
          {:number, number() | Decimal.t()}
          | {:percent, number() | Decimal.t()}
          | {:quantity, number() | Decimal.t(), String.t()}
          | {:unit, String.t()}
          | {:length, keyword(integer())}
          | {:money, atom(), number() | Decimal.t()}
          | {:tax, String.t(), number() | nil}
          | {:variable, String.t()}
          | {:line, pos_integer()}
          | moment()
          | {:neg, t()}
          | {:factorial, t()}
          | {:add | :sub | :mul | :div | :mod | :pow, t(), t()}
          | {:of | :on | :off, t(), t()}
          | {:at_price, t(), t()}
          | {:convert, t(), target()}
          | {:span, t(), t()}
          | {:both, t(), t()}
          | {:together, t(), t()}
          | {:lasting, t(), t()}
          | {:until, String.t() | :length, t()}
          | {:since, String.t() | :length, t()}
          | {:workdays, integer(), t()}
          | {:workdays_between, t(), t()}
          | {:weekdays_between, 1..7, t(), t()}
          | {:workday?, t()}
          | {:weekday_of, t()}
          | {:place_in_year, :week | :iso_week | :day, t()}
          | {:leap_year?, t()}
          | {:repeat, every() | :several, which(), bounds()}
          | {:what_percent, atom(), t(), t()}
          | {:whole, t(), t()}
          | {:proportion, t(), t(), t()}
          | {:difference, t(), t()}
          | {:aggregate, atom(), [t()] | {:through, integer(), integer()}}
          | {:zone_difference, String.t(), String.t()}
          | {:per, t(), String.t()}
          | {:finance, atom(), map()}
          | {:sky, atom(), t() | :next | :last | nil,
             String.t() | {:point, {float(), float()}, String.t()} | nil}

  @doc false
  # The tree of what `Reckon.Parser.parse/2` gives. `today` is taken out of the
  # rule of a repeat, whose days are counted from it.
  @spec from_ast(Reckon.Parser.ast(), Date.t()) :: t()
  def from_ast(ast, today) do
    node(ast, today)
  end

  @doc false
  # The tree with a name where it has the value of the name, for a line that was
  # read by its values: `rent split 3 ways` has `rent` in it. A value that is in
  # the tree twice may be written in the line as well, and both stay.
  @spec put_name(t(), String.t(), t()) :: t()
  def put_name(tree, name, value) do
    variable = {:variable, name}
    named = replace(tree, value, variable)

    if count(tree, value) == 1 and count(tree, variable) == 0 and valid?(named) do
      named
    else
      tree
    end
  end

  defp replace(value, value, variable) do
    variable
  end

  defp replace(node, value, variable) when is_tuple(node) do
    node
    |> Tuple.to_list()
    |> replace(value, variable)
    |> List.to_tuple()
  end

  defp replace(nodes, value, variable) when is_list(nodes) do
    Enum.map(nodes, &replace(&1, value, variable))
  end

  defp replace(%{} = parts, value, variable) when not is_struct(parts) do
    Map.new(parts, fn {key, part} -> {key, replace(part, value, variable)} end)
  end

  defp replace(other, _value, _variable) do
    other
  end

  defp count(value, value) do
    1
  end

  defp count(node, value) when is_tuple(node) do
    node
    |> Tuple.to_list()
    |> count(value)
  end

  defp count(nodes, value) when is_list(nodes) do
    Enum.sum_by(nodes, &count(&1, value))
  end

  defp count(%{} = parts, value) when not is_struct(parts) do
    parts
    |> Map.values()
    |> count(value)
  end

  defp count(_other, _value) do
    0
  end

  @doc """
  A tree with a function applied to each of its nodes, from the top down.

  The function is given a node and returns one, whose own parts are walked next. So a
  function that changes a node of one kind and returns every other as it stands changes
  that kind wherever it is.

  The parts of a `{:repeat, every, which, bounds}` are lists of its own and no nodes, and
  are not walked, and neither is a `t:year/0`.

  ### Arguments

  * `tree` is a `t:t/0`.

  * `function` takes a node and returns a node.

  ### Returns

  * A tree.

  ### Examples

      iex> tree = {:add, {:variable, "rent"}, {:money, :EUR, 80}}
      iex> Reckon.Tree.prewalk(tree, fn
      ...>   {:variable, "rent"} -> {:money, :EUR, 1200}
      ...>   node -> node
      ...> end)
      {:add, {:money, :EUR, 1200}, {:money, :EUR, 80}}

  """
  @spec prewalk(t(), (t() -> t())) :: t()
  def prewalk(tree, function) when is_function(function, 1) do
    node = function.(tree)
    {parts, whole} = apart(node)

    parts
    |> Enum.map(&prewalk(&1, function))
    |> whole.()
  end

  @doc """
  Every node of a tree, each before its own parts.

  The parts of a repeat are no nodes, as for `prewalk/2`.

  ### Arguments

  * `tree` is a `t:t/0`.

  ### Returns

  * A list of nodes, the first of which is the tree.

  ### Examples

      iex> Reckon.Tree.nodes({:add, {:number, 2}, {:neg, {:number, 3}}})
      [{:add, {:number, 2}, {:neg, {:number, 3}}}, {:number, 2}, {:neg, {:number, 3}}, {:number, 3}]

  """
  @spec nodes(t()) :: [t(), ...]
  def nodes(tree) do
    {parts, _whole} = apart(tree)

    [tree | Enum.flat_map(parts, &nodes/1)]
  end

  # The parts of a node that are nodes, and what puts them together again.
  defp apart({:nth, position, part, period}) do
    {[period], fn [period] -> {:nth, position, part, period} end}
  end

  defp apart({kind, value, name}) when kind in [:in_zone, :per] do
    {[value], fn [value] -> {kind, value, name} end}
  end

  defp apart({kind, name, value}) when kind in @named_parts do
    {[value], fn [value] -> {kind, name, value} end}
  end

  defp apart({kind, value}) when kind in @one_part do
    {[value], fn [value] -> {kind, value} end}
  end

  defp apart({kind, left, right}) when kind in @two_parts do
    {[left, right], fn [left, right] -> {kind, left, right} end}
  end

  defp apart({kind, name, from, to}) when kind in [:weekdays_between, :what_percent] do
    {[from, to], fn [from, to] -> {kind, name, from, to} end}
  end

  defp apart({:proportion, a, b, c}) do
    {[a, b, c], fn [a, b, c] -> {:proportion, a, b, c} end}
  end

  defp apart({:aggregate, wanted, values}) when is_list(values) do
    {values, &{:aggregate, wanted, &1}}
  end

  # How often interest is added is a name and no node.
  defp apart({:finance, kind, %{} = amounts}) do
    {values, names} = Enum.split_with(amounts, fn {_name, value} -> is_tuple(value) end)
    {keys, values} = Enum.unzip(values)

    {values, &{:finance, kind, Map.new(Enum.zip(keys, &1) ++ names)}}
  end

  defp apart({:sky, event, day, zone}) when is_tuple(day) do
    {[day], fn [day] -> {:sky, event, day, zone} end}
  end

  defp apart(leaf) do
    {[], fn [] -> leaf end}
  end

  @doc """
  The kinds of node there are.

  ### Returns

  * A list of atoms, each the first element of a node, or the whole of one that
    is an atom.

  ### Examples

      iex> :workdays in Reckon.Tree.kinds()
      true

  """
  @spec kinds() :: [atom(), ...]
  def kinds do
    @kinds
  end

  @doc """
  Whether a term is a tree as this module defines one.

  ### Arguments

  * `tree` is any term.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {:ok, tree} = Reckon.parse("in 3 days", locale: english)
      iex> Reckon.Tree.valid?(tree)
      true

      iex> Reckon.Tree.valid?({:date, 2027, 6})
      false

  """
  @spec valid?(term()) :: boolean()
  def valid?({kind, number}) when kind in [:number, :percent] do
    number?(number)
  end

  def valid?({:quantity, number, unit}) do
    number?(number) and is_binary(unit)
  end

  def valid?({:unit, unit}) do
    is_binary(unit)
  end

  def valid?({:unit_or_currency, unit, code}) do
    is_binary(unit) and is_atom(code)
  end

  def valid?({:length, [_ | _] = parts}) do
    Enum.all?(parts, fn {unit, count} -> is_atom(unit) and is_integer(count) end)
  end

  def valid?({:money, code, number}) do
    is_atom(code) and number?(number)
  end

  def valid?({:tax, name, rate}) do
    is_binary(name) and (is_nil(rate) or number?(rate))
  end

  def valid?({:variable, name}) do
    is_binary(name)
  end

  def valid?({:line, line}) do
    is_integer(line) and line > 0
  end

  def valid?(:now) do
    true
  end

  def valid?({:date, year, month, day}) do
    year?(year) and month in 1..13 and day in 1..31
  end

  def valid?({:holiday, year, name}) do
    year?(year) and is_binary(name)
  end

  def valid?({:day, side, day}) do
    side in [:coming, :last] and day in 1..31
  end

  def valid?({:month, year, month}) do
    year?(year) and month in 1..13
  end

  def valid?({:quarter, year, quarter}) do
    year?(year) and quarter in 1..4
  end

  def valid?({:half, year, half}) do
    year?(year) and half in 1..2
  end

  def valid?({:year, year}) do
    year?(year)
  end

  def valid?({:weekday, side, day}) do
    side in @sides and day in 1..7
  end

  def valid?({:named_day, day, date}) do
    day in 1..7 and valid?(date)
  end

  def valid?({:relative, unit, offset}) do
    unit in @periods and is_integer(offset)
  end

  def valid?({:nth, position, part, period}) do
    is_integer(position) and part?(part) and valid?(period)
  end

  def valid?({:stretch, part, period}) do
    part in [:early, :middle, :late] and valid?(period)
  end

  def valid?({:day_part, part, day}) do
    part in DayParts.parts() and valid?(day)
  end

  def valid?({:weekday_in, day, week}) do
    day in 1..7 and valid?(week)
  end

  def valid?({:time, hour, minute, second}) do
    hour in 0..29 and minute in 0..59 and second in 0..59
  end

  def valid?({:at, day, time}) do
    valid?(day) and valid?(time)
  end

  def valid?({:in_zone, value, zone}) do
    valid?(value) and is_binary(zone)
  end

  def valid?({:in_calendar, calendar, date}) do
    is_atom(calendar) and valid?(date)
  end

  def valid?({:approximate, {:year, year}}) do
    is_integer(year)
  end

  def valid?({:decade, year}) do
    is_integer(year) and rem(year, 10) == 0
  end

  def valid?({:convert, value, target}) do
    valid?(value) and (target?(target) or valid?(target))
  end

  def valid?({operator, left, right})
      when operator in @arithmetic or operator in @proportions or operator in @pairs do
    valid?(left) and valid?(right)
  end

  def valid?({kind, value}) when kind in [:neg, :factorial, :week_of, :workday?, :weekday_of] do
    valid?(value)
  end

  def valid?({:place_in_year, part, day}) do
    part in [:day, :week, :iso_week] and valid?(day)
  end

  def valid?({:leap_year?, year}) do
    match?({:year, _year}, year) and valid?(year)
  end

  def valid?({kind, unit, moment}) when kind in [:until, :since] do
    (is_binary(unit) or unit == :length) and valid?(moment)
  end

  def valid?({:workdays, count, from}) do
    is_integer(count) and valid?(from)
  end

  def valid?({:weekdays_between, weekday, from, to}) do
    weekday in 1..7 and valid?(from) and valid?(to)
  end

  def valid?({:workdays_between, from, to}) do
    valid?(from) and valid?(to)
  end

  def valid?({:repeat, :several, [any: [_, _ | _] = kinds], bounds}) do
    Enum.all?(kinds, fn
      {every, which} -> valid?({:repeat, every, which, bounds})
      _other -> false
    end)
  end

  def valid?({:repeat, {interval, unit}, which, bounds}) do
    is_integer(interval) and interval > 0 and is_binary(unit) and Keyword.keyword?(which) and
      Keyword.keyword?(bounds) and Enum.all?(bounds, &bound?/1)
  end

  def valid?({:what_percent, kind, part, whole}) do
    kind in @comparisons and valid?(part) and valid?(whole)
  end

  def valid?({:difference, a, b}) do
    valid?(a) and valid?(b)
  end

  def valid?({:aggregate, wanted, {:through, from, to}}) do
    wanted in @aggregates and is_integer(from) and is_integer(to) and from < to
  end

  def valid?({:aggregate, wanted, values}) do
    wanted in @aggregates and match?([_, _ | _], values) and Enum.all?(values, &valid?/1)
  end

  def valid?({:zone_difference, a, b}) do
    is_binary(a) and is_binary(b)
  end

  def valid?({:whole, part, rate}) do
    valid?(part) and valid?(rate)
  end

  def valid?({:proportion, a, b, c}) do
    valid?(a) and valid?(b) and valid?(c)
  end

  def valid?({:per, value, unit}) do
    valid?(value) and is_binary(unit)
  end

  def valid?({:finance, kind, amounts}) do
    is_atom(kind) and is_map(amounts)
  end

  def valid?({:sky, event, side, zone}) when side in [:next, :last] do
    valid?({:sky, event, nil, zone})
  end

  def valid?({:sky, event, day, zone}) do
    event in @events and (is_nil(day) or valid?(day)) and (is_nil(zone) or place?(zone))
  end

  def valid?(_other) do
    false
  end

  defp place?({:point, {longitude, latitude}, zone}) do
    is_float(longitude) and is_float(latitude) and is_binary(zone)
  end

  defp place?(zone) do
    is_binary(zone)
  end

  # When a repeat runs, comes and does not.
  defp bound?({end_of, day}) when end_of in [:from, :until] do
    is_struct(day, Date) or time?(day)
  end

  defp bound?({:for, {count, unit}}) do
    is_integer(count) and count > 0 and is_binary(unit)
  end

  defp bound?({:times, count}) do
    is_integer(count) and count > 0
  end

  defp bound?({:at, times}) do
    Enum.all?(List.wrap(times), &time?/1)
  end

  defp bound?({:during, spans}) do
    Enum.all?(List.wrap(spans), &hours?/1)
  end

  defp bound?({:part, parts}) do
    Enum.all?(List.wrap(parts), &(&1 in DayParts.parts()))
  end

  defp bound?({:zone, zone}) do
    is_binary(zone)
  end

  defp bound?({:except, days}) do
    match?([_ | _], days) and Enum.all?(days, &left_out?/1)
  end

  defp bound?(_other) do
    false
  end

  defp time?({:time, hour, minute, second}) do
    hour in 0..29 and minute in 0..59 and second in 0..59
  end

  defp time?(_other) do
    false
  end

  defp hours?({from, to}) do
    time?(from) and time?(to)
  end

  defp hours?(_other) do
    false
  end

  defp left_out?({:away, away, day}) do
    (is_integer(away) or match?({count, unit} when is_integer(count) and is_binary(unit), away)) and
      left_out?(day)
  end

  defp left_out?({:date, year, month, day}) do
    every_or?(year) and (month == :every or month in 1..12) and (day == -1 or day in 1..31)
  end

  defp left_out?({:month, year, month}) do
    every_or?(year) and month in 1..12
  end

  defp left_out?({:year, year}) do
    is_integer(year)
  end

  defp left_out?({:holiday, year, name}) do
    every_or?(year) and is_binary(name)
  end

  defp left_out?({:weekday, weekday}) do
    weekday in 1..7
  end

  defp left_out?({:weekday, position, weekday}) do
    position in [-1, 1, 2, 3, 4, 5] and weekday in 1..7
  end

  defp left_out?({:place, position, which}) do
    is_integer(position) and (which == :all or is_list(which))
  end

  defp left_out?({:through, from, to}) do
    left_out?(from) and left_out?(to)
  end

  defp left_out?(_other) do
    false
  end

  defp every_or?(year) do
    year == :every or is_integer(year)
  end

  defp part?({:weekday, weekday}) do
    weekday in 1..7
  end

  defp part?(part) do
    part in [:day, :week, :iso_week, :weekend]
  end

  defp target?({kind, name}) when kind in [:currency, :calendar, :preferred] do
    is_atom(name)
  end

  # Money for each hour, day or other unit.
  defp target?({:div, currency, {:unit, unit}}) do
    target?(currency) and is_binary(unit)
  end

  defp target?({:zone, zone}) do
    is_binary(zone)
  end

  defp target?(_other) do
    false
  end

  defp number?(%Decimal{}) do
    true
  end

  defp number?(number) do
    is_number(number)
  end

  defp year?({:relative, offset}) do
    is_integer(offset)
  end

  defp year?(year) do
    is_integer(year) or year in [:nearest, :next, :last]
  end

  # ── From what the parser gives ──

  defp node({:number, number}, _today) do
    {:number, plain(number)}
  end

  defp node({:percentage, number}, _today) do
    {:percent, plain(number)}
  end

  defp node({:share, part, parts}, _today) do
    {:div, {:number, part}, {:number, parts}}
  end

  # `a third of 90` is a third of 90 however the parser works it out.
  defp node({:binary, :div, {:binary, :mul, value, {:number, part}}, {:number, parts}}, today)
       when is_integer(part) and is_integer(parts) and part < parts do
    {:of, {:div, {:number, part}, {:number, parts}}, node(value, today)}
  end

  defp node({:binary, :mul, {:number, number}, {:unit, unit}}, _today) do
    {:quantity, plain(number), unit}
  end

  defp node({:binary, :mul, {:number, number}, {:unit_or_currency, unit, _code}}, _today) do
    {:quantity, plain(number), unit}
  end

  # `50 m²`
  defp node(
         {:binary, :mul, {:number, number}, {:binary, :pow, {:unit, unit}, {:number, power}}},
         _
       )
       when is_map_key(@powers, power) do
    {:quantity, plain(number), @powers[power] <> unit}
  end

  # `start in Berlin`, where the value of the name says whether it has a place already.
  defp node({:binary, :there, value, {:zone, %Zones{name: zone}}}, today) do
    {:in_zone, node(value, today), zone}
  end

  # A place beside a time says where the time is.
  defp node({:binary, :mul, value, {:zone, %Zones{name: zone}}}, today) do
    {:in_zone, node(value, today), zone}
  end

  defp node({:binary, operator, left, right}, today) when operator in [:add, :sub] do
    {operator, one(node(left, today)), one(node(right, today))}
  end

  defp node({:binary, :at, count, price}, today) do
    {:at_price, node(count, today), node(price, today)}
  end

  defp node({:binary, :intersect, left, right}, today) do
    {:both, node(left, today), node(right, today)}
  end

  defp node({:lasting, moment, minutes}, today) do
    length =
      if rem(minutes, 60) == 0 do
        {:quantity, div(minutes, 60), "hour"}
      else
        {:quantity, minutes, "minute"}
      end

    {:lasting, node(moment, today), length}
  end

  defp node({:together, one, another}, today) do
    {:together, node(one, today), node(another, today)}
  end

  defp node({:binary, :to, from, to}, today) do
    {:span, node(from, today), node(to, today)}
  end

  # `minus 5 km`
  defp node({:binary, :mul, {:neg, {:number, number}}, {:unit, _name} = unit}, today) do
    node({:binary, :mul, {:number, negative(number)}, unit}, today)
  end

  defp node({:binary, operator, left, right}, today) do
    {operator, node(left, today), node(right, today)}
  end

  # `9am to 5pm - 30 minutes` ends in a time, less a break.
  defp node({:convert, value, target}, today) do
    value = node(value, today)
    target = target(target, today)

    if moment?(target) do
      {:span, value, target}
    else
      converted(value, unambiguous(target, value))
    end
  end

  defp node({:phrase, preposition, rate, value}, today) do
    {preposition, node(rate, today), node(value, today)}
  end

  defp node({:neg, {:number, number}}, _today) do
    {:number, plain(negative(number))}
  end

  defp node({:neg, value}, today) do
    {:neg, node(value, today)}
  end

  defp node({:duration, parts}, _today) do
    {:length, parts}
  end

  defp node({:money, money}, _today) do
    money(money)
  end

  defp node({:tax, %SalesTax{name: name, rate: rate}}, _today) do
    {:tax, name, rate && rate.value}
  end

  defp node({:line_ref, line}, _today) do
    {:line, line}
  end

  defp node({:temporal, value}, _today) do
    moment(value)
  end

  defp node({:uncertain, year: {:mask, digits}}, _today) do
    {:decade, 10 * Integer.undigits(Enum.drop(digits, -1))}
  end

  defp node({:uncertain, year: year}, _today) do
    {:year, year}
  end

  defp node({:uncertain, year: year, qualifications: _approximate}, _today) do
    {:approximate, {:year, year}}
  end

  defp node({:countdown, :between, %{unit: unit, from: nil, to: to}}, _today) do
    {:until, unit, moment(to)}
  end

  defp node({:countdown, :between, %{unit: unit, from: from, to: nil}}, _today) do
    {:since, unit, moment(from)}
  end

  defp node({:countdown, :between, %{unit: :length, from: {:sky, _, _} = from} = slots}, _today) do
    if slots.either? do
      {:sub, moment(from), moment(slots.to)}
    else
      {:span, moment(from), moment(slots.to)}
    end
  end

  defp node({:countdown, :between, %{unit: unit, from: from, to: to, either?: true}}, _today) do
    {:convert, {:sub, moment(from), moment(to)}, {:unit, unit}}
  end

  defp node({:countdown, :between, %{unit: unit, from: from, to: to}}, _today) do
    {:convert, {:span, moment(from), moment(to)}, {:unit, unit}}
  end

  defp node({:countdown, :within, %{unit: unit, period: year}}, _today) when is_integer(year) do
    {:convert, {:year, year}, {:unit, unit}}
  end

  defp node({:countdown, :within, %{unit: unit, period: period}}, _today) do
    {:convert, moment(period), {:unit, unit}}
  end

  defp node({:workdays, :shift, %{count: count, date: date}}, _today) do
    {:workdays, count, moment(date)}
  end

  defp node({:occasions, weekday, %{said: {from, to}}}, _today) do
    {:weekdays_between, weekday, moment(from), moment(to)}
  end

  defp node({:workdays, :between, %{said: {from, to}}}, _today) do
    {:workdays_between, moment(from), moment(to)}
  end

  defp node({:workdays, :between, %{from: from, to: to}}, _today) do
    {:workdays_between, moment(from), moment(to)}
  end

  defp node({:at_time, day, {:temporal, time}}, today) do
    {:at, node(day, today), time(time)}
  end

  defp node({:place_in_year, part, day}, today) do
    {:place_in_year, part, node(day, today)}
  end

  defp node({:leap_year, year}, _today) do
    {:leap_year?, {:year, year}}
  end

  defp node({:weekday_of, day}, today) do
    {:weekday_of, node(day, today)}
  end

  defp node({:workdays, :workday?, %{date: date}}, _today) do
    {:workday?, moment(date)}
  end

  defp node({:workdays, :day_of_week, %{date: date}}, _today) do
    {:weekday_of, moment(date)}
  end

  defp node({:recurrence, rule, _from, stated}, _today) do
    repeat(rule, stated)
  end

  defp node({:inversion, :proportion, %{a: a, b: b, c: c}}, _today) do
    {:proportion, amount(a), amount(b), amount(c)}
  end

  defp node({:inversion, :whole, %{part: part, percentage: percentage}}, _today) do
    {:whole, amount(part), amount(percentage)}
  end

  defp node({:inversion, :rate, %{rate: rate, target: target}}, _today) do
    {:per, amount(rate), unit_name(target)}
  end

  defp node({:inversion, :difference, %{part: a, whole: b}}, _today) do
    {:difference, amount(a), amount(b)}
  end

  defp node({:inversion, kind, %{part: part, whole: whole}}, _today) do
    {:what_percent, kind, amount(part), amount(whole)}
  end

  defp node({:factorial, value}, today) do
    {:factorial, node(value, today)}
  end

  defp node({:aggregate, _wanted, {:through, _from, _to}} = aggregate, _today) do
    aggregate
  end

  defp node({:aggregate, wanted, values}, today) do
    {:aggregate, wanted, Enum.map(values, &node(&1, today))}
  end

  defp node({:zone_difference, %Zones{name: a}, %Zones{name: b}}, _today) do
    {:zone_difference, a, b}
  end

  defp node({:finance, kind, slots}, _today) do
    amounts =
      slots
      |> Enum.reject(fn {_name, value} -> is_nil(value) end)
      |> Map.new(fn {name, value} -> {name, financial(value)} end)

    {:finance, kind, amounts}
  end

  defp node({:sky, event, %{date: side, zone: zone}}, _today) when side in [:next, :last] do
    {:sky, event, side, zone}
  end

  defp node({:sky, event, %{date: date, zone: zone}}, _today) do
    {:sky, event, date && moment(date), zone}
  end

  # A unit, a variable, and what only a conversion takes.
  defp node(other, _today) do
    other
  end

  # `a week from Friday` has one week, though it is written with no number.
  defp one({:unit, unit}) do
    {:quantity, 1, unit}
  end

  defp one(node) do
    node
  end

  defp target({:zone, %Zones{name: zone}}, _today) do
    {:zone, zone}
  end

  defp target({:preference, _locale, usage}, _today) do
    {:preferred, usage}
  end

  defp target(target, today) do
    node(target, today)
  end

  # `pounds` are a weight after a weight, and money after money.
  # `€30/日は年にいくら` asks for a rate by another unit, as `€30/day is what per
  # year` does.
  defp converted({:div, {:money, _code, _amount}, {:unit, _per}} = rate, {:unit, unit}) do
    {:per, rate, unit}
  end

  defp converted(value, target) do
    {:convert, value, target}
  end

  defp unambiguous({:unit_or_currency, unit, _code}, {:quantity, _number, _unit}) do
    {:unit, unit}
  end

  defp unambiguous({:unit_or_currency, _unit, code}, {:money, _code, _number}) do
    {:currency, code}
  end

  defp unambiguous(target, _value) do
    target
  end

  defp moment?({operator, left, _right}) when operator in [:add, :sub] do
    moment?(left)
  end

  defp moment?({:weekday_in, _day, _week}) do
    true
  end

  defp moment?({:day, _side, _day}) do
    true
  end

  defp moment?({:nth, _position, _part, _period}) do
    true
  end

  defp moment?(tree) when is_tuple(tree) do
    elem(tree, 0) in @moments
  end

  defp moment?(tree) do
    tree == :now
  end

  defp financial(value) when is_atom(value) do
    value
  end

  defp financial(value) do
    amount(value)
  end

  defp amount(%Percentage{value: value}) do
    {:percent, plain(value)}
  end

  defp amount(%Money{} = money) do
    money(money)
  end

  defp amount(%Rate{amount: amount, per: per}) do
    {:div, money(amount), {:unit, per.name}}
  end

  defp amount(%Localize.Unit{name: name, value: value}) do
    {:quantity, plain(value), name}
  end

  defp amount(number) do
    {:number, plain(number)}
  end

  defp unit_name(%Localize.Unit{name: name}) do
    name
  end

  defp unit_name(name) do
    name
  end

  defp money(%Money{currency: code, amount: amount}) do
    {:money, code, plain(amount)}
  end

  # A whole number is an integer, whatever it was written as.
  defp plain(%Decimal{} = number) do
    if Decimal.integer?(number) do
      Decimal.to_integer(number)
    else
      Decimal.normalize(number)
    end
  end

  defp plain(number) when is_float(number) do
    if number == trunc(number) do
      trunc(number)
    else
      number
    end
  end

  defp plain(number) do
    number
  end

  defp negative(%Decimal{} = number) do
    Decimal.negate(number)
  end

  defp negative(number) do
    -number
  end

  # ── Days and times ──

  defp moment({:deictic, :now}) do
    :now
  end

  defp moment({:deictic, {unit, offset}}) do
    {:relative, unit, offset}
  end

  defp moment({:deictic, day}) do
    offsets = %{
      day_before_yesterday: -2,
      yesterday: -1,
      today: 0,
      tomorrow: 1,
      day_after_tomorrow: 2
    }

    {:relative, :day, offsets[day]}
  end

  defp moment({:week, offset, _first_day}) do
    {:relative, :week, offset}
  end

  defp moment({:weekend, offset, _days}) do
    {:relative, :weekend, offset}
  end

  defp moment({:weekend_of, {period, offset}, position, _days}) do
    {:nth, position, :weekend, {:relative, period, offset}}
  end

  defp moment({:weekend_of, period, position, _days}) do
    {:nth, position, :weekend, moment(period)}
  end

  defp moment({:week_of, :year, position, _week}) do
    {:nth, position, :week, {:year, :nearest}}
  end

  defp moment({:week_of, period, position, :iso}) do
    {:nth, position, :iso_week, moment(period)}
  end

  defp moment({:week_of, period, position, _week}) do
    {:nth, position, :week, moment(period)}
  end

  defp moment({:week_with, day, _first_day}) do
    {:week_of, moment(day)}
  end

  defp moment({:period_day, {{:week, _first_day}, offset}, {:weekday, day}}) do
    {:weekday_in, day, {:relative, :week, offset}}
  end

  defp moment({:period_day, {period, offset}, {:weekday, position, weekday}}) do
    {:nth, position, {:weekday, weekday}, {:relative, period, offset}}
  end

  defp moment({:period_day, period, {:weekday, position, weekday}}) do
    {:nth, position, {:weekday, weekday}, moment(period)}
  end

  defp moment({:period_day, {{:week, _first_day}, offset}, position}) do
    {:nth, position, :day, {:relative, :week, offset}}
  end

  defp moment({:period_day, {period, offset}, position}) do
    {:nth, position, :day, {:relative, period, offset}}
  end

  defp moment({:period_day, period, position}) do
    {:nth, position, :day, moment(period)}
  end

  defp moment({:day_before, period}) do
    {:sub, moment(period), {:quantity, 1, "day"}}
  end

  defp moment({:stretch, part, period}) do
    {:stretch, part, moment(period)}
  end

  defp moment({:sky, _event, _slots} = event) do
    node(event, nil)
  end

  defp moment({:counted, side, day, count, unit}) do
    {side, moment(day), {:quantity, count, unit}}
  end

  defp moment({:day_part, day, part}) do
    {:day_part, part, moment(day)}
  end

  defp moment({:at, day, time}) do
    {zone, time} = Map.pop(time, :time_zone)

    in_zone({:at, moment(day), moment(time)}, zone)
  end

  defp moment(%{time_zone: zone} = fields) do
    fields
    |> Map.drop([:time_zone, :zone_abbr, :utc_offset, :std_offset])
    |> moment()
    |> in_zone(zone)
  end

  # What `Reckon.NamedValues` says of a name's value.
  defp moment(%{of_now: true} = fields) do
    moment(Map.delete(fields, :of_now))
  end

  defp moment(%{hour: _hour} = fields) do
    {time, day} = Map.split(fields, [:hour, :minute, :second, :end_of_day])
    day = Map.delete(day, :calendar)

    if map_size(day) == 0 do
      time(time)
    else
      {:at, moment(Map.put(day, :calendar, fields[:calendar])), time(time)}
    end
  end

  # The period that a week or a day is counted in.
  defp moment({unit, offset}) when unit in @periods do
    {:relative, unit, offset}
  end

  defp moment(fields) when is_map(fields) do
    {calendar, fields} = Map.pop(fields, :calendar)
    day = day(fields)

    if calendar in [nil, Calendar.ISO, Calendrical.Gregorian] do
      day
    else
      {:in_calendar, calendar, day}
    end
  end

  defp in_zone(value, nil) do
    value
  end

  defp in_zone(value, zone) do
    {:in_zone, value, zone}
  end

  defp time(%{hour: hour} = fields) do
    hour =
      if fields[:end_of_day] do
        24
      else
        hour
      end

    {:time, hour, fields[:minute] || 0, fields[:second] || 0}
  end

  # `3rd Friday` is a place in a month, and no day where the month is not said.
  defp day(%{repeats: true} = fields) do
    {:repeats, day(Map.delete(fields, :repeats))}
  end

  defp day(%{holiday: {name, _territory}} = fields) do
    {:holiday, year(fields), name}
  end

  defp day(%{day_of_week: day, day: _day} = fields) do
    {:named_day, day, day(Map.delete(fields, :day_of_week))}
  end

  defp day(%{day_of_week: day, relative: side}) do
    {:weekday, side(side), day}
  end

  defp day(%{day: day} = fields)
       when not is_map_key(fields, :month) and not is_map_key(fields, :year) do
    {:day, fields[:relative] || :coming, day}
  end

  defp day(%{month: month, day: -1} = fields) do
    {:nth, -1, :day, {:month, year(fields), month}}
  end

  defp day(%{month: month, day: day} = fields) do
    {:date, year(fields), month, day}
  end

  defp day(%{month: month} = fields) do
    {:month, year(fields), month}
  end

  defp day(%{quarter: quarter} = fields) do
    {:quarter, year(fields), quarter}
  end

  defp day(%{half: half} = fields) do
    {:half, year(fields), half}
  end

  defp day(%{} = fields) do
    {:year, year(fields)}
  end

  defp side(:this) do
    :coming
  end

  defp side(side) do
    side
  end

  defp year(%{year: year}) do
    year
  end

  defp year(%{relative: {:year, offset}}) do
    {:relative, offset}
  end

  defp year(%{relative: :this}) do
    {:relative, 0}
  end

  defp year(%{relative: side}) do
    side
  end

  defp year(_fields) do
    :nearest
  end

  # ── What repeats ──

  # What comes round within a day has times for its ends.
  defp repeat({:clock, every}, stated) do
    {:repeat, every, [], Enum.map(stated, &bound/1)}
  end

  defp repeat({:moved, rule, away}, stated) do
    {:repeat, every, which, bounds} = repeat(rule, stated)

    {:repeat, every, which ++ [away: how_far(away)], bounds}
  end

  defp repeat({:from, rule, _first}, stated) do
    repeat(rule, stated)
  end

  defp repeat({:several, rules}, stated) do
    [{:repeat, every, _which, bounds} | _more] = repeats = Enum.map(rules, &repeat(&1, stated))

    if Enum.all?(repeats, &(elem(&1, 1) == every)) do
      {:repeat, every, [any: Enum.map(repeats, &elem(&1, 2))], bounds}
    else
      {:repeat, :several, [any: Enum.flat_map(repeats, &kinds/1)], bounds}
    end
  end

  defp repeat({:stretch, rule, {:for, length, _from_when}}, stated) do
    {:repeat, every, which, bounds} = repeat(rule, stated)

    {:repeat, every, which ++ [lasts: length], bounds}
  end

  defp repeat({:stretch, rule, last}, stated) do
    {:repeat, every, which, bounds} = repeat(rule, stated)

    {:repeat, every, which ++ [through: every_year(last)], bounds}
  end

  defp repeat({:holiday, {name, _territory}, interval, bound}, stated) do
    until =
      case bound do
        {:until, date} -> date
        {:count, _count} -> nil
      end

    {:repeat, {interval, "year"}, [holiday: name], bounds(until, stated)}
  end

  defp repeat(rule, stated) do
    which =
      for {name, key} <- [
            weekdays: :byday,
            days: :bymonthday,
            months: :bymonth,
            position: :bysetpos
          ],
          is_map_key(rule, key) do
        {name, Map.fetch!(rule, key)}
      end

    every = {Map.get(rule, :interval, 1), Atom.to_string(rule.freq)}

    {:repeat, every, which, bounds(rule[:until], stated)}
  end

  defp kinds({:repeat, :several, [any: kinds], _bounds}) do
    kinds
  end

  defp kinds({:repeat, every, [any: several], _bounds}) do
    Enum.map(several, &{every, &1})
  end

  defp kinds({:repeat, every, which, _bounds}) do
    [{every, which}]
  end

  defp how_far(days) when is_integer(days) do
    days
  end

  defp how_far({:workday, count, _territory}) do
    {count, "workday"}
  end

  defp how_far({unit, count}) do
    {count, Atom.to_string(unit)}
  end

  defp every_year({month, day}) when is_integer(month) do
    {:date, :every, month, day}
  end

  defp every_year({name, _territory}) do
    {:holiday, :every, name}
  end

  # The end that a named year has is in the rule alone. The one that a length has
  # follows from the length.
  defp bounds(until, stated) do
    stated = Enum.map(stated, &bound/1)

    if is_nil(until) or Keyword.has_key?(stated, :until) or Keyword.has_key?(stated, :for) do
      stated
    else
      stated ++ [until: until]
    end
  end

  defp bound({:at, times}) do
    {:at, one_or_more(Enum.map(times, &clock/1))}
  end

  defp bound({:during, spans}) do
    {:during, one_or_more(for {from, to} <- spans, do: {clock(from), clock(to)})}
  end

  defp bound({:part, parts}) do
    {:part, one_or_more(parts)}
  end

  defp bound({name, {_hour, _minute, _second} = time}) when name in [:from, :until] do
    {name, clock(time)}
  end

  defp bound({:except, days}) do
    {:except, Enum.map(days, &left_out/1)}
  end

  defp bound(stated) do
    stated
  end

  defp clock({hour, minute, second}) do
    {:time, hour, minute, second}
  end

  defp one_or_more([one]) do
    one
  end

  defp one_or_more(several) do
    several
  end

  defp left_out({:through, from, to}) do
    {:through, left_out(from), left_out(to)}
  end

  defp left_out({:away, away, day}) do
    {:away, how_far(away), left_out(day)}
  end

  defp left_out(%Date{} = date) do
    {:date, date.year, date.month, date.day}
  end

  defp left_out({:holiday, :every, {name, _territory}}) do
    {:holiday, :every, name}
  end

  defp left_out(day) do
    day
  end
end
