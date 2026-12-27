defmodule Reckon.Tokenizer.SmallChange do
  @moduledoc false

  # Money said in the hundredth part of a currency, or by its everyday name:
  # `50 cents`, `$5 and 50 cents`, `£5 50p`, `5 € 50`, `20 quid`, `5 bucks`.
  #
  # CLDR names no hundredth part of a currency, so its words are written here,
  # with the currencies that have one of that name. The first is the one meant
  # where the reader's own is not among them.

  alias Reckon.{Currency, Locales, Token}

  @dollars ~w(USD EUR AUD CAD NZD SGD HKD)a

  @hundredths %{
    en: %{
      "cent" => @dollars,
      "cents" => @dollars,
      "penny" => [:GBP],
      "pennies" => [:GBP],
      "pence" => [:GBP],
      "p" => [:GBP]
    },
    de: %{
      "cent" => [:EUR | @dollars],
      "cents" => [:EUR | @dollars],
      "rappen" => [:CHF]
    },
    fr: %{"centime" => [:EUR, :CHF], "centimes" => [:EUR, :CHF]},
    es: %{
      "céntimo" => [:EUR],
      "céntimos" => [:EUR],
      "centavo" => [:MXN],
      "centavos" => [:MXN]
    },
    ja: %{"セント" => [:USD]}
  }

  # `c` is the speed of light elsewhere.
  @letters ["c", "¢"]

  @everyday %{
    "buck" => @dollars -- [:EUR],
    "bucks" => @dollars -- [:EUR],
    "quid" => [:GBP]
  }

  @thousands ~w(grand)

  @joining ~w(and und et y con)
  @additive [:plus, :minus]

  @leading_digit ~r/^\d/

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join(tokens, locale) do
    language = Locales.language(locale)

    context = %{
      language: language,
      hundredths: Map.fetch!(@hundredths, language),
      own: Currency.own(locale)
    }

    joined(tokens, context)
  end

  defp joined([], _context) do
    []
  end

  # `$5 and 50 cents`
  defp joined(
         [
           %Token{kind: :money} = money,
           %Token{source: joiner} = joining,
           %Token{kind: :number} = number,
           word | rest
         ] = tokens,
         context
       ) do
    if String.downcase(joiner) in @joining and belongs?(word, money, context) do
      [with_change(money, number, [money, joining, number, word]) | joined(rest, context)]
    else
      beside(tokens, context)
    end
  end

  # The Spanish `5 euros con 50`.
  defp joined(
         [%Token{kind: :money} = money, %Token{source: "con"} = joining, number | rest] = tokens,
         context
       ) do
    if number.kind == :number and two_digits?(number) and ends_term?(rest) do
      [with_change(money, number, [money, joining, number]) | joined(rest, context)]
    else
      beside(tokens, context)
    end
  end

  defp joined(tokens, context) do
    beside(tokens, context)
  end

  # `5 Euro 50 Cent` and `£5 50p`
  defp beside(
         [%Token{kind: :money} = money, %Token{kind: :number} = number, word | rest] = tokens,
         context
       ) do
    if belongs?(word, money, context) do
      [with_change(money, number, [money, number, word]) | joined(rest, context)]
    else
      unnamed(tokens, context)
    end
  end

  defp beside(tokens, context) do
    unnamed(tokens, context)
  end

  # `$5 grand`
  defp unnamed(
         [%Token{kind: :money, value: money} = token, %Token{source: "grand"} = word | rest],
         %{language: :en} = context
       ) do
    thousands = %{money | amount: Decimal.mult(money.amount, 1000)}

    [spelled(thousands, [token, word]) | joined(rest, context)]
  end

  # `5 € 50`, where the currency stands for the decimal point.
  defp unnamed([%Token{kind: :money} = money, %Token{kind: :number} = number | rest], context) do
    if two_digits?(number) and named_after?(money, number) and ends_term?(rest) do
      [with_change(money, number, [money, number]) | joined(rest, context)]
    else
      [money | joined([number | rest], context)]
    end
  end

  defp unnamed([%Token{kind: :number} = number, %Token{} = word | rest], context) do
    case small_money(number, word, rest, context) do
      {:ok, money} -> [spelled(money, [number, word]) | joined(rest, context)]
      :error -> [number | joined([word | rest], context)]
    end
  end

  defp unnamed([token | rest], context) do
    [token | joined(rest, context)]
  end

  defp small_money(%Token{value: amount} = number, word, rest, context) when is_number(amount) do
    name = String.downcase(word.source)

    cond do
      is_map_key(context.hundredths, name) and alone?(name, number, word) ->
        money(amount, 100, context.hundredths[name], context)

      name in @letters and is_integer(amount) and Token.flush?(number, word) and
          not to_unit?(rest) ->
        money(amount, 100, @dollars, context)

      true ->
        everyday_money(amount, name, rest, context)
    end
  end

  defp small_money(_number, _word, _rest, _context) do
    :error
  end

  defp everyday_money(amount, name, rest, %{language: :en} = context) do
    cond do
      is_map_key(@everyday, name) ->
        money(amount, 1, @everyday[name], context)

      name in @thousands and ends_term?(rest) ->
        money(amount * 1000, 1, @dollars ++ [:GBP], context)

      true ->
        :error
    end
  end

  defp everyday_money(_amount, _name, _rest, _context) do
    :error
  end

  # A `p` is a penny only against its number: `50p`, and not `50 p`.
  # `1080p` is a screen.
  defp alone?("p", number, word) do
    Token.flush?(number, word) and number.value not in [480, 720, 1080, 1440, 2160]
  end

  defp alone?(_name, _number, _word) do
    true
  end

  # `2c to km/s`
  defp to_unit?([%Token{value: :to}, %Token{kind: :unit} | _rest]) do
    true
  end

  defp to_unit?(_rest) do
    false
  end

  defp belongs?(%Token{source: source}, %Token{value: %{currency: code}}, context) do
    word = String.downcase(source)

    code in Map.get(context.hundredths, word, []) or (word in @letters and code in @dollars)
  end

  defp two_digits?(%Token{source: source, value: value}) do
    is_integer(value) and String.length(source) == 2
  end

  # The currency comes after a whole amount and belongs to it: `5 € 50` and
  # `5€50`, and not the `2 $50` of a table for two.
  defp named_after?(%Token{source: source, length: length, value: money} = token, number) do
    String.match?(source, @leading_digit) and Decimal.integer?(money.amount) and
      (not Token.flush?(token, number) or length < byte_size(source))
  end

  defp ends_term?([]) do
    true
  end

  defp ends_term?([%Token{kind: :operator} | _rest]) do
    true
  end

  defp ends_term?([%Token{value: value} | _rest]) do
    value in @additive or value == :to
  end

  defp money(amount, parts, currencies, context) do
    code =
      if context.own in currencies do
        context.own
      else
        hd(currencies)
      end

    case Money.new(code, Decimal.div(Currency.to_decimal(amount), parts)) do
      %Money{} = money -> {:ok, money}
      _not_money -> :error
    end
  end

  defp with_change(%Token{value: money}, %Token{value: number}, taken) do
    whole = Decimal.add(money.amount, hundredth(number))

    spelled(%{money | amount: whole}, taken)
  end

  defp spelled(money, taken) do
    :money
    |> Token.new(money, Enum.map_join(taken, " ", & &1.source))
    |> Token.covering(taken)
  end

  defp hundredth(amount) do
    amount
    |> Currency.to_decimal()
    |> Decimal.div(100)
  end
end
