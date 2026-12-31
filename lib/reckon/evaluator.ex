defmodule Reckon.Evaluator do
  @moduledoc """
  Evaluates a `Reckon.Tree` to a value.

  ## Units are values, not annotations

  Because the parser treats a unit as an operand meaning "one of these",
  `3 meters` arrives as `3 × meter` and the multiplication does the work of
  building the quantity. Compound units fall out of the same rule: `m/s` is a
  division of two quantities, and `Localize.Unit.Math` produces
  `meter-per-second` without this module knowing anything about compound
  naming.

  ## Nothing raises

  This runs on the render path of a live document. Every clause returns
  `{:ok, value}` or `{:error, reason}`; a line that cannot be evaluated shows
  no answer, and never takes the sheet down with it. That includes arithmetic
  that is meaningless rather than merely wrong — adding seconds to metres, or
  dividing by zero. A number too large or too small to work with is refused as
  well, which `Reckon.Magnitude` decides for every value read or worked out here.

  """

  alias Localize.Unit
  alias Localize.Unit.Math

  alias Reckon.{
    Aggregate,
    Finance,
    Inversion,
    Locales,
    Magnitude,
    Percentage,
    Rate,
    SalesTax,
    Sky,
    Temporal,
    Tree
  }

  alias Reckon.Sky.GoldenHour
  alias Reckon.Temporal.Recurrence.{Kept, SkyRepeats}

  alias Reckon.Temporal.{
    CalendarFact,
    Calendars,
    Countdown,
    DayQuestion,
    Holidays,
    HoursFrom,
    Moment,
    Occasions,
    Uncertain,
    Week,
    Window,
    Workdays,
    ZoneQuestion,
    Zones
  }

  alias Reckon.Tree.{Amounts, Counted, Fields, Period, Repeats}

  # `Decimal` is in the lattice even though no literal is one: the
  # number scanner can be asked for decimals, `Localize.Unit` values may carry
  # them, and money will bring them in as a matter of course. Declaring it now
  # keeps the defensive clauses below reachable — the alternative, a narrower
  # type, makes dialyzer prune them as dead and a stray Decimal then raises on
  # the render path.
  # A time in a place, on the day the sheet is read or on one it names.
  defguardp is_now(fields)
            when fields == {:deictic, :now} or (is_map(fields) and is_map_key(fields, :of_now))

  # A time of day that is of no day and no place.
  defguardp is_clock(fields)
            when is_map_key(fields, :hour) and not is_map_key(fields, :day) and
                   not is_map_key(fields, :time_zone) and not is_map_key(fields, :day_of_week) and
                   not is_map_key(fields, :of_now) and not is_map_key(fields, :end_of_day)

  defguardp is_zoned(value) when is_struct(value, DateTime) or is_struct(value, Moment)

  # What a length of time can be multiplied by.
  defguardp is_factor(value)
            when is_number(value) or is_struct(value, Rate) or is_struct(value, Percentage)

  # Two times, at least one of them in a place.
  defguardp is_between_zones(from, to)
            when (is_zoned(from) and (is_zoned(to) or is_struct(to, Tempo))) or
                   (is_struct(from, Tempo) and is_zoned(to))

  # The largest power the CLDR has a name for.
  @largest_unit_power 15

  @times ~w(second minute hour day week)

  @half_a_day 43_200

  # What counts to a date, or from one, finds its own year for it.
  @counted [:until, :since, :sky, :workdays_between, :weekdays_between, :phases_between, :repeat]

  @golden GoldenHour.events()

  # Units whose product means nothing here.
  @lengths_of_time ~w(second minute hour day week fortnight month quarter year decade century)

  @type value ::
          number()
          | Decimal.t()
          | Unit.t()
          # One quantity written in more than one unit, which is how CLDR
          # answers `1.8 m in local units` for a reader who measures a height
          # in feet and inches.
          | [Unit.t()]
          | Tempo.t()
          | Tempo.Duration.t()
          | Localize.Duration.t()
          | DateTime.t()
          # The two answers of `sunrise and sunset`.
          | [DateTime.t() | Moment.t()]
          | Moment.t()
          | Zones.t()
          | Percentage.t()
          | Money.t()
          # Conversion targets rather than quantities: the `EUR` in
          # `10 USD in EUR`, and the `€/month` in `€30/day in €/month`.
          | {:currency, atom()}
          | {:rate_target, atom(), Unit.t()}
          | Rate.t()
          | SalesTax.t()
          | Window.t()
          | Week.t()
          | boolean()
          # Answers that `Reckon.Value.format/2` puts into words: a weekday from 1, a
          # Monday, and how the moon looks, by its angle from the sun and how much is lit.
          | {:weekday, 1..7}
          | {:moon_phase, float(), float()}
          | Date.t()
          | {:calendar, module()}
          # `local units` — a conversion target that names the reader rather
          # than a unit, carrying the tag it was read under.
          | {:preference, Reckon.Locales.tag(), atom()}
  @type environment :: %{optional(String.t() | {:line, pos_integer()}) => value()}

  @doc """
  Evaluates a tree.

  ### Arguments

  * `tree` is the tree produced by `Reckon.Parser.parse/2`.

  * `environment` is a map of variable name to value. Defaults to `%{}`.

  * `options` is a keyword list of options.

  ### Options

  * `:locale` is where the reader is, for the week, the currency and the units of
    the place. Its language is not looked at, so a tree has one value whatever
    language it was read in. It is a `t:Localize.LanguageTag.t/0`.

  * `:reference_date` is the day `today` names, and the one a bare time or a
    date without a year is read against. Defaults to `Date.utc_today/0`.

  * `:reference_datetime` is the moment `now` names, on the reader's own clock.
    Defaults to `DateTime.utc_now/0`.

  ### Returns

  * `{:ok, value}` where value is a number or a `t:Localize.Unit.t/0`.

  * `{:error, reason}` when the expression cannot be evaluated — an unbound
    variable, incompatible units, an unknown unit name, division by zero, or
    `:out_of_range` for a number too large or too close to zero.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {:ok, tokens} = Reckon.Tokenizer.tokenize("2 + 3", locale: english)
      iex> {:ok, tree} = Reckon.Parser.parse(tokens, locale: english)
      iex> Reckon.Evaluator.eval(tree, %{}, locale: english)
      {:ok, 5}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {:ok, tokens} = Reckon.Tokenizer.tokenize("3 meters to feet", locale: english)
      iex> {:ok, tree} = Reckon.Parser.parse(tokens, locale: english)
      iex> {:ok, result} = Reckon.Evaluator.eval(tree, %{}, locale: english)
      iex> result.name
      "foot"

  """
  @spec eval(Tree.t(), environment(), keyword()) :: {:ok, value()} | {:error, term()}
  def eval(tree, environment \\ %{}, options \\ []) do
    options = Keyword.replace_lazy(options, :locale, &Locales.region/1)

    with {:ok, value} <- value_of(tree, environment, options) do
      Magnitude.check(value)
    end
  end

  defp value_of({:number, value}, _environment, _options) do
    {:ok, value}
  end

  defp value_of({:percent, value}, _environment, _options) do
    {:ok, Percentage.new(value)}
  end

  defp value_of({:unit, name}, _environment, _options) do
    Unit.new(1, name)
  end

  # Anywhere but as the whole target of a conversion, it is the unit it was.
  defp value_of({:unit_or_currency, unit, _code}, environment, options) do
    eval({:unit, unit}, environment, options)
  end

  defp value_of({:quantity, number, unit}, environment, options) do
    worked_out(:mul, {:number, number}, {:unit, unit}, environment, options)
  end

  defp value_of({:length, parts}, _environment, _options) do
    Tempo.Duration.new(parts)
  end

  defp value_of({:money, code, number}, _environment, _options) do
    {:ok, Amounts.money(code, number)}
  end

  defp value_of({:currency, code}, _environment, _options) do
    {:ok, {:currency, code}}
  end

  defp value_of({:tax, name, nil}, environment, _options) do
    declared_rate(%SalesTax{name: name}, environment)
  end

  defp value_of({:tax, name, rate}, _environment, _options) do
    {:ok, %SalesTax{name: name, rate: Percentage.new(rate)}}
  end

  defp value_of({:calendar, calendar}, _environment, _options) do
    {:ok, {:calendar, calendar}}
  end

  defp value_of({:zone, zone}, _environment, _options) do
    {:ok, %Zones{name: zone}}
  end

  defp value_of({:preferred, usage}, _environment, options) do
    {:ok, {:preference, Keyword.fetch!(options, :locale), usage}}
  end

  defp value_of({:variable, name}, environment, _options) do
    case Map.fetch(environment, name) do
      {:ok, value} -> {:ok, value}
      :error -> {:error, {:unbound_variable, name}}
    end
  end

  defp value_of({:line, line}, environment, _options) do
    case Map.fetch(environment, {:line, line}) do
      {:ok, value} -> {:ok, value}
      :error -> {:error, {:dangling_line_reference, line}}
    end
  end

  defp value_of({:finance, kind, amounts}, _environment, _options) do
    Finance.evaluate(kind, Amounts.financial(amounts))
  end

  defp value_of({:repeat, _every, _which, _bounds} = repeat, _environment, options) do
    {rule, from, stated} = Repeats.rule(repeat, context(options))

    Kept.days(rule, from, stated, options)
  end

  defp value_of({:workdays, count, from}, _environment, options) do
    working(:shift, %{count: count, date: fields(from, options)}, options)
  end

  defp value_of({:workdays_between, from, to}, _environment, options) do
    case Period.days(from, to, context(options)) do
      {:ok, {first, last}} ->
        working(:between, %{from: Period.fields(first), to: Period.fields(last)}, options)

      :error ->
        working(:between, %{from: fields(from, options), to: fields(to, options)}, options)
    end
  end

  defp value_of({:workday?, day}, _environment, options) do
    working(:workday?, %{date: fields(day, options)}, options)
  end

  defp value_of({:weekdays_between, weekday, from, to}, _environment, options) do
    {first, last} = Period.ends(from, to, context(options))

    {:ok, Occasions.count(weekday, first, last)}
  end

  defp value_of({:phases_between, phase, from, to}, _environment, options) do
    context = context(options)
    {first, last} = Period.ends(from, to, context)

    SkyRepeats.count(phase, {first, last}, context.zone)
  end

  defp value_of({:weekday_of, day}, environment, options) do
    with {:ok, day} <- eval(day, environment, options) do
      DayQuestion.weekday(day)
    end
  end

  defp value_of({:place_in_year, part, day}, environment, options) do
    with {:ok, day} <- eval(day, environment, options),
         {:ok, date} <- date_of(day) do
      {:ok, CalendarFact.number(part, date, Keyword.fetch!(options, :locale))}
    end
  end

  defp value_of({:leap_year?, {:year, year}}, _environment, _options) do
    {:ok, Calendar.ISO.leap_year?(year)}
  end

  defp value_of({:approximate, {:year, year}}, _environment, _options) do
    Uncertain.resolve(year: year, qualifications: %{year: :approximate})
  end

  defp value_of({:decade, year}, _environment, _options) do
    Uncertain.resolve(year: {:mask, Integer.digits(div(year, 10)) ++ [:x]})
  end

  # `golden hour in Berlin in Tokyo time`
  defp value_of({:convert, {:sky, event, _, _} = asked, {:zone, zone}}, _environment, options)
       when event in @golden do
    {:sky, event, slots} = fields(asked, options)

    with {:ok, {from, to}} <- Sky.hours(event, slots, options),
         {:ok, from} <- DateTime.shift_zone(from, zone),
         {:ok, to} <- DateTime.shift_zone(to, zone) do
      HoursFrom.between(from, to)
    end
  end

  # `1 hour before golden hour` is before it begins, and after it when it is over.
  defp value_of({way, {:sky, event, _, _} = asked, length}, environment, options)
       when way in [:add, :sub] and event in @golden do
    {:sky, event, slots} = fields(asked, options)

    with {:ok, {from, to}} <- Sky.hours(event, slots, options),
         {:ok, length} <- eval(length, environment, options) do
      if way == :sub do
        combine(:sub, from, length, options)
      else
        combine(:add, to, length, options)
      end
    end
  end

  # `sunrise and sunset`, `June 5, June 10 and July 5`
  defp value_of({:together, one, another}, environment, options) do
    with {:ok, one} <- eval(ahead(one, options), environment, options),
         {:ok, another} <- eval(ahead(another, options), environment, options) do
      {:ok, [one | List.wrap(another)]}
    end
  end

  # `Monday at 9am for 2 hours`, which is written as those of a repeat are.
  defp value_of({:lasting, moment, {:quantity, count, unit}}, environment, options) do
    minutes =
      if unit == "hour" do
        count * 60
      else
        count
      end

    with {:ok, value} <- eval(moment, environment, options) do
      HoursFrom.evaluate(value, minutes)
    end
  end

  defp value_of({:what_percent, kind, part, whole}, _environment, _options) do
    Inversion.evaluate(kind, %{part: Amounts.value(part), whole: Amounts.value(whole)})
  end

  defp value_of({:difference, one, another}, _environment, _options) do
    Inversion.evaluate(:difference, %{part: Amounts.value(one), whole: Amounts.value(another)})
  end

  defp value_of({:whole, part, rate}, _environment, _options) do
    Inversion.evaluate(:whole, %{part: Amounts.value(part), percentage: Amounts.value(rate)})
  end

  defp value_of({:proportion, a, b, c}, _environment, _options) do
    Inversion.evaluate(:proportion, %{
      a: Amounts.value(a),
      b: Amounts.value(b),
      c: Amounts.value(c)
    })
  end

  defp value_of({:per, rate, unit}, _environment, _options) do
    Inversion.evaluate(:rate, %{rate: Amounts.value(rate), target: unit})
  end

  defp value_of({:factorial, node}, environment, options) do
    with {:ok, value} <- eval(node, environment, options) do
      Magnitude.factorial(value)
    end
  end

  defp value_of({:neg, expression}, environment, options) do
    with {:ok, value} <- eval(expression, environment, options) do
      negate(value)
    end
  end

  defp value_of({:aggregate, wanted, {:through, from, to}}, _environment, _options) do
    Aggregate.through(wanted, from, to)
  end

  defp value_of({:aggregate, wanted, nodes}, environment, options) do
    with {:ok, values} <- each_value(nodes, environment, options) do
      aggregated(wanted, values, Keyword.fetch!(options, :locale))
    end
  end

  defp value_of({:zone_difference, one, other}, _environment, options) do
    ZoneQuestion.apart(%Zones{name: one}, %Zones{name: other}, now(options))
  end

  # `a third of 90` divides last, so that it is 30 and no fraction of it.
  defp value_of({:of, {:div, {:number, part}, {:number, parts}}, value}, environment, options)
       when is_integer(part) and is_integer(parts) and part < parts do
    with {:ok, value} <- eval(value, environment, options) do
      quantity_at_rate(value, part, parts, options)
    end
  end

  # The last two are `9 till 5` and the like, which are nothing taken from anything.
  defp value_of({preposition, rate, value}, environment, options)
       when preposition in [:of, :on, :off, :after, :before] do
    with {:ok, rate} <- eval(rate, environment, options),
         {:ok, value} <- eval(value, environment, options) do
      apply_phrase(preposition, rate, value)
    end
  end

  # What `now` resolves to is the reader's clock with the place left off, so the moment
  # itself is taken there.
  defp value_of({kind, :now, zone}, _environment, options)
       when kind == :in_zone or (kind == :convert and elem(zone, 0) == :zone) do
    now_in(%Zones{name: named_zone(zone)}, options)
  end

  # `hours in Berlin`, `@1 in Berlin`, whose value says whether it is somewhere already.
  defp value_of({:in_zone, {kind, _name} = named, zone}, environment, options)
       when kind in [:variable, :line] do
    with {:ok, value} <- eval(named, environment, options) do
      there(value, %Zones{name: zone}, options)
    end
  end

  # The time of a day that is worked out first, `3 days after June 5 at 9am`.
  defp value_of({:at, day, time} = moment, environment, options) do
    if Fields.moment?(day) do
      Temporal.resolve(fields(moment, options), options)
    else
      with {:ok, day} <- eval(day, environment, options),
           {:ok, date} <- Tempo.to_date(day) do
        time
        |> fields(options)
        |> on(date)
        |> Temporal.resolve(options)
      end
    end
  end

  # A place beside a time is where the clock is, and beside anything else what it is put in.
  defp value_of({:in_zone, value, zone} = there, environment, options) do
    if Fields.whole?(there) do
      Temporal.resolve(fields(there, options), options)
    else
      worked_out(:mul, value, {:zone, zone}, environment, options)
    end
  end

  # `3 hours in 10 weeks`: a value is converted to a unit and not to so many.
  defp value_of({:convert, value, {:quantity, _count, unit}}, _environment, _options) do
    {:error, {:cannot_convert, kind(value), unit}}
  end

  # `20 km/h to 30 km/h`
  defp value_of({:convert, value, {:div, {:quantity, _count, unit}, _per}}, _env, _options) do
    {:error, {:cannot_convert, kind(value), unit}}
  end

  # `100 USD in pounds` and `5 kg in pounds`. The word is money or a weight, and
  # only what is being converted says which: the line may hold no more than
  # `price in pounds`.
  defp value_of({:convert, expression, {:unit_or_currency, unit, code}}, environment, options) do
    with {:ok, value} <- eval(expression, environment, options),
         {:ok, target} <- eval(target_for(value, unit, code), environment, options) do
      convert(value, target, options)
    end
  end

  # `8 heures à salaire`, where the word that converts is `at` as well and only
  # the value of the name says which.
  defp value_of({:convert, expression, {:variable, _name} = target}, environment, options) do
    with {:ok, value} <- eval(expression, environment, options),
         {:ok, target} <- eval(target, environment, options) do
      if is_struct(target, Rate) and not is_struct(value, Rate) do
        at_rate(value, target, options)
      else
        convert(value, target, options)
      end
    end
  end

  defp value_of({kind, from, to} = counted, environment, options)
       when kind in [:span, :convert, :until, :since] do
    case Counted.slots(counted, context(options)) do
      {:ok, way, slots} -> Countdown.evaluate(way, slots, options)
      :error -> spanned(operand(from, options), operand(to, options), environment, options)
    end
  end

  # `€20 per day until Friday`, and `8 hours a day for 5 days`
  defp value_of({:mul, rate, length}, environment, options) do
    case Counted.slots(length, context(options)) do
      {:ok, way, slots} -> until_then(rate, way, slots, environment, options)
      :error -> multiplied(rate, length, environment, options)
    end
  end

  # `8 hours * $20/hour`. Read from the left it is hours of dollars, which are
  # nothing, and the division was meant for the money. `$20/hour * 8 hours` has
  # its rate first and needs none of this.
  defp value_of({:div, {:mul, left, money}, per}, environment, options) do
    with {:ok, left_value} <- eval(left, environment, options),
         {:ok, money_value} <- eval(money, environment, options),
         {:ok, per_value} <- eval(per, environment, options) do
      quantity_at_rate(left_value, money_value, per_value, options)
    end
  end

  defp value_of({:sub, from, to} = apart, environment, options) do
    case Counted.slots(apart, context(options)) do
      {:ok, way, slots} -> Countdown.evaluate(way, slots, options)
      :error -> less(operand(from, options), operand(to, options), environment, options)
    end
  end

  defp value_of({:at_price, count, price}, environment, options) do
    with {:ok, quantity} <- eval(count, environment, options),
         {:ok, rate} <- eval(price, environment, options) do
      at_rate(quantity, rate, options)
    end
  end

  defp value_of({:both, one, another}, environment, options) do
    worked_out(:intersect, one, another, environment, options)
  end

  defp value_of({operator, left, right}, environment, options)
       when operator in [:add, :div, :mod, :pow] do
    worked_out(operator, left, right, environment, options)
  end

  defp value_of({:sky, _event, _day, _zone} = asked, _environment, options) do
    {:sky, event, slots} = fields(asked, options)

    Sky.evaluate(event, slots, options)
  end

  defp value_of(moment, _environment, options) do
    if Fields.moment?(moment) do
      Temporal.resolve(fields(moment, options), options)
    else
      {:error, {:cannot_evaluate, moment}}
    end
  end

  # What a day or a time is resolved from, and any other tree as it stands.
  defp operand(tree, options) do
    if Fields.whole?(tree) do
      {:fields, fields(tree, options)}
    else
      tree
    end
  end

  defp operand_value({:fields, fields}, _environment, options) do
    Temporal.resolve(fields, options)
  end

  defp operand_value(tree, environment, options) do
    eval(tree, environment, options)
  end

  defp fields(moment, options) do
    Fields.of(moment, context(options))
  end

  defp context(options) do
    %{
      locale: Keyword.get(options, :locale),
      today: Keyword.get_lazy(options, :reference_date, &Date.utc_today/0),
      zone: now(options).time_zone
    }
  end

  defp now(options) do
    Keyword.get_lazy(options, :reference_datetime, &DateTime.utc_now/0)
  end

  defp kind(tree) when is_atom(tree) do
    tree
  end

  defp kind(tree) do
    elem(tree, 0)
  end

  defp named_zone({:zone, zone}) do
    zone
  end

  defp named_zone(zone) do
    zone
  end

  defp working(kind, slots, options) do
    territory = Holidays.territory(Keyword.fetch!(options, :locale))

    Workdays.evaluate(kind, Map.put(slots, :territory, territory), options)
  end

  defp worked_out(operator, left, right, environment, options) do
    with {:ok, left} <- eval(left, environment, options),
         {:ok, right} <- eval(right, environment, options) do
      combine(operator, left, right, options)
    end
  end

  defp until_then(rate, way, %{unit: unit} = slots, environment, options) do
    with {:ok, length} <- Countdown.evaluate(way, days_to(slots), options),
         {:ok, length} <- Magnitude.check(length),
         {:ok, length} <- paid_for(length, unit) do
      multiplied(rate, length, environment, options)
    end
  end

  # The two units of time of `8 hours a day for 5 days` would otherwise cancel.
  defp multiplied({:div, amount, {:unit, _per} = per} = rate, length, environment, options) do
    with {:ok, amount} <- eval(amount, environment, options),
         {:ok, length} <- eval(length, environment, options) do
      if time?(amount) and time?(length) do
        times_as_many(amount, per, length, options)
      else
        for_length(eval(rate, environment, options), length, options)
      end
    end
  end

  defp multiplied(left, right, environment, options) do
    worked_out(:mul, left, right, environment, options)
  end

  # `finish - start` with names for 8 PM and 6 PM is two hours, and for 6 AM and 10 PM it is
  # the eight of a night. `start - finish` says the same by its first time.
  defp less({kind, _finish} = left, {:variable, _name} = start, environment, options)
       when kind in [:variable, :fields] do
    with {:ok, finish} <- operand_value(left, environment, options),
         {:ok, start} <- eval(start, environment, options) do
      ahead = seconds_ahead(finish, start)

      if ahead > 0 or ahead < -@half_a_day do
        apart(start, finish, options)
      else
        apart(finish, start, options)
      end
    end
  end

  # `finish - 9am`, where `finish` is 5:30 PM.
  defp less({:variable, _name} = left, {:fields, time}, environment, options)
       when is_clock(time) do
    with {:ok, finish} <- eval(left, environment, options),
         {:ok, start} <- Temporal.resolve(time, options) do
      ahead = seconds_ahead(finish, start)

      if is_nil(day_of(finish)) and (ahead > 0 or ahead < -@half_a_day) do
        combine(:sub, start, finish, options)
      else
        to_end(left, time, environment, options)
      end
    end
  end

  # `5:30pm - 9am` takes one from the other, and `10pm - 6am` is a night. Either could be
  # the other, and the shorter is what is meant.
  defp less({:fields, finish} = left, {:fields, start}, environment, options)
       when is_clock(finish) and is_clock(start) do
    with {:ok, finish} <- Temporal.resolve(finish, options),
         {:ok, begins} <- Temporal.resolve(start, options) do
      if seconds_ahead(finish, begins) in 1..(@half_a_day - 1) do
        combine(:sub, begins, finish, options)
      else
        to_end(left, start, environment, options)
      end
    end
  end

  # `6pm - now` is how long there is until it, and `9am - now` and `now - 9am` how long
  # since.
  defp less({:fields, %{hour: _hour} = time}, {:fields, now}, _environment, options)
       when not is_map_key(time, :day) and not is_map_key(time, :time_zone) and is_now(now) do
    from_now(time, now, options)
  end

  defp less({:fields, now}, {:fields, %{hour: _hour} = time}, _environment, options)
       when not is_map_key(time, :day) and not is_map_key(time, :time_zone) and is_now(now) do
    from_now(time, now, options)
  end

  # `tomorrow at 9:00 - 17:00` ends on the day it starts, as it does with `to`.
  defp less(left, {:fields, %{hour: _hour} = fields}, environment, options)
       when not is_map_key(fields, :day) do
    to_end(left, fields, environment, options)
  end

  # `Friday - Monday` is the days from one to the other, as with `to`.
  defp less(left, {:fields, %{day_of_week: _, relative: :this} = fields}, environment, options) do
    to_end(left, fields, environment, options)
  end

  # `June 5 - June 1` is as far as `June 1 - June 5`. With `to` between them the
  # first has to be the earlier, since a span is asked for and not a difference.
  defp less(left, right, environment, options) do
    with {:ok, left_value} <- operand_value(left, environment, options),
         {:ok, right_value} <- operand_value(right, environment, options) do
      apart(left_value, right_value, options)
    end
  end

  defp to_end(left, fields, environment, options) do
    with {:ok, left_value} <- operand_value(left, environment, options),
         {:ok, right_value} <- eval_end(fields, left_value, options) do
      combine(:sub, left_value, right_value, options)
    end
  end

  # `0-24 Uhr` is the whole day, and not the midnight that both its ends are.
  defp spanned({:fields, %{hour: 0} = from}, {:fields, %{end_of_day: true}}, _env, options)
       when not is_map_key(from, :day) do
    with {:ok, %Window{} = window} <- window(~T[00:00:00], ~T[00:00:00], "Etc/UTC", options) do
      {:ok, %{window | to: DateTime.add(window.from, 1, :day)}}
    end
  end

  defp spanned({:fields, %{hour: _hour} = time}, {:fields, now}, _environment, options)
       when not is_map_key(time, :day) and not is_map_key(time, :time_zone) and is_now(now) do
    until_now(time, now, options)
  end

  # `April 12 to June 15` is one span, and both ends belong to it. Resolved
  # independently each end took the year nearest today, which can be a
  # different year for each: asked on 1 November 2026 the April was 2027, as
  # the nearer one, and the June 2026, so the span ran backwards and was
  # refused. The far end now takes its year from the near one.
  defp spanned(from, {:fields, fields}, environment, options) do
    with {:ok, value} <- operand_value(from, environment, options),
         {:ok, target} <- eval_end(fields, value, options) do
      convert(value, target, options)
    end
  end

  defp spanned(from, target, environment, options) do
    with {:ok, value} <- operand_value(from, environment, options),
         {:ok, target} <- eval(target, environment, options) do
      convert(value, target, options)
    end
  end

  defp time?(%Unit{name: name}) do
    name in @times
  end

  defp time?(_value) do
    false
  end

  defp for_length({:ok, rate}, length, options) do
    combine(:mul, rate, length, options)
  end

  defp for_length({:error, reason}, _length, _options) do
    {:error, reason}
  end

  defp times_as_many(amount, {:unit, per}, length, options) do
    with {:ok, %Unit{value: count}} <- Unit.convert(length, per) do
      combine(:mul, amount, count, options)
    end
  end

  # Part of an hour is paid for as a part of one. Nothing says what a part of a
  # week or of a month is paid.
  defp paid_for(%Unit{value: value}, unit) when is_number(value) do
    if unit in ["hour", "minute", "second"] or trunc(value) == value do
      {:ok, {:quantity, value, unit}}
    else
      {:error, :dated_rate}
    end
  end

  defp paid_for(_parts, _unit) do
    {:error, :dated_rate}
  end

  # A night is counted as a day is.
  defp days_to(%{unit: "night"} = slots) do
    %{slots | unit: "day"}
  end

  defp days_to(slots) do
    slots
  end

  # Hours at so much an hour, or at so many kilometres an hour. A distance at a
  # speed is a time, and one at so many miles a gallon is fuel, so both divide.
  defp at_rate(%struct{} = quantity, %Rate{} = rate, options) when struct in [Unit, Window] do
    combine(:mul, quantity, rate, options)
  end

  # `Monday 9am to 5pm at $20/hour`. Days alone may be counted as nights or as days of work.
  defp at_rate(%Localize.Duration{year: 0, month: 0} = duration, rate, options)
       when duration.hour != 0 or duration.minute != 0 do
    seconds =
      duration.day * 86_400 + duration.hour * 3600 + duration.minute * 60 + duration.second

    with {:ok, length} <- Unit.new(hours(seconds), "hour") do
      at_rate(length, rate, options)
    end
  end

  defp at_rate(%Localize.Duration{}, %Rate{}, _options) do
    {:error, :dated_rate}
  end

  # `60 km/h from 9am to 5pm`
  defp at_rate(%Window{} = window, %Unit{} = rate, options) do
    with {:ok, length} <- Window.length(window) do
      at_rate(length, rate, options)
    end
  end

  defp at_rate(%Unit{} = quantity, %Unit{name: name} = rate, options) do
    parts = String.split(name, "-per-", parts: 2)

    cond do
      per?(quantity, parts) ->
        combine(:mul, quantity, rate, options)

      of?(quantity, parts) ->
        combine(:div, quantity, rate, options)

      of?(rate, String.split(quantity.name, "-per-", parts: 2)) ->
        combine(:div, rate, quantity, options)

      true ->
        {:error, {:unsupported_operation, :at, describe(quantity), describe(rate)}}
    end
  end

  # `3 apples at $2`, and `3 nuits à 100 €`, where a night is a unit.
  defp at_rate(count, %Money{} = price, options) when is_number(count) do
    combine(:mul, count, price, options)
  end

  defp at_rate(%Unit{name: name, value: count}, %Money{} = price, _options)
       when name in ["night", "item"] do
    Money.mult(price, count)
  end

  # `100 pages at 2 min per page`. No number is at a speed.
  defp at_rate(count, %Unit{name: name} = each, options) when is_number(count) do
    if String.contains?(name, "-per-") do
      {:error, {:unsupported_operation, :at, :number, name}}
    else
      combine(:mul, each, count, options)
    end
  end

  # `3 nights at rate`, where the rate is $100 a night.
  defp at_rate(count, %Rate{amount: amount, per: %Unit{name: name}}, _options)
       when is_number(count) and name in ["night", "item"] do
    Money.mult(amount, count)
  end

  defp at_rate(quantity, rate, _options) do
    {:error, {:unsupported_operation, :at, describe(quantity), describe(rate)}}
  end

  defp hours(seconds) when rem(seconds, 3600) == 0 do
    div(seconds, 3600)
  end

  defp hours(seconds) do
    seconds / 3600
  end

  defp of?(quantity, [of, _per]) do
    match?({:ok, _converted}, Unit.convert(quantity, of))
  end

  defp of?(_quantity, _no_rate) do
    false
  end

  defp per?(quantity, [_of, per]) do
    match?({:ok, _converted}, Unit.convert(quantity, per))
  end

  defp per?(_quantity, _no_rate) do
    false
  end

  defp quantity_at_rate(%struct{} = quantity, %Money{} = money, %Unit{} = per, options)
       when struct in [Unit, Window] do
    with {:ok, rate} <- combine(:div, money, per, options) do
      combine(:mul, quantity, rate, options)
    end
  end

  defp quantity_at_rate(left, right, divisor, options) do
    with {:ok, product} <- combine(:mul, left, right, options),
         {:ok, product} <- Magnitude.check(product) do
      combine(:div, product, divisor, options)
    end
  end

  defp of_amount(rate, {:ok, %Money{} = amount}) do
    {:ok, %{rate | amount: amount}}
  end

  defp of_amount(_rate, {:error, reason}) do
    {:error, reason}
  end

  defp apart(%Tempo{} = left, %Tempo{} = right, options) do
    with {:error, {:interval, :order}} <- combine(:sub, left, right, options) do
      combine(:sub, right, left, options)
    end
  end

  defp apart(left, right, options) do
    combine(:sub, left, right, options)
  end

  # The near end of a span is whatever the expression evaluated to, which is a
  # date for `April 12 to June 15` and for `April 12 + 3 weeks to June 15`
  # alike. Anything else — a number, a unit, a zone — is no span and the far
  # end is resolved on its own terms, which is also what keeps an ordinary
  # conversion to a date reading as it always did.
  #
  # `tomorrow at 9:00 to 17:00` ends on the day it starts, or on the next where
  # the clock has gone round, as `22:00 to 6:00` does.
  #
  # A time with a zone of its own waits for `Moment.span/2`, which knows what
  # day it is there.
  defp eval_end(%{hour: _hour} = time, %Tempo{} = value, options)
       when not is_map_key(time, :day) and not is_map_key(time, :day_of_week) and
              not is_map_key(time, :time_zone) do
    if is_nil(Tempo.hour(value)) or is_nil(Tempo.day(value)) do
      Temporal.resolve(time, options)
    else
      time_after(time, value, options)
    end
  end

  defp eval_end(fields, %Tempo{} = value, options) do
    case start_of(value) do
      {:ok, start} -> Temporal.resolve_end(fields, start, options)
      {:error, _coarser} -> Temporal.resolve(fields, options)
    end
  end

  defp eval_end(fields, %Moment{at: at}, options) do
    Temporal.resolve_end(fields, DateTime.to_date(at), options)
  end

  defp eval_end(fields, _value, options) do
    Temporal.resolve(fields, options)
  end

  # A month or a quarter that is the start of a span, `June to September`, starts on its
  # first day.
  defp start_of(%Tempo{} = value) do
    case Tempo.resolution(value) do
      :month -> Date.new(Tempo.year(value), Tempo.month(value), 1)
      :quarter -> Date.new(Tempo.year(value), Tempo.quarter_of_year(value) * 3 - 2, 1)
      _another -> Tempo.to_date(value)
    end
  end

  defp now_in(%Zones{name: zone}, options) do
    options
    |> Keyword.get_lazy(:reference_datetime, &DateTime.utc_now/0)
    |> Moment.shift_zone(zone)
  end

  # A time is on the clock of the place beside it. What is counted from now is on the
  # reader's already, and is taken there.
  defp in_place(%Tempo{} = time, %Zones{name: name} = zone, options) do
    if Temporal.of_now?(time) do
      here = Keyword.get_lazy(options, :reference_datetime, &DateTime.utc_now/0)

      with {:ok, moment} <- Temporal.in_zone(time, %Zones{name: here.time_zone}, options) do
        Moment.shift_zone(moment, name)
      end
    else
      Temporal.in_zone(time, zone, options)
    end
  end

  defp there(%Window{place: nil} = window, %Zones{name: name}, _options) do
    Window.in_zone(window, name)
  end

  defp there(%Tempo{} = time, zone, options) do
    if is_nil(Tempo.hour(time)) do
      convert(time, zone)
    else
      in_place(time, zone, options)
    end
  end

  defp there(value, zone, options) do
    convert(value, zone, options)
  end

  defp from_now(time, now, options) do
    with {:ok, now} <- Temporal.resolve(now, options),
         {:ok, here} <- Tempo.to_naive_datetime(now),
         {:ok, at} <- Temporal.resolve(on(time, here), options),
         {:ok, there} <- Tempo.to_naive_datetime(at) do
      if NaiveDateTime.after?(there, here) do
        combine(:sub, now, at, options)
      else
        combine(:sub, at, now, options)
      end
    end
  end

  # The time between now and a time in a place on the day it is there.
  defp from_now_there(now, there, options) do
    at = moment_of(there)

    with {:ok, now} <- in_place(now, %Zones{name: at.time_zone}, options) do
      now = moment_of(now)

      if DateTime.after?(at, now) do
        Moment.span(%Moment{at: now}, %Moment{at: at}, options)
      else
        Moment.span(%Moment{at: at}, %Moment{at: now}, options)
      end
    end
  end

  defp moment_of(%Moment{at: at}) do
    at
  end

  defp moment_of(%DateTime{} = at) do
    at
  end

  # `6pm to now`, where 6 PM is the last there was.
  defp until_now(time, now, options) do
    with {:ok, now} <- Temporal.resolve(now, options),
         {:ok, here} <- Tempo.to_naive_datetime(now),
         {:ok, at} <- Temporal.resolve(on(time, last_day_with(time, here)), options) do
      combine(:sub, at, now, options)
    end
  end

  defp last_day_with(time, here) do
    if {time.hour, Map.get(time, :minute, 0)} > {here.hour, here.minute} do
      NaiveDateTime.add(here, -1, :day)
    else
      here
    end
  end

  # How far one time of day is ahead of another, and nothing where either is no time.
  defp seconds_ahead(%Tempo{} = one, %Tempo{} = other) do
    case {Temporal.to_time(one), Temporal.to_time(other)} do
      {{:ok, one}, {:ok, other}} -> Time.diff(one, other)
      _not_times -> 0
    end
  end

  defp seconds_ahead(_one, _other) do
    0
  end

  defp day_of(%Tempo{} = value) do
    Tempo.day(value)
  end

  defp day_of(_value) do
    nil
  end

  defp time_after(time, value, options) do
    with {:ok, start} <- Tempo.to_naive_datetime(value),
         {:ok, finish} <- Temporal.resolve(on(time, start), options),
         {:ok, at} <- Tempo.to_naive_datetime(finish) do
      if NaiveDateTime.before?(at, start) or (at == start and is_map_key(time, :end_of_day)) do
        Temporal.resolve(on(time, NaiveDateTime.add(start, 1, :day)), options)
      else
        {:ok, finish}
      end
    end
  end

  defp on(time, day) do
    Map.merge(time, %{year: day.year, month: day.month, day: day.day})
  end

  defp target_for(%Money{}, _unit, code) do
    {:currency, code}
  end

  defp target_for(_value, unit, _code) do
    {:unit, unit}
  end

  # ── Negation ────────────────────────────────────────────────────────────

  defp negate(value) when is_number(value) do
    {:ok, -value}
  end

  defp negate(%Unit{} = unit) do
    Math.negate(unit)
  end

  defp negate(%Money{} = money) do
    Money.negate(money)
  end

  defp negate(%Percentage{value: value}) do
    {:ok, Percentage.new(-value)}
  end

  defp negate(%Rate{amount: amount} = rate) do
    with {:ok, amount} <- negate(amount) do
      {:ok, %{rate | amount: amount}}
    end
  end

  defp negate(%Tempo.Duration{} = duration) do
    {:ok, Tempo.Duration.negate(duration)}
  end

  # Everything else. A date has no negative, and neither has a zone — but a
  # line can still ask for one, because a hyphen is a minus sign to the
  # tokenizer: `après-demain` arrived here as the negation of a date. This
  # module promises never to raise on the render path, and without this clause
  # that line raised.
  defp negate(value) do
    {:error, {:cannot_negate, describe(value)}}
  end

  # ── Arithmetic on the reader's day ──────────────────────────────────────

  # The operations that need to know what day it is, because a bare time has
  # none of its own. Every one of them takes the same day, the reader's, so
  # two times set against each other on one line never land a day apart merely
  # because their zones do not agree on the date.
  #
  # `6pm Sydney` reaches here as juxtaposition — the same implicit
  # multiplication that builds `3 meters` — because a zone sits beside a time
  # exactly as a unit sits beside a number.
  defp combine(:mul, %Tempo{} = left, %Zones{} = zone, options) do
    in_place(left, zone, options)
  end

  defp combine(:mul, %Zones{} = zone, %Tempo{} = right, options) do
    in_place(right, zone, options)
  end

  # `January 10 - February 5` is the span *between* two dates, not a
  # subtraction of one instant from another — so the operands run left to
  # right, earlier to later, and the answer is a duration rather than a date.
  #
  # The answer comes back as a `Localize.Duration` rather than Tempo's own,
  # because the two count differently and only one of them is readable: Tempo
  # measures the span exactly, in seconds, while `Localize.Duration` breaks it
  # into calendar components and renders them in the sheet's locale — "26
  # days", "26 Tage". Seconds are the right internal answer and the wrong thing
  # to show someone.
  #
  # Two ends that both give a time are measured to it. Where only one does, the
  # days are counted and the time is no part of them.
  defp combine(:sub, %Tempo{} = left, %Tempo{} = right, options) do
    case span_ends(left, right) do
      {{:ok, from}, {:ok, to}} ->
        span(Localize.Duration.new(from, to), from, to)

      # Time-only values have no date to span across, so they get the
      # clock-time reading instead.
      _not_a_date ->
        clock_span(left, right, options)
    end
  end

  # `6pm Berlin - now` and `now - 6pm Berlin`
  defp combine(:sub, %Tempo{} = now, there, options) when is_zoned(there) do
    if Temporal.of_now?(now) do
      from_now_there(now, there, options)
    else
      convert(now, there, options)
    end
  end

  defp combine(:sub, there, %Tempo{} = now, options) when is_zoned(there) do
    if Temporal.of_now?(now) do
      from_now_there(now, there, options)
    else
      convert(there, now, options)
    end
  end

  defp combine(:sub, left, right, options) when is_between_zones(left, right) do
    convert(left, right, options)
  end

  defp combine(operator, left, right, _options) do
    apply_operator(operator, left, right)
  end

  # ── Arithmetic ──────────────────────────────────────────────────────────

  # A week has the number of its first day, by weeks that begin on it.
  defp date_of(%Week{first: first}) do
    {:ok, first}
  end

  defp date_of(%Tempo{} = day) do
    with {:error, _reason} <- Tempo.to_date(day) do
      {:error, :not_a_day}
    end
  end

  defp date_of(_value) do
    {:error, :not_a_day}
  end

  # `VAT = 25%` is the only way a sheet gets a rate. There is no configured
  # fallback, because a sheet is shared by URL and has to mean the same thing
  # to whoever opens it, and because a guessed rate answers `$0.00` — which
  # reads like a number rather than like a missing declaration.
  #
  # Only the *rate* is taken from the declaration, never the semantics:
  # `VAT on $300` stays the tax amount, where `25% on $300` is the grossed-up
  # total. Binding the name to a plain percentage would have quietly swapped
  # one for the other, which is what this phrase family exists to prevent.
  defp declared_rate(%SalesTax{name: name} = tax, environment) do
    wanted = String.downcase(name)

    Enum.find_value(environment, {:error, {:undeclared_rate, name}}, fn
      {key, %Percentage{} = rate} when is_binary(key) ->
        if String.downcase(key) == wanted do
          {:ok, %{tax | rate: rate}}
        end

      _not_a_rate ->
        nil
    end)
  end

  # ── Several days ──

  # Several dates with no year are each the next one, as those of a repeat are. What is
  # counted to or from a date finds its own year.
  defp ahead({:date, :nearest, month, day} = date, options) do
    case Temporal.next_year(fields(date, options), options) do
      %{year: year} -> {:date, year, month, day}
      _no_year -> date
    end
  end

  defp ahead({:holiday, :nearest, name} = day, options) do
    case Temporal.next_year(fields(day, options), options) do
      %{year: year} -> {:holiday, year, name}
      _no_year -> day
    end
  end

  defp ahead(node, _options) when elem(node, 0) in @counted do
    node
  end

  defp ahead(node, options) when is_tuple(node) do
    node
    |> Tuple.to_list()
    |> Enum.map(&ahead(&1, options))
    |> List.to_tuple()
  end

  defp ahead(nodes, options) when is_list(nodes) do
    Enum.map(nodes, &ahead(&1, options))
  end

  defp ahead(value, _options) do
    value
  end

  defp apply_operator(:add, left, right) when is_number(left) and is_number(right) do
    {:ok, left + right}
  end

  defp apply_operator(:sub, left, right) when is_number(left) and is_number(right) do
    {:ok, left - right}
  end

  defp apply_operator(:mul, left, right) when is_number(left) and is_number(right) do
    {:ok, left * right}
  end

  defp apply_operator(:div, _left, right) when right == 0 do
    {:error, :division_by_zero}
  end

  defp apply_operator(:div, left, right) when is_number(left) and is_number(right) do
    {:ok, left / right}
  end

  # What is left has the sign of what is divided by, as the clock has it: three
  # hours before one is ten.
  defp apply_operator(:mod, _left, right) when right == 0 do
    {:error, :division_by_zero}
  end

  defp apply_operator(:mod, left, right) when is_integer(left) and is_integer(right) do
    {:ok, Integer.mod(left, right)}
  end

  defp apply_operator(:mod, left, right) when is_number(left) and is_number(right) do
    {:ok, left - right * Float.floor(left / right)}
  end

  defp apply_operator(:pow, left, right) when is_number(left) and is_number(right) do
    Magnitude.power(left, right)
  end

  # Addition and subtraction need conformable quantities. `Localize.Unit.Math`
  # converts the right operand into the left's unit and reports a
  # `UnitConversionError` when the dimensions disagree, which is exactly the
  # message the user needs.
  defp apply_operator(:add, %Unit{} = left, %Unit{} = right) do
    Math.add(left, right)
  end

  defp apply_operator(:sub, %Unit{} = left, %Unit{} = right) do
    Math.sub(left, right)
  end

  # A quantity plus a bare number is meaningless — `3 metres + 2` has no
  # answer, and guessing one would be worse than declining.
  defp apply_operator(operator, %Unit{} = left, right)
       when operator in [:add, :sub] and is_number(right) do
    {:error, {:incompatible, left.name, :number}}
  end

  defp apply_operator(operator, left, %Unit{} = right)
       when operator in [:add, :sub] and is_number(left) do
    {:error, {:incompatible, :number, right.name}}
  end

  # `5 days * 8 hours` is no number of square days.
  defp apply_operator(:mul, %Unit{name: left}, %Unit{name: right})
       when left in @lengths_of_time and right in @lengths_of_time do
    {:error, {:unsupported_operation, :mul, left, right}}
  end

  defp apply_operator(:mul, %Unit{} = left, %Unit{} = right) do
    with {:ok, right} <- Rate.counted_in(right, left),
         {:ok, left} <- Rate.counted_in(left, right) do
      Math.mult(left, right)
    end
  end

  # `8 hours a week` is that and no fraction of a week, and `2 weeks / 1 day` is 14.
  defp apply_operator(:div, %Unit{name: name} = left, %Unit{name: per, value: 1} = right)
       when name in @lengths_of_time and per in @lengths_of_time do
    if shorter?(name, per) do
      Unit.new(left.value, "#{name}-per-#{per}")
    else
      Math.div(left, right)
    end
  end

  # Multiplication is commutative, but `Math.mult/2` wants the quantity first —
  # and `3 meters` reaches us as `3 × meter`, number first.
  defp apply_operator(:mul, %Unit{} = left, right) when is_number(right) do
    Math.mult(left, right)
  end

  defp apply_operator(:mul, left, %Unit{} = right) when is_number(left) do
    Math.mult(right, left)
  end

  defp apply_operator(:div, %Unit{} = left, %Unit{} = right) do
    Math.div(left, right)
  end

  defp apply_operator(:div, %Unit{} = left, right) when is_number(right) do
    Math.div(left, right)
  end

  # A number over a quantity is that number times the quantity's reciprocal:
  # `60 / (1 hour)` is 60 per hour.
  defp apply_operator(:div, left, %Unit{} = right) when is_number(left) do
    with {:ok, inverted} <- Math.invert(right) do
      Math.mult(inverted, left)
    end
  end

  # `m^2` is `m × m`. Only whole, positive powers are read, and none past
  # `@largest_unit_power`. Each one is another multiplication.
  defp apply_operator(:pow, %Unit{}, right)
       when is_integer(right) and right > @largest_unit_power do
    {:error, :out_of_range}
  end

  defp apply_operator(:pow, %Unit{} = left, right) when is_integer(right) and right > 0 do
    Enum.reduce_while(2..right//1, {:ok, left}, fn _step, {:ok, accumulated} ->
      case Math.mult(accumulated, left) do
        {:ok, product} -> {:cont, {:ok, product}}
        {:error, reason} -> {:halt, {:error, reason}}
      end
    end)
  end

  # ── Money ───────────────────────────────────────────────────────────────

  defp apply_operator(:add, %Money{} = left, %Money{} = right) do
    Money.add(left, right)
  end

  defp apply_operator(:sub, %Money{} = left, %Money{} = right) do
    Money.sub(left, right)
  end

  defp apply_operator(:mul, %Money{} = left, right) when is_number(right) do
    Money.mult(left, right)
  end

  defp apply_operator(:mul, left, %Money{} = right) when is_number(left) do
    Money.mult(right, left)
  end

  defp apply_operator(:div, %Money{} = left, right) when is_number(right) and right != 0 do
    Money.div(left, right)
  end

  # Money over money is a ratio, and a ratio is a plain number — `$50 / $200`
  # is a quarter, not a quarter of a dollar.
  defp apply_operator(:div, %Money{} = left, %Money{} = right) do
    if Decimal.equal?(right.amount, 0) do
      {:error, :division_by_zero}
    else
      {:ok, Decimal.to_float(Decimal.div(left.amount, right.amount))}
    end
  end

  # A percentage of money keeps the currency, and the rounding rules that go
  # with it: `$300 + 15%` is $345.00.
  defp apply_operator(operator, %Money{} = left, %Percentage{} = right)
       when operator in [:add, :sub] do
    with {:ok, portion} <- Money.mult(left, Percentage.to_decimal(right)) do
      apply_operator(operator, left, portion)
    end
  end

  defp apply_operator(:mul, %Money{} = left, %Percentage{} = right) do
    Money.mult(left, Percentage.to_decimal(right))
  end

  defp apply_operator(:mul, %Percentage{} = left, %Money{} = right) do
    Money.mult(right, Percentage.to_decimal(left))
  end

  # `$300 + VAT` grosses a net price up.
  defp apply_operator(:add, %Money{} = money, %SalesTax{} = tax) do
    Money.mult(money, SalesTax.gross_multiplier(tax))
  end

  # `$300 - VAT` recovers the net price from a gross one, which is division by
  # 1.15 rather than subtraction of 15%. Subtracting would be wrong by the
  # tax on the tax.
  defp apply_operator(:sub, %Money{} = money, %SalesTax{} = tax) do
    Money.div(money, SalesTax.gross_multiplier(tax))
  end

  # ── Rates ───────────────────────────────────────────────────────────────

  # `$99 per week`. Only money needs a rate type; a quantity over a unit is
  # already a compound unit and the unit engine handles it.
  defp apply_operator(:div, %Money{} = left, %Unit{} = right) do
    Rate.new(left, right)
  end

  # `€1000 / €20/hour` is how long the money lasts.
  defp apply_operator(:div, %Money{} = left, %Rate{amount: amount, per: per}) do
    with {:ok, times} <- apply_operator(:div, left, amount) do
      apply_operator(:mul, per, times)
    end
  end

  # `$50/week × 12 weeks` is the whole point of having rates.
  defp apply_operator(:mul, %Rate{} = left, %Unit{} = right) do
    Rate.multiply(left, right)
  end

  defp apply_operator(:mul, %Unit{} = left, %Rate{} = right) do
    Rate.multiply(right, left)
  end

  defp apply_operator(:add, %Rate{} = left, %Rate{} = right) do
    Rate.add(left, right)
  end

  defp apply_operator(:sub, %Rate{} = left, %Rate{} = right) do
    with {:ok, taken} <- negate(right) do
      Rate.add(left, taken)
    end
  end

  defp apply_operator(:div, %Rate{} = left, %Rate{per: per} = right) do
    with {:ok, alike} <- Rate.convert(left, per) do
      apply_operator(:div, alike.amount, right.amount)
    end
  end

  # `€20/hour + 20%` and `€20/hour / 2` are done to the amount.
  defp apply_operator(operator, %Rate{} = left, %Percentage{} = right)
       when operator in [:add, :sub, :mul] do
    of_amount(left, apply_operator(operator, left.amount, right))
  end

  defp apply_operator(:mul, %Percentage{} = left, %Rate{} = right) do
    of_amount(right, apply_operator(:mul, left, right.amount))
  end

  defp apply_operator(operator, %Rate{} = left, right)
       when operator in [:mul, :div] and is_number(right) do
    of_amount(left, apply_operator(operator, left.amount, right))
  end

  # A currency over a unit is not a value but the *shape* of one: the `€/month`
  # in `€30/day in €/month`. It only ever appears as a conversion target.
  defp apply_operator(:div, {:currency, code}, %Unit{} = right) do
    {:ok, {:rate_target, code, right}}
  end

  # ── Percentages ─────────────────────────────────────────────────────────
  #
  # The rules read oddly in isolation but are exactly what people mean. See
  # the table in `Reckon.Percentage`.

  # Two percentages have nothing to be a percentage *of*, so they combine as
  # percentages: `10% + 20%` is 30%.
  defp apply_operator(operator, %Percentage{} = left, %Percentage{} = right)
       when operator in [:add, :sub] do
    combined = plain(operator, left.value, right.value)
    {:ok, Percentage.new(combined)}
  end

  # A bare number in the company of a percentage is read as a proportion, so
  # `30% + 0.4` is 70% rather than 30.4%. `20% + 20` is no proportion.
  defp apply_operator(operator, %Percentage{} = left, right)
       when operator in [:add, :sub] and is_number(right) and abs(right) <= 1 do
    apply_operator(operator, left, Percentage.coerce(right))
  end

  # But a percentage applied *to* something is relative to that something:
  # `200 + 10%` is 220, not 200.1.
  defp apply_operator(operator, left, %Percentage{} = right)
       when operator in [:add, :sub] and is_number(left) do
    {:ok, plain(operator, left, Percentage.of(right, left))}
  end

  # Multiplication and division always yield a plain number, whichever side
  # the percentage is on: `50% × 30` and `30 × 50%` are both 15.
  defp apply_operator(:mul, %Percentage{} = left, right) when is_number(right) do
    {:ok, Percentage.of(left, right)}
  end

  defp apply_operator(:mul, left, %Percentage{} = right) when is_number(left) do
    {:ok, Percentage.of(right, left)}
  end

  defp apply_operator(:mul, %Percentage{} = left, %Percentage{} = right) do
    {:ok, Percentage.new(Percentage.of(left, right.value))}
  end

  defp apply_operator(:div, %Percentage{} = left, right)
       when is_number(right) and right != 0 do
    {:ok, Percentage.new(left.value / right)}
  end

  # A percentage of a quantity keeps the quantity: `100 metres + 15%` is 115
  # metres, and the unit engine does the arithmetic.
  defp apply_operator(operator, %Unit{} = left, %Percentage{} = right)
       when operator in [:add, :sub] do
    with {:ok, portion} <- Math.mult(left, Percentage.to_decimal(right)) do
      apply_operator(operator, left, portion)
    end
  end

  defp apply_operator(:mul, %Unit{} = left, %Percentage{} = right) do
    Math.mult(left, Percentage.to_decimal(right))
  end

  defp apply_operator(:mul, %Percentage{} = left, %Unit{} = right) do
    Math.mult(right, Percentage.to_decimal(left))
  end

  # ── Windows ─────────────────────────────────────────────────────────────

  # `9am to 5pm London and 9am to 5pm New York`. The comparison happens on the
  # underlying instants, so it is correct across zones without this knowing
  # anything about offsets.
  defp apply_operator(:intersect, %Window{} = left, %Window{} = right) do
    {:ok, Window.intersect(left, right)}
  end

  # A window juxtaposed with a zone is that window read in that zone.
  defp apply_operator(:mul, %Window{} = window, %Zones{name: zone}) do
    Window.in_zone(window, zone)
  end

  defp apply_operator(:mul, %Zones{name: zone}, %Window{} = window) do
    Window.in_zone(window, zone)
  end

  # In a sum a window is the time it lasts: `(9am-5pm) * 5`, and the lunch hour
  # taken from a day.
  defp apply_operator(operator, %Window{} = left, %Window{} = right)
       when operator in [:add, :sub] do
    with {:ok, left} <- Window.length(left),
         {:ok, right} <- Window.length(right) do
      apply_operator(operator, left, right)
    end
  end

  defp apply_operator(operator, %Window{} = window, %Unit{} = unit)
       when operator in [:add, :sub] do
    with {:ok, length} <- Window.length(window) do
      apply_operator(operator, length, unit)
    end
  end

  defp apply_operator(operator, %Unit{} = unit, %Window{} = window)
       when operator in [:add, :sub] do
    with {:ok, length} <- Window.length(window) do
      apply_operator(operator, unit, length)
    end
  end

  defp apply_operator(operator, %Window{} = window, factor)
       when operator in [:mul, :div] and is_factor(factor) do
    with {:ok, length} <- Window.length(window) do
      apply_operator(operator, length, factor)
    end
  end

  defp apply_operator(:mul, factor, %Window{} = window) when is_factor(factor) do
    with {:ok, length} <- Window.length(window) do
      apply_operator(:mul, factor, length)
    end
  end

  # ── Zones ───────────────────────────────────────────────────────────────

  # A zone with nothing to anchor it is not a value. `flight to Paris` must
  # stay an ordinary note rather than becoming a clock reading, so this
  # declines rather than inventing "the time in Paris".
  defp apply_operator(_operator, %Zones{}, _right) do
    {:error, :bare_zone}
  end

  defp apply_operator(_operator, _left, %Zones{}) do
    {:error, :bare_zone}
  end

  # A calendar with nothing to name is not a value either, and for the same
  # reason: `Chinese` and `Indian` are ordinary words.
  defp apply_operator(_operator, {:calendar, _calendar}, _right) do
    {:error, :bare_calendar}
  end

  defp apply_operator(_operator, _left, {:calendar, _calendar}) do
    {:error, :bare_calendar}
  end

  # ── Temporal arithmetic ─────────────────────────────────────────────────

  # `June 12 + 3 weeks`. The duration arrives as an ordinary unit quantity,
  # because the unit engine already knows what a week is, or as months and days
  # together, which no one unit holds. `Temporal.duration/1` takes either.
  defp apply_operator(operator, %Tempo{} = left, %module{} = right)
       when operator in [:add, :sub] and module in [Unit, Tempo.Duration] do
    with {:ok, duration} <- Temporal.duration(right) do
      shift(left, duration, operator)
    end
  end

  # `3 weeks after June 12` reads the other way round, and addition commutes.
  defp apply_operator(:add, %module{} = left, %Tempo{} = right)
       when module in [Unit, Tempo.Duration] do
    with {:ok, duration} <- Temporal.duration(left) do
      shift(right, duration, :add)
    end
  end

  # `6pm Sydney + 2 hours`, on the clock in Sydney.
  defp apply_operator(operator, left, %module{} = right)
       when operator in [:add, :sub] and is_zoned(left) and module in [Unit, Tempo.Duration] do
    with {:ok, duration} <- Temporal.duration(right) do
      Moment.shift(left, duration, operator)
    end
  end

  defp apply_operator(:add, %module{} = left, right)
       when is_zoned(right) and module in [Unit, Tempo.Duration] do
    apply_operator(:add, right, left)
  end

  # `1 month 3 days + 2 days`.
  defp apply_operator(operator, %left_module{} = left, %right_module{} = right)
       when operator in [:add, :sub] and
              (left_module == Tempo.Duration or right_module == Tempo.Duration) and
              left_module in [Unit, Tempo.Duration] and right_module in [Unit, Tempo.Duration] do
    with {:ok, left} <- Temporal.duration(left),
         {:ok, right} <- Temporal.duration(right) do
      {:ok, together(operator, left, right)}
    end
  end

  # `day length in Berlin + 1 hour`, and the difference between two of them.
  defp apply_operator(operator, %Localize.Duration{} = left, %module{} = right)
       when operator in [:add, :sub] and module in [Unit, Localize.Duration] do
    with {:ok, %Unit{value: seconds}} <- in_seconds(left),
         {:ok, %Unit{value: others}} <- in_seconds(right) do
      {:ok, of_seconds(round(combined(operator, seconds, others)), left)}
    end
  end

  # `(June 12 - June 5) * 3`
  defp apply_operator(operator, %Localize.Duration{} = length, times)
       when operator in [:mul, :div] and is_number(times) and times != 0 do
    with {:ok, %Unit{value: seconds}} <- in_seconds(length) do
      seconds =
        if operator == :mul do
          seconds * times
        else
          seconds / times
        end

      {:ok, of_seconds(round(seconds), length)}
    end
  end

  defp apply_operator(:mul, times, %Localize.Duration{} = length) when is_number(times) do
    apply_operator(:mul, length, times)
  end

  defp apply_operator(:mul, %Tempo.Duration{} = duration, times) when is_integer(times) do
    {:ok, Tempo.Duration.multiply(duration, times)}
  end

  defp apply_operator(:mul, times, %Tempo.Duration{} = duration) when is_integer(times) do
    {:ok, Tempo.Duration.multiply(duration, times)}
  end

  # `this week + 2 weeks`. Three days from a week is not one.
  defp apply_operator(operator, %Week{} = week, %Unit{} = quantity)
       when operator in [:add, :sub] do
    direction =
      if operator == :add do
        1
      else
        -1
      end

    with :error <- Week.shift(week, quantity, direction) do
      {:error, {:unsupported_operation, operator, describe(week), describe(quantity)}}
    end
  end

  defp apply_operator(operator, left, right) do
    {:error, {:unsupported_operation, operator, describe(left), describe(right)}}
  end

  # In days where the first of the two lengths is in days, `June 12 - June 5 - 2 days`, and
  # in hours where it is not.
  defp of_seconds(seconds, %Localize.Duration{day: days}) when days > 0 and seconds >= 86_400 do
    rest = Localize.Duration.new_from_seconds(rem(seconds, 86_400))

    %{rest | day: div(seconds, 86_400)}
  end

  defp of_seconds(seconds, _length) do
    Localize.Duration.new_from_seconds(seconds)
  end

  defp combined(:add, left, right) do
    left + right
  end

  defp combined(:sub, left, right) do
    left - right
  end

  defp in_seconds(%Unit{} = quantity) do
    Unit.convert(quantity, "second")
  end

  # Months have no number of seconds.
  defp in_seconds(%Localize.Duration{year: 0, month: 0} = length) do
    days = length.day * 86_400

    Unit.new(days + length.hour * 3600 + length.minute * 60 + length.second, "second")
  end

  defp in_seconds(%Localize.Duration{} = length) do
    {:error, {:cannot_convert, describe(length), "second"}}
  end

  defp shorter?(name, per) do
    Enum.find_index(@lengths_of_time, &(&1 == name)) <
      Enum.find_index(@lengths_of_time, &(&1 == per))
  end

  defp together(:add, left, right) do
    Tempo.Duration.add(left, right)
  end

  defp together(:sub, left, right) do
    Tempo.Duration.subtract(left, right)
  end

  # `Localize.Duration.new/2` refuses with an `ArgumentError` whose message is
  # written for a developer, in English, and names the dates as `~D` sigils.
  # It refuses for one of two reasons, and both are visible in the operands
  # themselves, so the reason is read from those rather than from the message
  # — which would tie this to Localize's wording and break on a reword.
  defp span({:error, _reason}, from, to) do
    {:error, {:interval, span_reason(from, to)}}
  end

  defp span(result, _from, _to) do
    result
  end

  defp span_ends(left, right) do
    if is_nil(Tempo.hour(left)) or is_nil(Tempo.hour(right)) do
      {Tempo.to_date(left), Tempo.to_date(right)}
    else
      {Tempo.to_naive_datetime(left), Tempo.to_naive_datetime(right)}
    end
  end

  defp span_reason(%{calendar: calendar}, %{calendar: other}) when calendar != other do
    :calendars
  end

  defp span_reason(_from, _to) do
    :order
  end

  # ── Values listed on one line ───────────────────────────────────────────

  defp each_value([], _environment, _options) do
    {:ok, []}
  end

  defp each_value([node | rest], environment, options) do
    with {:ok, value} <- eval(node, environment, options),
         {:ok, values} <- each_value(rest, environment, options) do
      {:ok, [value | values]}
    end
  end

  defp aggregated(wanted, [first | rest] = values, locale) do
    together = Aggregate.combine(values, wanted, locale, Aggregate.latest_rates())

    if is_nil(together) do
      {:error, {:unsupported_operation, :add, describe(first), describe(List.last(rest))}}
    else
      {:ok, together}
    end
  end

  # ── Prepositional phrases ───────────────────────────────────────────────
  #
  # `of`, `off` and `on` put the operator first and the amount second, the
  # reverse of `200 + 10%`. The preposition survives into the tree because it
  # distinguishes readings the operands cannot: `VAT on $300` treats $300 as a
  # net price, `VAT of $300` as a gross one.

  # Percentages: `10% of 200` is the portion, `off` and `on` the whole less or
  # plus that portion.
  defp apply_phrase(:of, %Percentage{} = percentage, value) do
    apply_operator(:mul, value, percentage)
  end

  # `20% on 30%` may be 36% or 50%.
  defp apply_phrase(preposition, %Percentage{}, %Percentage{}) when preposition in [:on, :off] do
    {:error, {:unsupported_phrase, preposition, :percentage, :percentage}}
  end

  defp apply_phrase(:off, %Percentage{} = percentage, value) do
    apply_operator(:sub, value, percentage)
  end

  defp apply_phrase(:on, %Percentage{} = percentage, value) do
    apply_operator(:add, value, percentage)
  end

  # Sales tax. See `Reckon.SalesTax` for why `on` and `of` differ.
  defp apply_phrase(:on, %SalesTax{} = tax, %Money{} = money) do
    apply_operator(:mul, money, tax.rate)
  end

  defp apply_phrase(:off, %SalesTax{} = tax, %Money{} = money) do
    Money.div(money, SalesTax.gross_multiplier(tax))
  end

  defp apply_phrase(:of, %SalesTax{} = tax, %Money{} = money) do
    with {:ok, net} <- Money.div(money, SalesTax.gross_multiplier(tax)) do
      Money.sub(money, net)
    end
  end

  defp apply_phrase(preposition, left, right) do
    {:error, {:unsupported_phrase, preposition, describe(left), describe(right)}}
  end

  # Two clock times bound a span rather than subtracting. Soulver's own
  # documentation concedes the minus sign is ambiguous here — `5pm - 7pm` is
  # read by most people as a range and `5pm - 2pm` as a subtraction — and
  # resolves it by always measuring the gap. So do we: the answer is a
  # duration either way, which is what makes both readings agree.
  #
  # When the second time is earlier on the clock it means the following day,
  # so `4pm to 3am` is eleven hours rather than negative thirteen.
  defp clock_span(left, right, options) do
    case {Temporal.to_time(left), Temporal.to_time(right)} do
      {{:ok, from}, {:ok, to}} -> window(from, to, "Etc/UTC", options)
      _not_a_time -> gap(Tempo.duration(left, right))
    end
  end

  # `June 2026 to June 2026`, whose ends are no moments to measure between.
  defp gap({:error, %Tempo.IntervalEndpointsError{}}) do
    {:error, {:interval, :not_values}}
  end

  # `from 9am to Friday`, whose hour is of no day.
  defp gap({:error, %Tempo.FrameError{}}) do
    {:error, {:interval, :not_values}}
  end

  defp gap(result) do
    result
  end

  defp window(from, to, zone, options) do
    date = Keyword.get_lazy(options, :reference_date, &Date.utc_today/0)

    Window.new(from, to, zone: zone, date: date)
  end

  defp window_there(from, to, options) do
    with {:ok, window} <- window(from, DateTime.to_time(to), to.time_zone, options) do
      {:ok, %{window | place: :own}}
    end
  end

  # `Monday morning + 3 days` is Thursday morning, and two hours from a morning is no
  # time.
  defp shift(%Tempo{} = tempo, duration, :add) do
    if not is_nil(Temporal.part(tempo)) and Enum.any?(duration.units, &within_a_day?/1) do
      {:error, :not_a_clock_time}
    else
      with {:ok, tempo} <- counted_from(tempo, duration) do
        Tempo.shift(tempo, duration)
      end
    end
  end

  defp shift(%Tempo{} = tempo, duration, :sub) do
    shift(tempo, Tempo.Duration.negate(duration), :add)
  end

  defp within_a_day?({unit, _count}) do
    unit in [:hour, :minute, :second]
  end

  # `Q2 2027 + 1 month` is counted from the quarter's first month, where three
  # months are the next quarter.
  defp counted_from(tempo, duration) do
    if Tempo.resolution(tempo) == :quarter and part_of_quarter?(duration) do
      Tempo.new(year: Tempo.year(tempo), month: Tempo.quarter_of_year(tempo) * 3 - 2)
    else
      {:ok, tempo}
    end
  end

  defp part_of_quarter?(%Tempo.Duration{units: units}) do
    rem(Keyword.get(units, :month, 0), 3) != 0 or
      Enum.any?(units, fn {unit, _count} -> unit not in [:year, :month] end)
  end

  defp plain(:add, left, right) do
    left + right
  end

  defp plain(:sub, left, right) do
    left - right
  end

  # ── Conversion ──────────────────────────────────────────────────────────

  # `7:30 to 20:45` and `3 March to 30 May` read `to` as a range rather than a
  # conversion — the answer is how much time lies between the two, which is the
  # same thing the minus sign produces for a pair of temporal values.
  defp convert(%Tempo{} = from, %Tempo{} = to, options) do
    combine(:sub, from, to, options)
  end

  # `9am to 5pm London`. The zone reaches the right-hand endpoint first, since
  # juxtaposition binds tighter than `to` — and taking the span's zone from
  # that endpoint is exactly right, because both endpoints are wall-clock
  # readings in the same place.
  defp convert(%Tempo{} = from, %DateTime{} = to, options) do
    case Temporal.to_time(from) do
      {:ok, time} -> window_there(time, to, options)
      :error -> Moment.span(from, to, options)
    end
  end

  defp convert(from, to, options) when is_between_zones(from, to) do
    Moment.span(from, to, options)
  end

  # `start in Berlin`, where `start` is counted from now
  defp convert(%Tempo{} = moment, %Zones{} = zone, options) do
    if Temporal.of_now?(moment) do
      in_place(moment, zone, options)
    else
      convert(moment, zone)
    end
  end

  defp convert(source, target, _options) do
    convert(source, target)
  end

  defp convert(%Unit{} = source, %Unit{} = target) do
    Unit.convert(source, target.name)
  end

  # `42 km in local units`. The target is not a unit but a question — what does
  # a reader here measure this in? — and CLDR answers it from the territory:
  # `en-AU` keeps kilometres, `en-US` gets miles, `en-GB` gets miles but keeps
  # Celsius. This is the one conversion whose answer depends on who is asking,
  # which is why it needs the whole language tag and not just a language.
  #
  # The answer can be more than one unit. A height that is 180 cm to an
  # Australian is 5 foot 10.87 inches to an American, and CLDR says so by
  # returning both parts — so the list is kept rather than flattened to its
  # first element, and `Reckon.Value` renders it.
  # `200 EUR in preferred currency`. The territory decides which, exactly as it
  # decides whether a distance is miles — and the rate comes from the exchange
  # service, so a line asking this before any rates arrive is refused rather
  # than answered with a stale or invented number.
  defp convert(%Money{} = money, {:preference, locale, :currency}) do
    with {:ok, currency} <- Localize.Currency.currency_from_locale(locale) do
      convert(money, {:currency, currency})
    end
  end

  defp convert(%Unit{} = source, {:preference, locale, usage}) do
    case Localize.Unit.localize(source, locale: locale, usage: usage) do
      {:ok, [single]} -> {:ok, single}
      {:ok, parts} when is_list(parts) -> {:ok, parts}
      {:error, _reason} -> {:error, :no_local_unit}
    end
  end

  # `sunrise to sunset in Berlin in minutes`, `9am to 5pm in minutes`
  defp convert(%Localize.Duration{} = length, %Unit{name: unit}) do
    with {:ok, seconds} <- in_seconds(length) do
      Unit.convert(seconds, unit)
    end
  end

  defp convert(%Window{from: %DateTime{} = from, to: %DateTime{} = to}, %Unit{name: unit}) do
    with {:ok, seconds} <- Unit.new(DateTime.diff(to, from), "second") do
      Unit.convert(seconds, unit)
    end
  end

  # `9am to 5pm Berlin in New York`
  defp convert(%Window{} = window, %Zones{name: name}) do
    Window.on_clock(window, name)
  end

  # `sunrise and sunset in Berlin in Tokyo time`
  defp convert([one, another], %Zones{} = zone) when is_zoned(one) and is_zoned(another) do
    with {:ok, one} <- convert(one, zone),
         {:ok, another} <- convert(another, zone) do
      {:ok, [one, another]}
    end
  end

  # `2026-06-15 in Hebrew`. A date is a position in time and a calendar is one
  # way of naming it; this asks for the other name.
  #
  # The part of a day has no hours to say which day it is in a calendar whose days
  # begin at sunset.
  defp convert(%Tempo{} = tempo, {:calendar, calendar}) do
    if is_nil(Temporal.part(tempo)) do
      with {:ok, date} <- Tempo.to_date(tempo) do
        Calendars.convert(date, calendar)
      end
    else
      {:error, :not_a_clock_time}
    end
  end

  # `6pm Sydney in Chicago` — the source is already anchored to a zone, so this
  # is the shift to the target one.
  defp convert(moment, %Zones{name: name}) when is_zoned(moment) do
    Moment.shift_zone(moment, name)
  end

  defp convert(%Moment{at: at}, {:calendar, calendar}) do
    Calendars.convert(DateTime.to_date(at), calendar)
  end

  # `100 USD in dollars` asks for what it already has, which needs no rate.
  defp convert(%Money{currency: code} = money, {:currency, code}) do
    {:ok, money}
  end

  # `10 USD in EUR`. Exchange rates are fetched by `Money.ExchangeRates`, which
  # needs an Open Exchange Rates app id; without one the retriever has no rates
  # and this reports that rather than inventing a number.
  defp convert(%Money{} = money, {:currency, code}) do
    # Money reports every failure as `{:error, {exception_module, message}}`,
    # so there is no second error shape to handle.
    case Money.to_currency(money, code) do
      {:ok, converted} -> {:ok, converted}
      {:error, {_module, _message}} -> {:error, {:no_exchange_rate, money.currency, code}}
    end
  end

  # `$30/day in month` and `€30/day in €/month` both ask for the same thing.
  defp convert(%Rate{} = rate, %Unit{} = target) do
    Rate.convert(rate, target)
  end

  defp convert(%Rate{} = rate, {:rate_target, _code, target}) do
    Rate.convert(rate, target)
  end

  # A bare time with no source zone cannot be converted. `6pm to Chicago` leaves
  # out where 6pm *is*, and guessing the sheet's own zone would be a different
  # answer for every reader. `6pm in Chicago` has its place, and is not one.
  defp convert(%Tempo{}, %Zones{}) do
    {:error, :zone_without_source}
  end

  # Converting a bare number has no meaning yet. `20% as decimal` and
  # `$100 as number` are phrase forms that arrive with the percentage and money
  # work; until then this declines rather than inventing a reading.
  defp convert(source, target) do
    {:error, {:cannot_convert, describe(source), describe(target)}}
  end

  defp describe(%Unit{} = unit) do
    unit.name
  end

  defp describe(%Tempo{}) do
    :temporal
  end

  defp describe(%Tempo.Duration{}) do
    :duration
  end

  defp describe(%Localize.Duration{}) do
    :duration
  end

  defp describe(%Zones{name: name}) do
    name
  end

  defp describe(%DateTime{}) do
    :zoned_time
  end

  defp describe(%Week{}) do
    :week
  end

  defp describe(%Moment{}) do
    :zoned_time
  end

  defp describe(%Percentage{}) do
    :percentage
  end

  defp describe(%Money{currency: code}) do
    code
  end

  defp describe(%Rate{}) do
    :rate
  end

  defp describe(%Window{}) do
    :window
  end

  defp describe(%SalesTax{name: name}) do
    name
  end

  defp describe(value) when is_number(value) do
    :number
  end

  defp describe(other) do
    other
  end
end
