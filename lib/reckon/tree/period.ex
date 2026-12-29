defmodule Reckon.Tree.Period do
  @moduledoc false

  # The first and the last day of what a question counts in, `how many Mondays are left
  # this month`, whose tree has the two ends that were said.

  alias Reckon.Temporal
  alias Reckon.Temporal.Recurrence.Bounds
  alias Reckon.Token
  alias Reckon.Tree.Lowering

  @periods [:relative, :month, :quarter, :half, :year]

  @doc false
  # Whether a moment has days, weeks or weekends to number.
  @spec period?(term()) :: boolean()
  def period?({:nth, _position, part, period}) do
    part in [:week, :iso_week, :weekend] and period?(period)
  end

  def period?({:week_of, _day}) do
    true
  end

  def period?({:in_calendar, _calendar, period}) do
    period?(period)
  end

  def period?(tree) do
    is_tuple(tree) and elem(tree, 0) in @periods
  end

  @doc false
  # The same for two ends of which one is longer than a day, and `:error` for two days.
  @spec days(Reckon.Tree.t(), Reckon.Tree.t(), Lowering.context()) ::
          {:ok, {Date.t(), Date.t()}} | :error
  def days(from, to, context) do
    if day?(from, context) and day?(to, context) and
         (longer?(from, context) or longer?(to, context)) do
      {:ok, ends(from, to, context)}
    else
      :error
    end
  end

  @doc false
  @spec ends(Reckon.Tree.t(), Reckon.Tree.t(), Lowering.context()) :: {Date.t(), Date.t()}
  def ends(period, period, context) do
    nearest(period, context)
  end

  def ends(from, to, context) do
    {first, _last} = nearest(from, context)

    {first, last(to, first, context)}
  end

  @doc false
  @spec fields(Date.t()) :: map()
  def fields(%Date{year: year, month: month, day: day}) do
    %{calendar: Calendar.ISO, year: year, month: month, day: day}
  end

  defp longer?({:sub, _period, _day}, _context) do
    true
  end

  defp longer?(moment, context) do
    case nearest(moment, context) do
      {%Date{} = first, last} -> first != last
      {:error, _reason} -> false
    end
  end

  defp day?({:sub, _period, _day}, _context) do
    true
  end

  defp day?(moment, context) do
    match?({%Date{}, _last}, nearest(moment, context))
  end

  # `until June` is to the day before it.
  defp last({:sub, period, {:quantity, 1, "day"}}, first, context) do
    {begins, _ends} = after_day(period, first, context)

    Date.add(begins, -1)
  end

  defp last(to, first, context) do
    {_begins, ends} = after_day(to, first, context)

    ends
  end

  defp nearest(moment, context) do
    [token(moment, context)]
    |> Bounds.nearest(context.locale, context.today)
    |> or_day(moment, context.today, context)
  end

  defp after_day(moment, day, context) do
    [token(moment, context)]
    |> Bounds.period(context.locale, day)
    |> or_day(moment, day, context)
  end

  defp token(moment, context) do
    Token.new(:temporal, Lowering.moment(moment, context), "")
  end

  defp or_day({:ok, ends, _length}, _moment, _day, _context) do
    ends
  end

  # A day that is no bound of a repeat, such as a weekday.
  defp or_day(:error, moment, day, context) do
    fields = Lowering.moment(moment, context)

    with {:ok, value} <- Temporal.resolve(fields, locale: context.locale, reference_date: day),
         {:ok, date} <- Tempo.to_date(value) do
      {date, date}
    end
  end
end
