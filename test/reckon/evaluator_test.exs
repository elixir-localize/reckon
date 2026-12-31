defmodule Reckon.EvaluatorTest do
  use ExUnit.Case, async: true

  import Reckon.Tags

  alias Reckon.{Evaluator, Parser, Tokenizer}

  doctest Reckon.Evaluator

  defp eval(input, environment \\ %{}) do
    names = Map.keys(environment)
    {:ok, tokens} = Tokenizer.tokenize(input, variables: names, locale: tag(:en))

    with {:ok, ast} <- Parser.parse(tokens, variables: names, locale: tag(:en)) do
      Evaluator.eval(ast, environment, locale: tag(:en))
    end
  end

  defp value(input, environment \\ %{}) do
    {:ok, result} = eval(input, environment)
    result
  end

  describe "numbers" do
    test "arithmetic" do
      assert value("2 + 3") == 5
      assert value("10 - 3") == 7
      assert value("6 * 7") == 42
      assert value("10 / 4") == 2.5
    end

    test "integer exponentiation stays exact" do
      assert value("2 ^ 10") == 1024
    end

    test "precedence is honoured through to the answer" do
      assert value("2 + 3 * 4") == 14
      assert value("(2 + 3) * 4") == 20
    end

    test "division by zero is an error, not a crash" do
      assert eval("1 / 0") == {:error, :division_by_zero}
    end
  end

  describe "a sum written with no spaces" do
    test "answers what it does with them" do
      for {tight, spaced} <- [
            {"2+3", "2 + 3"},
            {"1.5+2.5", "1.5 + 2.5"},
            {"5 +3", "5 + 3"},
            {"(2+3)*4", "(2 + 3) * 4"},
            {"2+3*4", "2 + 3 * 4"},
            {"10-2^2", "10 - 2 ^ 2"},
            {"50+20%", "50 + 20%"},
            {"50-20%", "50 - 20%"},
            {"50–20%", "50 - 20%"},
            {"$50+20%", "$50 + 20%"},
            {"20%-5%", "20% - 5%"},
            {"5km+300m", "5km + 300m"},
            {"5 in+3 in", "5 in + 3 in"},
            {"100 USD+20 USD", "100 USD + 20 USD"},
            {"3 days+2 days", "3 days + 2 days"}
          ] do
        assert {:ok, answer} = Reckon.calculate(tight, locale: :en), tight
        assert Reckon.calculate(spaced, locale: :en) == {:ok, answer}, tight
      end
    end

    test "has the answer expected" do
      assert Reckon.calculate("2+3", locale: :en) == {:ok, "5"}
      assert Reckon.calculate("50+20%", locale: :en) == {:ok, "60"}
      assert Reckon.calculate("$50-20%", locale: :en) == {:ok, "$40.00"}
    end
  end

  describe "quantities" do
    test "a number times a unit is a quantity" do
      quantity = value("3 meters")

      assert quantity.name == "meter"
      assert quantity.value == 3
    end

    test "conversion" do
      assert value("3 meters to feet").name == "foot"

      # Float conversion lands on 211.99999999999997. The value carries the
      # full precision and the formatter is what rounds for display — hence the
      # delta here rather than an exact comparison.
      assert_in_delta value("100 celsius to fahrenheit").value, 212, 0.000001
    end

    test "addition converts the right operand into the left's unit" do
      sum = value("12 ft + 3 in")

      assert sum.name == "foot"
      assert sum.value == 12.25
    end

    test "multiplication builds a compound unit" do
      assert value("100 kg * 9.8 m/s^2").name == "kilogram-meter-per-square-second"
    end

    test "division builds a rate" do
      rate = value("100 miles / 2 hours")

      assert rate.name == "mile-per-hour"
      assert rate.value == 50
    end

    test "a compound conversion target works" do
      assert value("60 mph to km/h").name == "kilometer-per-hour"
    end

    # The node, not a line. `{:unit, name}` means one of that unit, which is
    # what lets `3 meters` be `3 × meter` with no quantity node in the tree,
    # and it still does. What changed on 2026-12-15 is that the parser no
    # longer hands this node up as a whole line, so reaching it through one
    # is no longer possible — see `Reckon.ParserTest`.
    test "a bare unit node means one of it" do
      assert {:ok, quantity} = Evaluator.eval({:unit, "meter"})
      assert quantity.value == 1
      assert quantity.name == "meter"
    end

    test "which is what makes a quantity a multiplication" do
      assert value("3 meters").value == 3
    end
  end

  describe "the negative of a value" do
    test "is one of the same kind" do
      assert value("-$2") == Money.new(:USD, -2)
      assert value("-(20%)") == Reckon.Percentage.new(-20)
      assert value("-(5 km)").value == -5
      assert %Reckon.Rate{amount: %Money{} = amount} = value("-$25/hour")
      assert amount == Money.new(:USD, -25)
    end

    test "is one of the same kind for a variable" do
      for {written, negative} <- [{"$5", "-5 USD"}, {"5 km", "-5 km"}, {"20%", "-20%"}] do
        environment = %{"x" => value(written)}

        assert value("-x", environment) == value(negative)
      end
    end

    test "undoes itself" do
      for written <- ["$2", "5 km", "20%", "3 days"] do
        assert value("-(-#{written})") == value(written)
      end
    end

    test "takes part in a sum" do
      assert Money.equal?(value("-$2.00 + $5"), Money.new(:USD, 3))
      assert value("$5 + -$2") == Money.new(:USD, 3)
      assert Money.equal?(value("-$25/hour * 4 hours"), Money.new(:USD, -100))
    end

    test "does not exist for a date" do
      assert {:error, {:cannot_negate, :temporal}} = eval("-tomorrow")
    end
  end

  describe "declining rather than guessing" do
    test "adding non-conformable quantities is an error" do
      assert {:error, %Localize.UnitConversionError{}} = eval("3 meters + 2 seconds")
    end

    test "adding a bare number to a quantity is an error" do
      assert {:error, {:incompatible, "meter", :number}} = eval("3 meters + 2")
      assert {:error, {:incompatible, :number, "meter"}} = eval("2 + 3 meters")
    end

    test "an unknown unit is reported rather than raised" do
      assert {:error, _reason} = eval("3 zorkmids to feet")
    end
  end

  # Each of these raised, or was still being worked out seconds later.
  describe "a number too large or too small to work with" do
    @too_large "1" <> String.duplicate("0", 400)

    test "is refused, whichever operation makes it" do
      for line <- [
            "1e308 * 10",
            "1e308 + 1e308",
            "1e99 * 1e99",
            "1e99 / 1e-99",
            "1e-99 / 1e99",
            "5% of what is 1e308",
            "9 ^ 9 ^ 9",
            "10 ^ 10 ^ 10",
            "2 ^ 2 ^ 2 ^ 2 ^ 2 ^ 2 ^ 2",
            "2 ^ 1000000",
            "2.5 ^ 99999999999",
            "2 ^ -99999999999",
            "3 km ^ 9999999",
            "1e99 km * 1e99",
            "$1e99 * 1e99",
            "$1e99/hour * 1e99 hours",
            "$1e99 / $1e-99",
            "$1000 after 1e50 years at 5%"
          ] do
        assert eval(line) == {:error, :out_of_range}, line
      end
    end

    test "is refused when it is written out" do
      for line <- [
            @too_large,
            @too_large <> " * 1.5",
            @too_large <> " / 3",
            @too_large <> "% of 3",
            @too_large <> " km in miles",
            "$" <> @too_large <> " * 1.5",
            "$1000 after " <> @too_large <> " months at 5%"
          ] do
        assert eval(line) == {:error, :out_of_range}, String.slice(line, -12, 12)
      end
    end

    test "is refused in a variable, where it was worked out elsewhere" do
      assert eval("x * 2", %{"x" => 1.0e308}) == {:error, :out_of_range}
    end

    test "a power with no answer says why" do
      assert eval("0 ^ -1") == {:error, :division_by_zero}
      assert eval("(-8) ^ 0.5") == {:error, :not_a_real_number}
    end

    test "what is within range is answered as before" do
      assert value("2 ^ 256") == Integer.pow(2, 256)
      assert value("2 ^ -2") == 0.25
      assert value("1e40 * 1e40") == 1.0e40 * 1.0e40
      assert value("3 m ^ 2").name == "square-meter"
      assert value("3 m ^ 15").name == "pow15-meter"
    end
  end

  describe "variables" do
    test "a bound variable resolves" do
      assert value("cost * 2", %{"cost" => 550}) == 1100
    end

    test "a phrase-named variable resolves" do
      assert value("monthly rent / 4", %{"monthly rent" => 2000}) == 500.0
    end

    test "a quantity-valued variable participates in unit arithmetic" do
      {:ok, distance} = Localize.Unit.new(42.195, "kilometer")

      assert value("distance to miles", %{"distance" => distance}).name == "mile"
    end
  end

  describe "prose" do
    test "the classic mixed line, which is money once the dollars are written" do
      assert value("$19 for breakfast + $22 for the uber") == Money.new(:USD, 41)
    end

    test "the same line without currency markers stays a plain number" do
      assert value("19 for breakfast + 22 for the uber") == 41
    end
  end

  describe "a quantity at a rate" do
    test "is money, with the quantity first" do
      for {source, locale, expected} <- [
            {"8 hours * $20/hour", :en, "$160.00"},
            {"8 hours * $20 per hour", :en, "$160.00"},
            {"30 minutes * $20/hour", :en, "$10.00"},
            {"14 hours of work * $25/hour", :en, "$350.00"},
            {"2 * 8 hours * $20/hour", :en, "$320.00"},
            {"(9am-5pm) * $20/hour", :en, "$160.00"},
            {"500 g * $3/kg", :en, "$1.50"},
            {"8 Stunden * 20 €/Stunde", :de, "160,00\u00A0€"},
            {"8時間 * 2500円/時間", :ja, "￥20,000"}
          ] do
        assert Reckon.calculate(source, locale: locale) == {:ok, expected}, source
      end
    end

    test "is refused where the rate is of something else" do
      assert {:error, _reason} = Reckon.calculate("2 kg * $3/hour", locale: :en)
      assert {:error, _reason} = Reckon.calculate("8 hours * $20", locale: :en)
    end

    test "is still a rate where a number multiplies it" do
      assert Reckon.calculate("5 * $20/hour", locale: :en) == {:ok, "$100.00/hour"}
    end
  end

  describe "a number too large for a float to hold exactly" do
    test "stays a float, and has no digits that nobody wrote" do
      assert value("1e40 * 1e40") == 1.0e80
      assert is_float(value("1e40 * 1e40"))
    end
  end
end
