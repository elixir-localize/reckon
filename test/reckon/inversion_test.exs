defmodule Reckon.InversionTest do
  use ExUnit.Case, async: true

  import Reckon.Answers, only: [assert_answers: 1]

  import Reckon.Tags

  alias Reckon.{Inversion, Sheet}

  doctest Reckon.Inversion

  defp answer(source, locale \\ :en) do
    [line] = Sheet.new(source, locale: locale).lines

    line.formatted || line.error
  end

  describe "the three percentage comparisons" do
    # The same two numbers, three answers. Getting these confused is the exact
    # thing the phrasing exists to prevent, so each is pinned separately.
    test "of, off and more than are different questions" do
      assert answer("180 is what % of 200") == "90%"
      assert answer("180 is what % off 200") == "10%"
      assert answer("220 is what % more than 200") == "10%"
    end

    test "less than reads as the fall, like off" do
      assert answer("180 is what % less than 200") == "10%"
    end

    test "money asks the same question and gets a plain percentage" do
      # A ratio of two amounts is a number, not an amount.
      assert answer("$180 is what % off $200") == "10%"
    end

    test "a whole of zero has no answer, and says so" do
      assert answer("180 is what % off 0") == :indeterminate
    end
  end

  describe "solving for the whole" do
    test "a part and its share give the whole" do
      assert answer("20 is 10% of what") == "200"
      assert answer("50 is 25% of what") == "200"
    end

    test "money keeps its currency" do
      assert answer("$20 is 10% of what") == "$200.00"
    end

    test "a share of zero has no answer" do
      assert answer("20 is 0% of what") == :indeterminate
    end

    test "the hole's position is what distinguishes this from the comparison" do
      # `20 is 10% of what` asks for the whole. `180 is what % of 200` asks for
      # the share. Same preposition, and only the position of `what` separates
      # them.
      assert answer("20 is 10% of what") == "200"
      assert answer("180 is what % of 200") == "90%"
    end
  end

  describe "restating a rate" do
    test "per day becomes per year on the Gregorian mean" do
      assert answer("$30/day is what per year") == "$10,957.28/year"
      assert answer("$30 per day is what per year") == "$10,957.28/year"
    end

    test "and any other period" do
      assert answer("$99/week is what per month") == "$430.46/month"
    end
  end

  describe "proportions" do
    test "the fourth term" do
      assert answer("6 is to 60 as 8 is to what") == "80"
    end

    test "a first term of zero has no answer" do
      assert answer("0 is to 60 as 8 is to what") == :indeterminate
    end
  end

  describe "what is not a question" do
    test "a line with no hole is untouched" do
      assert answer("19 + 22") == "41"
      assert answer("30% of 700") == "210"
      assert answer("200 + 10%") == "220"
    end

    test "a hole with nothing to solve for is refused, not guessed" do
      # `what` alone does not make a question this can answer. Inventing a
      # reading here would produce a confident wrong number.
      assert answer("what is this") == :no_expression
      assert answer("what") == :no_expression
    end

    test "prose containing the word survives as prose" do
      assert answer("19 + 22 for whatever") == "41"
    end
  end

  describe "matching" do
    test "reports which question was asked" do
      for {source, expected} <- [
            {"180 is what % of 200",
             {:what_percent, :percent_of, {:number, 180}, {:number, 200}}},
            {"180 is what % off 200",
             {:what_percent, :percent_off, {:number, 180}, {:number, 200}}},
            {"220 is what % more than 200",
             {:what_percent, :percent_more, {:number, 220}, {:number, 200}}},
            {"20 is 10% of what", {:whole, {:number, 20}, {:percent, 10}}},
            {"6 is to 60 as 8 is to what",
             {:proportion, {:number, 6}, {:number, 60}, {:number, 8}}},
            {"$30/day is what per year",
             {:per, {:div, {:money, :USD, 30}, {:unit, "day"}}, "year"}}
          ] do
        {:ok, tokens} = Reckon.Tokenizer.tokenize(source, locale: tag(:en))

        assert {source, Inversion.match(tokens, locale: tag(:en))} == {source, {:ok, expected}}
      end
    end

    test "a line without the hole never reaches here" do
      {:ok, tokens} = Reckon.Tokenizer.tokenize("19 + 22", locale: tag(:en))

      assert Inversion.match(tokens, locale: tag(:en)) == :error
    end
  end

  test "a rate is asked for over another period, in either order" do
    assert_answers([
      {:en, "how much is €20/day per month", "€608.74/month"},
      {:en, "what is €20/day per month", "€608.74/month"},
      {:ja, "1日20ユーロは月にいくら", "€608.74/か月"}
    ])
  end

  test "a percentage is of money and of measures as it is of numbers" do
    assert_answers([
      {:en, "€20 is what percent of €80", "25%"},
      {:de, "20 km sind wie viel Prozent von 80 km", "25 %"},
      {:ja, "20ユーロは80ユーロの何パーセント", "25%"},
      {:en, "3 is to 6 km as what is to 10 km", :refused}
    ])
  end
end
