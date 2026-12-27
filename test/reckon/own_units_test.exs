defmodule Reckon.OwnUnitsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  alias Localize.Unit
  alias Reckon.OwnUnits

  doctest Reckon.OwnUnits

  test "the application has registered them" do
    for name <- ~w(metric-horsepower zentner tsubo sho-jp go-jp) do
      assert {:ok, %Unit{}} = Unit.new(1, name)
    end
  end

  test "horsepower is metric where the language counts in it" do
    assert_answers([
      {:de, "100 PS in kW", "73,549875 Kilowatt"},
      {:fr, "100 ch en kW", "73,549875 kilowatts"},
      {:es, "100 CV en kW", "73,549875 kilovatios"}
    ])
  end

  # CLDR 48 has a shaku of 4/121 of a meter, where it is 10/33, so the lengths that
  # are counted in it are refused. When this fails, CLDR has the right one and
  # `Reckon.Tokenizer.UnknownTargets` can let them through.
  test "CLDR's shaku is still not a shaku" do
    {:ok, shaku} = Unit.new(1, "shaku-length")
    {:ok, meters} = Unit.convert(shaku, "meter")

    refute_in_delta meters.value, 10 / 33, 0.001
  end
end
