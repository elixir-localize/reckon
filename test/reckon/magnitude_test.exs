defmodule Reckon.MagnitudeTest do
  use ExUnit.Case, async: true

  alias Localize.Unit
  alias Reckon.{Magnitude, Percentage, Rate}

  doctest Reckon.Magnitude

  describe "check/1" do
    test "a number is within range up to a googol, and down to one over it" do
      for value <- [0, 0.0, 1, -1, 1.0e100, -1.0e100, 1.0e-100, Integer.pow(10, 99)] do
        assert Magnitude.check(value) == {:ok, value}
      end

      for value <- [1.1e100, -1.1e100, 1.0e308, 9.0e-101, -9.0e-101, Integer.pow(10, 400)] do
        assert Magnitude.check(value) == {:error, :out_of_range}
      end
    end

    test "a decimal is held to the same range, and is never infinite or not a number" do
      for text <- ["0", "1e100", "-1e100", "1e-100"] do
        assert {:ok, _decimal} = text |> Decimal.new() |> Magnitude.check()
      end

      for text <- ["1.1e100", "1e-101", "Infinity", "-Infinity", "NaN"] do
        assert text |> Decimal.new() |> Magnitude.check() == {:error, :out_of_range}
      end
    end

    test "the number in each kind of value is looked at" do
      {:ok, metres} = Unit.new(1.0e200, "meter")
      {:ok, hour} = Unit.new(1, "hour")
      money = Money.new(:USD, Decimal.new("1e200"))

      for value <- [
            metres,
            [metres],
            money,
            Percentage.new(1.0e200),
            %Rate{amount: money, per: hour}
          ] do
        assert Magnitude.check(value) == {:error, :out_of_range}
      end

      for value <- [
            hour,
            [hour],
            Money.new(:USD, 5),
            Percentage.new(5),
            "text",
            true,
            ~D[2026-06-15]
          ] do
        assert Magnitude.check(value) == {:ok, value}
      end
    end
  end

  describe "power/2" do
    test "a whole power of a whole number is exact" do
      assert Magnitude.power(2, 256) == {:ok, Integer.pow(2, 256)}
      assert Magnitude.power(10, 100) == {:ok, Integer.pow(10, 100)}
    end

    test "zero and one have an answer whatever the power" do
      huge = Integer.pow(10, 100)

      assert Magnitude.power(0, huge) == {:ok, 0}
      assert Magnitude.power(0, 0) == {:ok, 1}
      assert Magnitude.power(1, huge) == {:ok, 1}
      assert Magnitude.power(-1, huge) == {:ok, 1}
      assert Magnitude.power(1, -huge) == {:ok, 1.0}
    end

    test "zero to a negative power is a division by zero" do
      assert Magnitude.power(0, -1) == {:error, :division_by_zero}
      assert Magnitude.power(0.0, -0.5) == {:error, :division_by_zero}
    end

    test "a negative number has only whole powers" do
      assert Magnitude.power(-8, 0.5) == {:error, :not_a_real_number}
      assert Magnitude.power(-8, -1.5) == {:error, :not_a_real_number}
      assert Magnitude.power(-8, 2.0) == {:ok, 64.0}
      assert Magnitude.power(-2, 3) == {:ok, -8}
    end

    test "what is out of range is not worked out first" do
      for {base, exponent} <- [
            {10, 101},
            {9, 387_420_489},
            {2, 99_999_999_999},
            {2, -99_999_999_999},
            {2.5, 99_999_999_999},
            {0.5, 99_999_999_999},
            {2, Integer.pow(10, 400)},
            {Integer.pow(10, 400), 2}
          ] do
        assert Magnitude.power(base, exponent) == {:error, :out_of_range}
      end
    end
  end
end
